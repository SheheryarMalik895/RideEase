import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:ride_ease/app/modules/auth/auth_controller.dart';
import 'package:ride_ease/app/modules/booking/booking_controller.dart';
import 'package:ride_ease/app/modules/profile/profile_controller.dart';
import 'package:ride_ease/core/data/booking.dart';
import 'package:ride_ease/core/data/catalog.dart';
import 'package:ride_ease/core/services/backend.dart';
import 'package:ride_ease/core/utils/money.dart';
import 'package:ride_ease/presentation/home/controllers/home_controller.dart';
import 'package:ride_ease/presentation/wallet/controllers/card_controller.dart';
import 'package:ride_ease/presentation/wallet/controllers/wallet_controller.dart';

import 'demo_captain.dart';
import 'support.dart';

void main() {
  late FakeFirebaseFirestore db;

  setUp(() async {
    resetGet();
    db = await fakeBackend();
    Get.put(offlineMaps());
  });
  tearDown(() => Get.deleteAll(force: true)); // ends the timers

  Future<double?> storedBalance() async =>
      ((await db.collection('wallets').doc(uid).get()).data()?['balance']
              as num?)
          ?.toDouble();

  group('money and fares', () {
    test('formats rupees and dollars from the same stored amount', () {
      expect(Money.pkr(7980), 'Rs. 7,980');
      expect(Money.usd(7980), '\$28.50');
    });

    test('quote adds base, distance and platform fee', () {
      final q = Catalog.quote(Catalog.rideTypes.first, 4);
      expect(q.total, 50 + 25 * 4 + Catalog.platformFee);
    });

    test('distance is symmetric and zero for the same place', () {
      final a = Catalog.places[0].point, b = Catalog.places[4].point;
      expect(Catalog.roadKm(a, a), 0);
      expect(Catalog.roadKm(a, b), closeTo(Catalog.roadKm(b, a), 1e-9));
      expect(Catalog.roadKm(a, b), inInclusiveRange(4, 9));
    });
  });

  group('wallet', () {
    late WalletController wallet;
    setUp(() async {
      wallet = Get.put(WalletController());
      await settleStreams();
    });

    test('a new rider starts with nothing and nothing is seeded', () async {
      expect(wallet.balance.value, 0);
      expect(wallet.transactions, isEmpty);
      expect((await db.collection('wallets').get()).docs, isEmpty);
      expect((await db.collection('transactions').get()).docs, isEmpty);
    });

    test('top-up is counted once and uses a type the rules accept', () async {
      expect(await wallet.topUp(1000, 'Easypaisa'), isTrue);
      await settleStreams();
      expect(wallet.balance.value, 1000);
      expect(await storedBalance(), 1000);
      final tx = (await db.collection('transactions').get()).docs.single.data();
      expect(tx['type'], 'credit');
      expect((await db.collection('wallets').doc(uid).get()).data()!['userId'],
          uid);
    });

    test('ride payment lowers the balance and writes a debit', () async {
      await wallet.topUp(1000, 'Easypaisa');
      await settleStreams();
      expect(await wallet.payForRide(230, 'Ride', 'b1'), isTrue);
      await settleStreams();
      expect(wallet.balance.value, 770);
      expect(wallet.transactions.where((t) => !t.isCredit).single.amount, 230);
    });

    test('ride payment is refused when the balance is too low', () async {
      expect(await wallet.payForRide(230, 'Ride', 'b1'), isFalse);
      expect(await storedBalance(), isNull);
    });

    test('a promo code works once', () async {
      expect(await wallet.redeem(' welcome10 '), isTrue);
      await settleStreams();
      expect(await wallet.redeem('WELCOME10'), isFalse);
      expect(await storedBalance(), 1000);
      expect(await wallet.redeem('NOPE'), isFalse);
    });

    test('week totals ignore other weeks and credits', () {
      WalletTx tx(DateTime date, double amount, {bool credit = false}) =>
          WalletTx(
              id: '$date',
              title: '',
              amount: amount,
              isCredit: credit,
              method: '',
              date: date);
      final wednesday = DateTime(2026, 12, 30, 12);
      wallet.transactions.assignAll([
        tx(DateTime(2026, 12, 28, 0, 0), 100), // Monday 00:00
        tx(DateTime(2026, 12, 30, 9), 50),
        tx(DateTime(2026, 12, 30, 10), 999, credit: true),
        tx(DateTime(2026, 12, 27, 23, 59), 700), // Sunday before
        tx(DateTime(2027, 1, 4), 700), // Monday after
      ]);
      final week = wallet.spendingForWeek(wednesday);
      expect(week[1], 100);
      expect(week[3], 50);
      expect(week.values.reduce((a, b) => a + b), 150);
    });

    test('top-ups saved by the old version still count as money in', () async {
      await db.collection('transactions').add({
        'userId': uid,
        'amount': 500,
        'type': 'topup',
        'createdAt': Timestamp.now()
      });
      await settleStreams();
      expect(wallet.transactions.single.isCredit, isTrue);
    });
  });

  group('cards', () {
    test('number and expiry are checked', () {
      expect(CardController.validateNumber('4242 4242 4242 4242'), isNull);
      expect(CardController.validateNumber('4242 4242 4242 4241'), isNotNull);
      expect(CardController.validateNumber('4242'), isNotNull);
      final now = DateTime(2026, 12, 28);
      expect(CardController.validateExpiry('12/26', now: now), isNull);
      expect(CardController.validateExpiry('11/26', now: now), isNotNull);
      expect(CardController.validateExpiry('13/28', now: now), isNotNull);
    });

    test('stores the last four digits only and keeps one primary', () async {
      final cards = Get.put(CardController());
      await settleStreams();
      await cards.addCard(
          number: '4242 4242 4242 4242', holder: 'A', expiry: '08/28');
      await settleStreams();
      await cards.addCard(
          number: '5555 5555 5555 4444', holder: 'A', expiry: '08/28');
      await settleStreams();
      final stored = (await db.collection('cards').get()).docs;
      expect(stored.every((d) => !d.data().toString().contains('4242 4242')),
          isTrue);
      expect(cards.cards.where((c) => c.isPrimary).length, 1);
      await cards.deleteCard(cards.primary!);
      await settleStreams();
      expect(cards.cards.single.isPrimary, isTrue);
      expect(cards.cards.single.type, 'Mastercard');
    });
  });

  group('profile', () {
    test('shows the account, never someone else\'s defaults', () async {
      final profile = Get.put(ProfileController());
      await settleStreams();
      expect(profile.displayName, 'Nasara Friday');
      expect(profile.phone.value, '');
      expect((await db.collection('users').get()).docs, isEmpty);
    });

    test('old rides in dollars are converted to rupees', () async {
      await db.collection('rides').add({'userId': uid, 'fare': 10.0});
      final profile = Get.put(ProfileController());
      await settleStreams();
      expect(profile.rides.single.farePkr, 2800);
    });
  });

  group('captains', () {
    test('watching the map never writes captain positions', () async {
      Get.put(HomeController());
      await settleStreams();
      expect((await db.collection('drivers').get()).docs, isEmpty);
    });

    test('broken captain documents are skipped', () async {
      await db.collection('drivers').add({'isOnline': true});
      await db.collection('drivers').doc('ok').set({
        'isOnline': true,
        'name': 'Real',
        'latitude': 30.66,
        'longitude': 73.1,
        'updatedAt': Timestamp.now()
      });
      final home = Get.put(HomeController());
      await settleStreams();
      expect(home.nearbyDrivers.map((d) => d.name), ['Real']);
    });
  });

  group('booking', () {
    late BookingController booking;
    late WalletController wallet;
    late DemoCaptain captain;

    setUp(() async {
      Get.put(HomeController());
      Get.put(ProfileController());
      wallet = Get.put(WalletController());
      booking = Get.put(BookingController(
          searchTimeout: const Duration(milliseconds: 60),
          preferredFor: const Duration(milliseconds: 20)));
      captain = DemoCaptain(db, at: Catalog.places[1].point);
      await settleStreams();
      booking.setRoute(from: Catalog.places[0], to: Catalog.places[2]);
      await settleStreams();
    });

    Future<Map<String, dynamic>> stored() async =>
        (await db.collection('bookings').get()).docs.single.data();
    Future<String> request() async {
      expect(await booking.requestRide(), isTrue);
      await settleStreams();
      return (await db.collection('bookings').get()).docs.single.id;
    }

    Future<String> ride() async {
      final id = await request();
      await captain.accept(id);
      for (final step in [
        BookingStatus.captainArrived,
        BookingStatus.onTrip,
        BookingStatus.arrived
      ]) {
        await captain.set(id, step);
      }
      await settleStreams();
      expect(booking.stage.value, RideStage.arrived);
      return id;
    }

    test('the bill equals the offer, plus the tip', () async {
      final offer = booking.fare.total.roundToDouble();
      await ride();
      final receipt = await booking.settle(rating: 4, tip: 50);
      expect(receipt!.total, offer + 50);
      expect(receipt.due, offer + 50); // by hand to the captain
      final saved = (await db.collection('rides').get()).docs.single.data();
      expect(saved['fare'], offer + 50);
      expect(saved['currency'], 'PKR');
      expect(saved['rating'], 4);
      expect(saved['driverId'], captain.id);
      expect((await stored())['status'], 'completed');
      expect(booking.isActive, isFalse);
    });

    test('the rider sets the fare within sensible limits', () async {
      final usual = booking.fare.usual; // about 290
      booking.changeFare(10);
      expect(booking.fare.total, (usual / 10).ceil() * 10); // a round amount
      booking.changeFare(-10);
      expect(booking.fare.total, (usual / 10).floor() * 10);
      for (var i = 0; i < 200; i++) {
        booking.changeFare(-10);
      }
      expect(booking.fare.total, closeTo(usual * 0.6, 1));
      expect(booking.canLowerFare, isFalse);
      for (var i = 0; i < 200; i++) {
        booking.changeFare(10);
      }
      expect(booking.fare.total, closeTo(usual * 3, 1));
      expect(booking.canRaiseFare, isFalse);
      booking.rideType.value = Catalog.rideTypes.first;
      expect(booking.fareChange.value, 0); // a new vehicle, a new offer
    });

    test('captains get the rider\'s own fare and a raised one', () async {
      booking.changeFare(-20);
      final mine = booking.fare.total.round();
      await request();
      expect((await stored())['fare'], mine);
      await booking.raiseFare(50);
      await settleStreams();
      expect((await stored())['fare'], mine + 50);
      expect(booking.fare.total.round(), mine + 50);
      booking.changeFare(-10); // too late, only raising is possible
      expect(booking.fare.total.round(), mine + 50);
    });

    test('the fare cannot be raised after a captain accepted', () async {
      final id = await request();
      final fare = (await stored())['fare'];
      await captain.accept(id);
      await booking.raiseFare(50);
      expect((await stored())['fare'], fare);
    });

    test('wallet rides are charged once', () async {
      await wallet.topUp(5000, 'Easypaisa');
      await settleStreams();
      booking.payment.value = Catalog.payments.firstWhere((p) => p.isWallet);
      await ride();
      final receipt = await booking.settle(rating: 5, tip: 0);
      await settleStreams();
      expect(receipt!.due, 0);
      expect(wallet.balance.value, 5000 - receipt.total);
      expect(await booking.settle(rating: 5, tip: 0), isNull);
    });

    test('a paid ride is never charged a second time', () async {
      await wallet.topUp(5000, 'Easypaisa');
      await settleStreams();
      booking.payment.value = Catalog.payments.firstWhere((p) => p.isWallet);
      final id = await ride();
      final receipt = await booking.settle(rating: 5, tip: 0);
      // The answer got lost and the rider presses pay again.
      expect(await wallet.payForRide(receipt!.total, 'Ride', id), isTrue);
      await settleStreams();
      expect(wallet.balance.value, 5000 - receipt.total);
      expect(wallet.transactions.where((t) => !t.isCredit), hasLength(1));
      expect((await db.collection('rides').get()).docs, hasLength(1));
      expect((await stored())['paymentStatus'], 'paid');
    });

    test('an empty wallet keeps the ride open instead of "success"', () async {
      booking.payment.value = Catalog.payments.firstWhere((p) => p.isWallet);
      await ride();
      expect(await booking.settle(rating: 5, tip: 0), isNull);
      expect(booking.stage.value, RideStage.arrived);
      expect((await db.collection('rides').get()).docs, isEmpty);
      expect((await stored())['status'], 'arrived');
    });

    test('cash given at the pickup is not asked for again', () async {
      final id = await request();
      await captain.accept(id);
      await captain.set(id, BookingStatus.captainArrived);
      await captain.confirmPayment(id);
      await settleStreams();
      expect(booking.paidByHand.value, isTrue);
      booking.choosePayment(Catalog.payments.firstWhere((p) => p.isWallet));
      expect(booking.payment.value.id, 'cash'); // paid already
      await captain.set(id, BookingStatus.onTrip);
      await captain.set(id, BookingStatus.arrived);
      await settleStreams();
      final receipt = await booking.settle(rating: 5, tip: 50);
      expect(receipt!.due, 50); // only the tip
    });

    test('the payment method can change during the ride', () async {
      await request();
      booking.choosePayment(
          Catalog.payments.firstWhere((p) => p.id == 'easypaisa'));
      await settleStreams();
      expect((await stored())['paymentMethod'], 'easypaisa');
    });

    test('cancelling stops the search', () async {
      await request();
      await booking.cancelRide();
      expect(booking.stage.value, RideStage.planning);
      expect((await stored())['status'], 'cancelled');
    });

    test('nobody answers: the request ends and can be sent again', () async {
      await request();
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(booking.stage.value, RideStage.planning);
      expect(booking.dropoff.value, isNotNull);
      expect((await stored())['status'], 'no_captain');
    });

    test('the asked-for captain is first, then everybody', () async {
      booking.preferredDriverId = captain.id;
      await request();
      expect((await stored())['preferredDriverId'], captain.id);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect((await stored())['preferredDriverId'], isNull);
    });

    test('the route is locked while a ride is running', () async {
      await request();
      booking.setRoute(to: Catalog.places[5]);
      booking.swapRoute();
      expect(booking.dropoff.value!.id, Catalog.places[2].id);
    });
  });

  group('auth', () {
    test('error codes become plain sentences', () {
      expect(
          AuthController.authMessage(
              FirebaseAuthException(code: 'invalid-credential')),
          'Email or password is incorrect.');
    });

    test('sign-up saves the name the rider typed', () async {
      db = await fakeBackend(signedIn: false);
      final auth = Get.put(AuthController());
      await auth.signUp('Ali Raza', 'ali@example.com', 'secret1');
      final doc = (await db.collection('users').get()).docs.single.data();
      expect(doc['name'], 'Ali Raza');
      expect(doc['uid'], Backend.uid);
    });
  });
}
