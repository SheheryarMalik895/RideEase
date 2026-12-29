import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:ride_ease/app/location_controller.dart';
import 'package:ride_ease/app/modules/booking/booking_controller.dart';
import 'package:ride_ease/app/modules/captain/captain_controller.dart';
import 'package:ride_ease/app/modules/profile/profile_controller.dart';
import 'package:ride_ease/core/data/booking.dart';
import 'package:ride_ease/core/data/catalog.dart';
import 'package:ride_ease/core/services/backend.dart';
import 'package:ride_ease/presentation/home/controllers/home_controller.dart';
import 'package:ride_ease/presentation/wallet/controllers/wallet_controller.dart';

import 'demo_captain.dart';
import 'support.dart';

/// The signed-in user of these tests is the captain.
void main() {
  const alto = CaptainVehicle(
      type: 'Mini', name: 'Suzuki Alto', plate: 'slm-1', color: 'White');
  final pickup = Catalog.places[0], dropoff = Catalog.places[2];
  late FakeFirebaseFirestore db;
  late StreamController<LatLng> gps;
  late CaptainController captain;
  late List<bool> keptOn;
  GpsProblem? problem;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    resetGet();
    problem = null;
    keptOn = [];
    db = await fakeBackend();
    gps = StreamController<LatLng>.broadcast();
    Get.put(offlineMaps());
    Get.put(LocationController(
        source: ({required ask, required bool background}) async {
      if (problem != null) throw problem!;
      keptOn.add(background);
      return gps.stream;
    }));
    Get.put(WalletController());
    Get.put(ProfileController());
    captain = Get.put(CaptainController(
        reportEvery: const Duration(milliseconds: 30),
        fixTimeout: const Duration(milliseconds: 200)));
    await settleStreams();
  });
  tearDown(() async {
    await Get.deleteAll(force: true); // ends the timers
    await gps.close();
  });

  Future<Map<String, dynamic>> me() async =>
      (await db.collection('drivers').doc(uid).get()).data()!;
  Future<Map<String, dynamic>> booking(String id) async =>
      (await db.collection('bookings').doc(id).get()).data()!;

  Future<void> online([LatLng? at]) async {
    if (captain.vehicle.value == null) await captain.saveVehicle(alto);
    await settleStreams();
    final going = captain.goOnline();
    await settleStreams();
    gps.add(at ?? pickup.point);
    await going;
    await settleStreams();
  }

  Future<String> ask(
      {String type = 'Mini',
      int fare = 400,
      String payment = 'cash',
      String rider = 'rider_2',
      Place? from,
      String? preferred}) async {
    final ref = await db.collection('bookings').add(demoRequest(
        rider: rider,
        from: from ?? pickup,
        to: dropoff,
        type: type,
        fare: fare,
        payment: payment,
        preferred: preferred));
    await settleStreams();
    return ref.id;
  }

  test('registers offline, and a phone number is never made public', () async {
    expect(captain.vehicle.value, isNull);
    expect(await captain.saveVehicle(alto), isTrue);
    await settleStreams();
    expect(captain.vehicle.value!.plate, 'SLM-1');
    final d = await me();
    expect(d['isOnline'], isFalse);
    expect(d.keys, isNot(contains('phone')));
  });

  test('goes online with a position and takes it away again', () async {
    await online();
    expect(captain.isOnline.value, isTrue);
    expect((await me())['latitude'], pickup.point.latitude);
    expect(keptOn.last, isTrue); // riders see them behind other apps too
    await captain.goOffline();
    final d = await me();
    expect(d['isOnline'], isFalse);
    expect(d.containsKey('latitude'), isFalse);
    expect(keptOn.last, isFalse);
  });

  test('stays offline without location access', () async {
    await captain.saveVehicle(alto);
    await settleStreams();
    problem = const GpsProblem(GpsState.denied);
    await captain.goOnline();
    expect(captain.isOnline.value, isFalse);
    expect((await me())['isOnline'], isFalse);
  });

  test('comes back by itself after location was switched off', () async {
    await Get.delete<CaptainController>();
    reopenApp(db);
    captain = Get.put(CaptainController(
        heartbeat: const Duration(milliseconds: 30),
        fixTimeout: const Duration(milliseconds: 200)));
    await settleStreams();
    await online();
    final location = Get.find<LocationController>();
    gps.addError(StateError('location off'));
    await settleStreams();
    expect(location.position.value, isNull);
    expect(captain.isOnline.value, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    gps.add(dropoff.point);
    await settleStreams();
    expect(location.position.value, dropoff.point);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect((await me())['latitude'], dropoff.point.latitude);
  });

  test('positions are sent live, but not on every GPS tick', () async {
    await online();
    var writes = 0;
    final sub =
        db.collection('drivers').doc(uid).snapshots().listen((_) => writes++);
    await settleStreams();
    writes = 0;
    for (var i = 1; i <= 10; i++) {
      gps.add(LatLng(30.66 + i / 1000, 73.1));
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(writes, inInclusiveRange(1, 4));
    expect((await me())['latitude'], closeTo(30.67, 1e-9)); // the last one
    await sub.cancel();
  });

  test('sees matching requests only, closest first', () async {
    await online();
    await ask(type: 'Moto');
    await ask(rider: uid);
    await ask(preferred: 'someone_else');
    await ask(
        from: const Place('x', 'Lahore', '', LatLng(31.5, 74.3), Icons.place));
    expect(captain.requests, isEmpty);
    final far = await ask(from: Catalog.places[4]);
    final near = await ask(preferred: uid);
    expect(captain.requests.map((b) => b.id), [near, far]);
    captain.skip(captain.requests.first);
    expect(captain.requests.map((b) => b.id), [far]);
  });

  test('a ride somebody else took cannot be accepted', () async {
    await online();
    final id = await ask();
    final seen = captain.requests.single;
    await DemoCaptain(db, id: 'faster', at: pickup.point).accept(id);
    expect(await captain.accept(seen), isFalse);
    expect(captain.ride.value, isNull);
    expect((await booking(id))['driverId'], 'faster');
  });

  test('drives a cash ride from request to earnings', () async {
    await online();
    final id = await ask(fare: 380);
    expect(captain.requests.single.fare, 380); // the rider's own fare
    expect(await captain.accept(captain.requests.single), isTrue);
    await settleStreams();
    expect(captain.ride.value!.status, BookingStatus.captainAssigned);
    expect(captain.requests, isEmpty);
    expect((await me())['isBusy'], isTrue);

    await captain.atPickup();
    await settleStreams();
    await captain.confirmPayment(); // cash in hand
    await settleStreams();
    expect(captain.ride.value!.paidByHand, isTrue);
    await captain.startTrip();
    await settleStreams();
    await captain.endTrip();
    await settleStreams();
    expect((await booking(id))['status'], 'arrived');
    expect(captain.earnedToday, 380);
    captain.closeRide();
    await settleStreams();
    expect(captain.ride.value, isNull);
    expect((await me())['isBusy'], isFalse);
    // Cash is in the captain's pocket, not in the wallet.
    expect(Get.find<WalletController>().balance.value, 0);
  });

  test('gives a ride back and is not asked again', () async {
    await online();
    final id = await ask();
    await captain.accept(captain.requests.single);
    await settleStreams();
    await captain.release();
    await settleStreams();
    final b = await booking(id);
    expect(b['status'], 'searching');
    expect(b.containsKey('driverId'), isFalse);
    expect(captain.ride.value, isNull);
    expect(captain.requests, isEmpty);
  });

  test('is free again when the rider cancels', () async {
    await online();
    final id = await ask();
    await captain.accept(captain.requests.single);
    await settleStreams();
    await db.collection('bookings').doc(id).update({'status': 'cancelled'});
    await settleStreams();
    expect(captain.ride.value, isNull);
    expect(captain.isOnline.value, isTrue);
  });

  test('continues online and on the ride after a restart', () async {
    await online();
    final id = await ask();
    await captain.accept(captain.requests.single);
    await settleStreams();
    await Get.delete<CaptainController>();
    reopenApp(db);
    final again = Get.put(
        CaptainController(fixTimeout: const Duration(milliseconds: 200)));
    await settleStreams();
    gps.add(pickup.point);
    await settleStreams();
    expect(again.ride.value?.id, id);
    expect(again.isOnline.value, isTrue);
  });

  test('rider and captain apps finish a wallet ride together', () async {
    await captain.saveVehicle(alto);
    await online(Catalog.places[1].point);
    final captainWallet = Get.find<WalletController>();
    await captainWallet.topUp(200, 'Easypaisa'); // must not get lost

    // A second phone: the same database, another account.
    Backend.use(
        auth: MockFirebaseAuth(
            signedIn: true,
            mockUser: MockUser(uid: 'rider_9', displayName: 'Hira Shah')),
        db: db);
    await db
        .collection('wallets')
        .doc('rider_9')
        .set({'userId': 'rider_9', 'balance': 3000.0});
    Get.put(HomeController());
    final riderWallet = WalletController()..onInit();
    final rider = BookingController()..onInit();
    await settleStreams();
    expect(Get.find<HomeController>().nearbyDrivers.single.id, uid);

    rider
      ..setRoute(from: pickup, to: dropoff)
      ..payment.value = Catalog.payments.firstWhere((p) => p.isWallet);
    await settleStreams();
    rider.changeFare(-20);
    final fare = rider.fare.total.round();
    expect(await rider.requestRide(), isTrue);
    await settleStreams();
    expect(captain.requests.single.fare, fare);

    await rider.raiseFare(50);
    await settleStreams();
    expect(captain.requests.single.fare, fare + 50);

    await captain.accept(captain.requests.single);
    await settleStreams();
    expect(rider.stage.value, RideStage.captainFound);
    expect(rider.driver.value!.plate, 'SLM-1');
    gps.add(pickup.point);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    await settleStreams();
    expect(rider.carPosition, pickup.point); // live from the other phone

    await captain.atPickup();
    await settleStreams();
    expect(rider.stage.value, RideStage.captainArrived);
    await captain.startTrip();
    await settleStreams();
    expect(rider.stage.value, RideStage.onTrip);
    await captain.endTrip();
    await settleStreams();
    expect(rider.stage.value, RideStage.arrived);

    // settle() uses the registered wallet, so register the rider's one.
    Get.delete<WalletController>(force: true);
    Get.put(riderWallet);
    final receipt = await rider.settle(rating: 5, tip: 50);
    await settleStreams();
    expect(receipt!.total, fare + 100);
    final wallets = db.collection('wallets');
    expect((await wallets.doc('rider_9').get())['balance'],
        3000.0 - receipt.total);
    // The captain's phone moved the money into the captain's wallet, once.
    expect((await wallets.doc(uid).get())['balance'], 200 + receipt.total);
    final id = (await db.collection('bookings').get()).docs.single.id;
    await captainWallet.receiveRide(uid, id);
    expect((await wallets.doc(uid).get())['balance'], 200 + receipt.total);
    expect(captain.earnedToday, receipt.total);
    rider.onClose();
  });
}
