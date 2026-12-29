// File: firebase_options.dart

import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => web;

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyAZnB8Mn9MMPwOMO-oFGK7OzDTHhRqgPeY",
    authDomain: "rideease-7fe7f.firebaseapp.com",
    databaseURL: "https://rideease-7fe7f-default-rtdb.firebaseio.com",
    projectId: "rideease-7fe7f",
    storageBucket: "rideease-7fe7f.firebasestorage.app",
    messagingSenderId: "246643439112",
    appId: "1:246643439112:web:02bb31dafb5fc57d5043bd",
    measurementId: "G-TGP6N8C9NK",
  );
}
