import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/ride_model.dart';
import '../models/wallet_model.dart';
import '../models/promo_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // User operations
  Future<void> createUser(UserModel user) async {
    await _firestore.collection('users').doc(user.uid).set(user.toMap());
  }

  Future<UserModel?> getUser(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists) {
      return UserModel.fromMap(doc.data()!);
    }
    return null;
  }

  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    await _firestore.collection('users').doc(uid).update(data);
  }

  // Ride operations
  Future<void> createRide(RideModel ride) async {
    await _firestore.collection('rides').doc(ride.id).set(ride.toJson());
  }

  Future<void> updateRide(String rideId, Map<String, dynamic> data) async {
    await _firestore.collection('rides').doc(rideId).update(data);
  }

  Future<List<RideModel>> getUserRides(String userId) async {
    final snapshot = await _firestore
        .collection('rides')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .get();

    return snapshot.docs.map((doc) => RideModel.fromJson(doc.data())).toList();
  }

  Stream<List<RideModel>> getUserRidesStream(String userId) {
    return _firestore
        .collection('rides')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => RideModel.fromJson(doc.data()))
            .toList());
  }

  // Wallet operations
  Future<WalletModel?> getWallet(String userId) async {
    final doc = await _firestore.collection('wallets').doc(userId).get();
    if (doc.exists) {
      return WalletModel.fromJson(doc.data()!);
    }
    return null;
  }

  Future<void> updateWalletBalance(String userId, double newBalance) async {
    await _firestore.collection('wallets').doc(userId).update({
      'balance': newBalance,
    });
  }

  Future<void> addTransaction(
      String userId, TransactionModel transaction) async {
    await _firestore
        .collection('wallets')
        .doc(userId)
        .collection('transactions')
        .doc(transaction.id)
        .set(transaction.toJson());
  }

  // Promo operations
  Future<List<PromoModel>> getActivePromos() async {
    final snapshot = await _firestore
        .collection('promos')
        .where('isActive', isEqualTo: true)
        .get();

    return snapshot.docs.map((doc) => PromoModel.fromJson(doc.data())).toList();
  }

  Future<PromoModel?> validatePromo(String code) async {
    final snapshot = await _firestore
        .collection('promos')
        .where('code', isEqualTo: code)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      return PromoModel.fromJson(snapshot.docs.first.data());
    }
    return null;
  }
}
