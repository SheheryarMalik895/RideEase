import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Single access point for Firebase, so tests and previews can swap in fakes.
class Backend {
  Backend._();

  static FirebaseAuth? _auth;
  static FirebaseFirestore? _db;

  static FirebaseAuth get auth => _auth ?? FirebaseAuth.instance;
  static FirebaseFirestore get db => _db ?? FirebaseFirestore.instance;
  static String? get uid => auth.currentUser?.uid;

  @visibleForTesting
  static void use({required FirebaseAuth auth, required FirebaseFirestore db}) {
    _auth = auth;
    _db = db;
  }
}

/// Says what went wrong with a write in words the user can act on.
String whyItFailed(Object error) =>
    error is FirebaseException && error.code == 'permission-denied'
        ? 'The server refused this. Its security rules may be out of date.'
        : 'Check your internet and try again.';
