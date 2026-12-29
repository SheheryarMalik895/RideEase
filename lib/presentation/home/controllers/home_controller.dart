import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../../app/location_controller.dart';
import '../../../core/data/catalog.dart';
import '../../../core/services/backend.dart';

class DriverModel {
  final String id;
  final String name;
  final double rating;
  final String vehicleName;
  final String plate;
  final String color;
  final String phone;
  final double latitude;
  final double longitude;
  final String vehicleType;

  const DriverModel({
    required this.id,
    required this.name,
    required this.rating,
    required this.vehicleName,
    required this.plate,
    required this.color,
    required this.phone,
    required this.latitude,
    required this.longitude,
    this.vehicleType = 'Comfort',
  });

  LatLng get point => LatLng(latitude, longitude);

  DriverModel movedTo(LatLng at, {required double rating}) => DriverModel(
      id: id,
      name: name,
      rating: rating,
      vehicleName: vehicleName,
      plate: plate,
      color: color,
      phone: phone,
      latitude: at.latitude,
      longitude: at.longitude,
      vehicleType: vehicleType);

  /// Null when the document has no usable name or position.
  static DriverModel? fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const {};
    final name = (data['name'] ?? data['driverName'])?.toString() ?? '';
    final lat = data['latitude'], lng = data['longitude'];
    if (name.isEmpty || lat is! num || lng is! num) return null;
    final rating = data['rating'];
    return DriverModel(
      id: doc.id,
      name: name,
      rating: rating is num ? rating.toDouble() : 0,
      vehicleName: (data['vehicleName'] ?? data['carModel'] ?? '').toString(),
      plate: (data['plate'] ?? data['plateNumber'] ?? '').toString(),
      color: (data['color'] ?? '').toString(),
      phone: (data['phone'] ?? '').toString(),
      latitude: lat.toDouble(),
      longitude: lng.toDouble(),
      vehicleType: (data['vehicleType'] ?? 'Comfort').toString(),
    );
  }
}

/// Free captains around the rider, live from their own phones.
class HomeController extends GetxController {
  static const _radiusKm = 15.0;

  /// A captain whose phone went silent is not offered to riders.
  static const _silentAfter = Duration(minutes: 2);

  final nearbyDrivers = <DriverModel>[].obs;
  final tab = 0.obs;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _driversSub;
  Timer? _refresh;
  List<(DriverModel, DateTime)> _online = const [];

  LocationController? get _gps => Get.isRegistered<LocationController>()
      ? Get.find<LocationController>()
      : null;

  @override
  void onInit() {
    super.onInit();
    final gps = _gps;
    if (gps != null) ever(gps.position, (_) => _update());
    _refresh = Timer.periodic(const Duration(seconds: 30), (_) => _update());
    _authSub = Backend.auth.authStateChanges().listen((user) {
      _driversSub?.cancel();
      _online = const [];
      _update();
      if (user == null) {
        tab.value = 0;
        return;
      }
      _driversSub = Backend.db
          .collection('drivers')
          .where('isOnline', isEqualTo: true)
          .snapshots()
          .listen((snapshot) {
        _online = [
          for (final doc in snapshot.docs)
            if (doc.id != user.uid && doc.data()['isBusy'] != true)
              if ((DriverModel.fromFirestore(doc), _seen(doc.data()))
                  case (final DriverModel d, final DateTime at))
                (d, at)
        ];
        _update();
      }, onError: (Object e) => debugPrint('Captains stream: $e'));
    });
  }

  /// The write is still on its way when the server time is missing.
  static DateTime? _seen(Map<String, dynamic> data) {
    if (!data.containsKey('updatedAt')) return null;
    final at = data['updatedAt'];
    return at is Timestamp ? at.toDate() : DateTime.now();
  }

  void _update() {
    final here = _gps?.position.value ?? Catalog.cityCenter;
    final limit = DateTime.now().subtract(_silentAfter);
    nearbyDrivers.assignAll([
      for (final (d, seen) in _online)
        if (seen.isAfter(limit) && Catalog.roadKm(here, d.point) <= _radiusKm) d
    ]..sort((a, b) => Catalog.roadKm(here, a.point)
        .compareTo(Catalog.roadKm(here, b.point))));
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _driversSub?.cancel();
    _refresh?.cancel();
    super.onClose();
  }
}
