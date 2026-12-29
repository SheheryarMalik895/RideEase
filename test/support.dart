import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ride_ease/core/services/backend.dart';
import 'package:ride_ease/core/services/maps_api.dart';

const uid = 'rider_1';

/// In-memory Firebase with one signed-in rider.
Future<FakeFirebaseFirestore> fakeBackend(
    {bool signedIn = true, bool withData = false}) async {
  final db = FakeFirebaseFirestore();
  final user = MockUser(
      uid: uid, email: 'nasara@example.com', displayName: 'Nasara Friday');
  Backend.use(
      auth: MockFirebaseAuth(signedIn: signedIn, mockUser: user), db: db);
  if (withData) await _seed(db);
  return db;
}

/// Like opening the app again: a new session that finds the saved login.
void reopenApp(FakeFirebaseFirestore db) => Backend.use(
    auth: MockFirebaseAuth(signedIn: true, mockUser: MockUser(uid: uid)),
    db: db);

/// Map services without network, so rides fall back to the estimate.
MapsApi offlineMaps() =>
    MapsApi(client: MockClient((_) async => http.Response('', 503)));

Future<void> _seed(FakeFirebaseFirestore db) async {
  final now = DateTime.now();
  Timestamp ago(int hours) =>
      Timestamp.fromDate(now.subtract(Duration(hours: hours)));

  await db.collection('users').doc(uid).set({
    'uid': uid,
    'name': 'Nasara Friday',
    'phone': '+92 300 1112223',
    'city': 'Sahiwal',
    'emergencyContact': '+92 300 4445556',
  });
  await db
      .collection('wallets')
      .doc(uid)
      .set({'userId': uid, 'balance': 7980.0, 'currency': 'PKR'});
  for (final (title, amount, type, hours) in [
    ('Ride to High Street', 230.0, 'debit', 1),
    ('Top-up via Easypaisa', 5000.0, 'credit', 3),
    ('Ride to Farid Town', 410.0, 'debit', 27),
    ('Ride to COMSATS University', 640.0, 'debit', 52),
    // Written by the previous version of the app.
    ('Added Money via JazzCash', 2500.0, 'topup', 24 * 40),
  ]) {
    await db.collection('transactions').add({
      'userId': uid,
      'amount': amount,
      'type': type,
      'description': title,
      'method': 'Wallet',
      'status': 'completed',
      'createdAt': ago(hours),
    });
  }
  for (final (to, fare, hours) in [
    ('High Street', 230.0, 1),
    ('Farid Town', 410.0, 27),
    ('COMSATS University', 640.0, 52),
  ]) {
    await db.collection('rides').add({
      'userId': uid,
      'pickupLocation': 'Sadar Bazar',
      'dropoffLocation': to,
      'driverName': 'Asif Khan',
      'fare': fare,
      'currency': 'PKR',
      'rating': 5,
      'createdAt': ago(hours),
    });
  }
  await db.collection('cards').add({
    'userId': uid,
    'number': '**** **** **** 4364',
    'holder': 'Nasara Friday',
    'expiry': '08/28',
    'type': 'Visa',
    'isPrimary': true,
    'createdAt': ago(100),
  });
  await db.collection('cards').add({
    'userId': uid,
    'number': '**** **** **** 7216',
    'holder': 'Nasara Friday',
    'expiry': '11/27',
    'type': 'Mastercard',
    'isPrimary': false,
    'createdAt': ago(50),
  });
}

/// Lets stream events reach the controllers.
Future<void> settleStreams() async {
  for (var i = 0; i < 10; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void resetGet() {
  Get.testMode = true;
  Get.reset();
}
