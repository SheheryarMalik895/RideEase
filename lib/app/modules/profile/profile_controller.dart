import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/services/backend.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../services/cloudinary_service.dart';

class RideRecord {
  final String dropoff;
  final String pickup;
  final String driver;
  final double farePkr;
  final int rating;
  final DateTime? date;

  const RideRecord({
    required this.dropoff,
    required this.pickup,
    required this.driver,
    required this.farePkr,
    required this.rating,
    required this.date,
  });

  factory RideRecord.fromFirestore(
      QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final fare = d['fare'], rating = d['rating'], created = d['createdAt'];
    final amount = fare is num ? fare.toDouble() : 0.0;
    return RideRecord(
      dropoff: (d['dropoffLocation'] ?? d['dropoff'] ?? 'Ride').toString(),
      pickup: (d['pickupLocation'] ?? d['pickup'] ?? '').toString(),
      driver: (d['driverName'] ?? '').toString(),
      // Earlier versions saved fares in USD without a currency.
      farePkr: d['currency'] == 'PKR' ? amount : amount * Money.pkrPerUsd,
      rating: rating is num ? rating.round() : 0,
      date: created is Timestamp
          ? created.toDate()
          : DateTime.tryParse('${d['timestamp']}'),
    );
  }
}

class ProfileController extends GetxController {
  final name = ''.obs;
  final email = ''.obs;
  final phone = ''.obs;
  final city = ''.obs;
  final emergencyContact = ''.obs;
  final photoUrl = ''.obs;
  final rides = <RideRecord>[].obs;
  final isLoading = false.obs;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ridesSub;

  String get displayName => name.value.isNotEmpty
      ? name.value
      : (email.value.isNotEmpty ? email.value.split('@').first : 'Rider');
  String get firstName => displayName.split(' ').first;

  @override
  void onInit() {
    super.onInit();
    _authSub = Backend.auth.authStateChanges().listen((user) {
      _userSub?.cancel();
      _ridesSub?.cancel();
      _clear();
      if (user != null) _listen(user);
    });
  }

  void _clear() {
    for (final field in [
      name,
      email,
      phone,
      city,
      emergencyContact,
      photoUrl
    ]) {
      field.value = '';
    }
    rides.clear();
  }

  void _listen(User user) {
    name.value = user.displayName ?? '';
    email.value = user.email ?? '';
    photoUrl.value = user.photoURL ?? '';

    _userSub =
        Backend.db.collection('users').doc(user.uid).snapshots().listen((doc) {
      final d = doc.data();
      if (d == null) return;
      void fill(RxString field, String key) {
        if (d[key] != null) field.value = d[key].toString();
      }

      fill(name, 'name');
      fill(phone, 'phone');
      fill(city, 'city');
      fill(emergencyContact, 'emergencyContact');
      fill(photoUrl, 'profileImageUrl');
    }, onError: (Object e) => debugPrint('Profile stream: $e'));

    _ridesSub = Backend.db
        .collection('rides')
        .where('userId', isEqualTo: user.uid)
        .snapshots()
        .listen((snapshot) {
      final old = DateTime(2000);
      rides.assignAll(snapshot.docs.map(RideRecord.fromFirestore).toList()
        ..sort((a, b) => (b.date ?? old).compareTo(a.date ?? old)));
    }, onError: (Object e) => debugPrint('Rides stream: $e'));
  }

  Future<bool> saveProfile(
          {required String name,
          required String phone,
          required String city}) =>
      _save({'name': name.trim(), 'phone': phone.trim(), 'city': city.trim()},
          'Profile saved');

  Future<bool> saveEmergencyContact(String number) =>
      _save({'emergencyContact': number.trim()}, 'Emergency contact saved');

  Future<bool> _save(Map<String, dynamic> data, String success) async {
    final uid = Backend.uid;
    if (uid == null) return false;
    isLoading.value = true;
    try {
      await Backend.db.collection('users').doc(uid).set({
        ...data,
        'uid': uid,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 12));
      toast(success, 'Your changes are up to date.');
      return true;
    } catch (e) {
      debugPrint('Profile save failed: $e');
      toast('Not saved', 'Check your connection and try again.', error: true);
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> changePhoto(ImageSource source) async {
    final uid = Backend.uid;
    if (uid == null) return;
    try {
      final file = await ImagePicker().pickImage(
          source: source, maxWidth: 1024, maxHeight: 1024, imageQuality: 85);
      if (file == null) return;
      isLoading.value = true;
      final url = await CloudinaryService().uploadImage(
          await file.readAsBytes(),
          '${uid}_${DateTime.now().millisecondsSinceEpoch}.jpg');
      if (await _save({'profileImageUrl': url}, 'Photo updated')) {
        photoUrl.value = url;
      }
    } catch (e) {
      debugPrint('Photo upload failed: $e');
      toast('Photo not updated', 'The upload did not finish. Try again.',
          error: true);
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _userSub?.cancel();
    _ridesSub?.cancel();
    super.onClose();
  }
}
