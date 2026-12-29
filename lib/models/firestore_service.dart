import 'package:cloud_firestore/cloud_firestore.dart';
import 'user_model.dart';

/// Firestore Service
/// Handles all database CRUD operations
class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection references
  CollectionReference get _usersCollection => _firestore.collection('users');
  CollectionReference get _ridesCollection => _firestore.collection('rides');

  /// Create user document in Firestore
  Future<void> createUser(UserModel user) async {
    try {
      await _usersCollection.doc(user.uid).set(user.toMap());
    } catch (e) {
      throw Exception('Failed to create user: $e');
    }
  }

  /// Get user document from Firestore
  Future<UserModel?> getUser(String uid) async {
    try {
      final doc = await _usersCollection.doc(uid).get();
      if (doc.exists) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get user: $e');
    }
  }

  /// Update user document in Firestore
  Future<void> updateUser(String uid, Map<String, dynamic> data) async {
    try {
      await _usersCollection.doc(uid).update(data);
    } catch (e) {
      throw Exception('Failed to update user: $e');
    }
  }

  /// Delete user document from Firestore
  Future<void> deleteUser(String uid) async {
    try {
      await _usersCollection.doc(uid).delete();
    } catch (e) {
      throw Exception('Failed to delete user: $e');
    }
  }

  /// Stream user data
  Stream<UserModel?> streamUser(String uid) {
    return _usersCollection.doc(uid).snapshots().map((snapshot) {
      if (snapshot.exists) {
        return UserModel.fromMap(snapshot.data() as Map<String, dynamic>);
      }
      return null;
    });
  }

  /// Create a ride document
  Future<String> createRide(Map<String, dynamic> rideData) async {
    try {
      final docRef = await _ridesCollection.add(rideData);
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create ride: $e');
    }
  }

  /// Get ride document
  Future<Map<String, dynamic>?> getRide(String rideId) async {
    try {
      final doc = await _ridesCollection.doc(rideId).get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get ride: $e');
    }
  }

  /// Get user's rides
  Future<List<Map<String, dynamic>>> getUserRides(String userId) async {
    try {
      final querySnapshot = await _ridesCollection
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      throw Exception('Failed to get user rides: $e');
    }
  }

  /// Stream user's rides
  Stream<List<Map<String, dynamic>>> streamUserRides(String userId) {
    return _ridesCollection
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => doc.data() as Map<String, dynamic>)
            .toList());
  }

  /// Update ride status
  Future<void> updateRideStatus(String rideId, String status) async {
    try {
      await _ridesCollection.doc(rideId).update({'status': status});
    } catch (e) {
      throw Exception('Failed to update ride status: $e');
    }
  }

  /// Delete ride
  Future<void> deleteRide(String rideId) async {
    try {
      await _ridesCollection.doc(rideId).delete();
    } catch (e) {
      throw Exception('Failed to delete ride: $e');
    }
  }

  /// Generic query method
  Future<List<Map<String, dynamic>>> queryCollection(
    String collectionPath, {
    String? whereField,
    dynamic whereValue,
    String? orderByField,
    bool descending = false,
    int? limit,
  }) async {
    try {
      Query query = _firestore.collection(collectionPath);

      if (whereField != null && whereValue != null) {
        query = query.where(whereField, isEqualTo: whereValue);
      }

      if (orderByField != null) {
        query = query.orderBy(orderByField, descending: descending);
      }

      if (limit != null) {
        query = query.limit(limit);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => doc.data() as Map<String, dynamic>)
          .toList();
    } catch (e) {
      throw Exception('Failed to query collection: $e');
    }
  }
}
