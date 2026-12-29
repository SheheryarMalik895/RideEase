import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:ride_ease/app/location_controller.dart';
import 'package:ride_ease/app/modules/booking/booking_controller.dart';
import 'package:ride_ease/app/modules/profile/profile_controller.dart';
import 'package:ride_ease/core/data/booking.dart';
import 'package:ride_ease/core/data/catalog.dart';
import 'package:ride_ease/core/services/maps_api.dart';
import 'package:ride_ease/presentation/home/controllers/home_controller.dart';
import 'package:ride_ease/presentation/wallet/controllers/wallet_controller.dart';

import 'demo_captain.dart';
import 'support.dart';

/// Answers like Photon and OSRM. The road makes a detour through a corner.
http.Response _mapServer(http.Request request) {
  http.Response json(Object body) => http.Response(jsonEncode(body), 200,
      headers: {'content-type': 'application/json; charset=utf-8'});
  final path = request.url.path;
  if (path.startsWith('/route')) {
    final [from, to] = path
        .split('/')
        .last
        .split(';')
        .map((p) => p.split(',').map(double.parse).toList())
        .toList();
    return json({
      'routes': [
        {
          'distance': 7000,
          'duration': 1200,
          'geometry': {
            'coordinates': [
              from,
              [to[0], from[1]],
              to
            ]
          }
        }
      ]
    });
  }
  Map<String, Object> place(String name, double lat, double lng) => {
        'properties': {
          'osm_type': 'N',
          'osm_id': name.hashCode,
          'osm_value': 'school',
          'name': name,
          'city': 'Sahiwal'
        },
        'geometry': {
          'coordinates': [lng, lat]
        }
      };
  return json({
    'features': request.url.queryParametersAll.containsKey('osm_tag')
        ? [
            place('City Hospital', 30.810, 73.450),
            place('City Hospital', 30.811, 73.450),
            place('Hospital gate', 30.8101, 73.4501),
            place('Second Hospital', 30.830, 73.450),
            place('Third Hospital', 30.850, 73.450),
          ]
        : path == '/reverse'
            ? [place('Jail Road', 30.66, 73.08)]
            : [
                place('Near School', 30.66, 73.09),
                place('Near School', 30.66, 73.09),
                place('Lahore School', 31.52, 74.35),
              ]
  });
}

void main() {
  const home = LatLng(30.6600, 73.0900);
  late FakeFirebaseFirestore db;
  late StreamController<LatLng> gps;
  late LocationController location;
  late BookingController booking;
  late List<Uri> calls;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    resetGet();
    db = await fakeBackend();
    gps = StreamController<LatLng>.broadcast();
    calls = [];
    Get.put(MapsApi(client: MockClient((r) async {
      calls.add(r.url);
      return _mapServer(r);
    })));
    location = Get.put(LocationController(
        source: ({required ask, required background}) async => gps.stream));
    Get.put(HomeController());
    Get.put(WalletController());
    Get.put(ProfileController());
    booking = Get.put(BookingController());
    await settleStreams();
  });
  tearDown(() async {
    await Get.deleteAll(force: true); // ends the timers
    await gps.close();
  });

  Future<void> fix(LatLng at) async {
    if (location.state.value == GpsState.idle) await location.start();
    gps.add(at);
    await settleStreams();
  }

  test('a route measures progress along the road', () {
    const road = RoadRoute([
      LatLng(30.0, 73.0),
      LatLng(30.0, 73.1),
      LatLng(30.1, 73.1),
    ], km: 20, minutes: 30);
    expect(road.at(0), road.points.first);
    expect(road.at(1), road.points.last);
    expect(road.at(0.25).latitude, 30.0); // still on the first street
    expect(road.progressAt(const LatLng(30.0, 73.1)), closeTo(0.46, 0.02));
    expect(road.progressAt(const LatLng(30.1, 73.1)), 1);
  });

  test('search keeps nearby places once and drops far ones', () async {
    final found = await Get.find<MapsApi>().search('school', home);
    expect(found.map((p) => p.name), ['Near School']);
    expect(found.single.address, 'Sahiwal');
  });

  test('riders in another city get the places around them', () async {
    const okara = LatLng(30.81, 73.45);
    expect(Catalog.placesNear(home), isNotEmpty);
    expect(Catalog.placesNear(okara), isEmpty);
    final maps = Get.find<MapsApi>();
    final places = await maps.popularNear(okara);
    // At most two of a kind, and a place mapped twice is listed once.
    expect(places.map((p) => p.name), ['City Hospital', 'Second Hospital']);
    calls.clear();
    await maps.popularNear(okara);
    expect(calls, isEmpty); // remembered
  });

  test('the pickup follows GPS until the rider picks a place', () async {
    await fix(home);
    expect(booking.pickup.value.point, home);
    expect(booking.pickup.value.name, 'Jail Road');

    booking.setRoute(from: Catalog.places[1]);
    await fix(const LatLng(30.67, 73.10));
    expect(booking.pickup.value.id, Catalog.places[1].id);
  });

  test('fare uses the road distance and stays fixed after booking', () async {
    booking.setRoute(from: Catalog.places[0], to: Catalog.places[2]);
    await settleStreams();
    expect(booking.km, 7);
    expect(calls.where((u) => u.path.startsWith('/route')), hasLength(1));
    final offer = booking.fare.total;
    expect(offer, Catalog.quote(booking.rideType.value, 7).total);

    await booking.requestRide();
    booking.route.value = null;
    expect(booking.fare.total, offer);
    expect(booking.km, 7);
    await booking.cancelRide();
  });

  test('without location access planning still works', () async {
    final denied = LocationController(
        source: ({required ask, required background}) =>
            throw const GpsProblem(GpsState.denied));
    await denied.start();
    expect(denied.state.value, GpsState.denied);
    expect(denied.position.value, isNull);
    booking.setRoute(to: Catalog.places[2]);
    expect(booking.fare.total, greaterThan(0));
  });

  Future<String> request() async {
    booking.setRoute(from: Catalog.places[0], to: Catalog.places[2]);
    await settleStreams();
    expect(await booking.requestRide(), isTrue);
    await settleStreams();
    return (await db.collection('bookings').get()).docs.last.id;
  }

  test('the captain moves live and only the captain moves the ride', () async {
    final captain = DemoCaptain(db, at: const LatLng(30.70, 73.12));
    await captain.moveTo(captain.at);
    final id = await request();
    expect(booking.stage.value, RideStage.searching);

    await captain.accept(id);
    await settleStreams();
    expect(booking.stage.value, RideStage.captainFound);
    expect(booking.driver.value!.name, 'Asif Khan');
    expect(booking.captainEta, greaterThan(1));
    final far = booking.captainEta;
    await captain.moveTo(booking.approach.value!.points[1]);
    await settleStreams();
    expect(booking.captainEta, lessThan(far));

    await captain.moveTo(Catalog.places[0].point);
    await settleStreams();
    expect(booking.carPosition, Catalog.places[0].point);
    // Being close is not enough: the captain says when they are there.
    expect(booking.stage.value, RideStage.captainFound);
    await captain.set(id, BookingStatus.captainArrived);
    await settleStreams();
    expect(booking.stage.value, RideStage.captainArrived);

    await captain.set(id, BookingStatus.onTrip);
    await settleStreams();
    expect(booking.stage.value, RideStage.onTrip);
    await captain.moveTo(booking.route.value!.points[1]);
    await settleStreams();
    expect(booking.progress.value, inExclusiveRange(0.1, 0.9));
    await captain.set(id, BookingStatus.arrived);
    await settleStreams();
    expect(booking.stage.value, RideStage.arrived);
  });

  test('when the captain gives the ride back, the search goes on', () async {
    final captain = DemoCaptain(db, at: home);
    final id = await request();
    await captain.accept(id);
    await settleStreams();
    await captain.giveBack(id);
    await settleStreams();
    expect(booking.stage.value, RideStage.searching);
    expect(booking.driver.value, isNull);
    await booking.cancelRide();
    expect(booking.stage.value, RideStage.planning);
  });

  test('a running ride comes back after the app was closed', () async {
    final id = await request();
    final fare = booking.fare.total.round();
    await DemoCaptain(db, at: home).accept(id);
    await settleStreams();
    await Get.delete<BookingController>();
    reopenApp(db);
    final again = Get.put(BookingController());
    await settleStreams();
    expect(again.stage.value, RideStage.captainFound);
    expect(again.fare.total.round(), fare);
    expect(again.dropoff.value!.name, Catalog.places[2].name);
  });

  test('an old request does not call captains again', () async {
    final id = await request();
    await Get.delete<BookingController>();
    await db.collection('bookings').doc(id).update({
      'createdAt': Timestamp.fromDate(
          DateTime.now().subtract(const Duration(minutes: 30)))
    });
    reopenApp(db);
    final again = Get.put(BookingController());
    await settleStreams();
    expect(again.stage.value, RideStage.planning);
    final b = await db.collection('bookings').doc(id).get();
    expect(b['status'], 'no_captain');
  });

  test('only free, close and reachable captains are shown', () async {
    final all = Get.find<HomeController>().nearbyDrivers;
    final near = DemoCaptain(db, at: home);
    await near.moveTo(home);
    await DemoCaptain(db, id: 'far', at: const LatLng(31.5, 74.3))
        .moveTo(const LatLng(31.5, 74.3));
    await DemoCaptain(db, id: 'busy', at: home).moveTo(home, busy: true);
    await DemoCaptain(db, id: uid, at: home).moveTo(home); // the rider
    final silent = DemoCaptain(db, id: 'silent', at: home);
    await silent.moveTo(home);
    await db.collection('drivers').doc('silent').update({
      'updatedAt': Timestamp.fromDate(
          DateTime.now().subtract(const Duration(minutes: 5)))
    });
    await settleStreams();
    expect(all.map((d) => d.id), ['captain_1']);
    await near.goOffline();
    await settleStreams();
    expect(all, isEmpty);
  });
}
