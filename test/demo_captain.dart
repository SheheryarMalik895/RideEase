import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';
import 'package:ride_ease/core/data/booking.dart';
import 'package:ride_ease/core/data/catalog.dart';
import 'package:ride_ease/core/services/maps_api.dart';

/// Plays a captain's phone in tests and in the preview, through the same
/// documents the real captain screen writes. Never part of the app itself.
class DemoCaptain {
  final FirebaseFirestore db;
  final String id;
  final String name;
  final String type;
  final String vehicle;
  LatLng at;

  DemoCaptain(this.db,
      {this.id = 'captain_1',
      this.name = 'Asif Khan',
      this.type = 'Mini',
      this.vehicle = 'Suzuki Alto',
      required this.at});

  DocumentReference<Map<String, dynamic>> get _me =>
      db.collection('drivers').doc(id);
  DocumentReference<Map<String, dynamic>> _ride(String booking) =>
      db.collection('bookings').doc(booking);

  Future<void> moveTo(LatLng to, {bool busy = false}) {
    at = to;
    return _me.set({
      'name': name,
      'vehicleType': type,
      'vehicleName': vehicle,
      'plate': 'SLM-2417',
      'color': 'White',
      'isOnline': true,
      'isBusy': busy,
      'latitude': to.latitude,
      'longitude': to.longitude,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> goOffline() => _me.update({
        'isOnline': false,
        'latitude': FieldValue.delete(),
        'longitude': FieldValue.delete(),
      });

  Future<void> accept(String booking) => _ride(booking).update({
        'status': BookingStatus.captainAssigned.wire,
        'driverId': id,
        'driverName': name,
        'driverPhone': '+92 300 7654321',
        'vehicle': vehicle,
        'plate': 'SLM-2417',
        'color': 'White',
        'driverPoint': toGeo(at),
        'acceptedAt': FieldValue.serverTimestamp(),
      });

  Future<void> set(String booking, BookingStatus status) =>
      _ride(booking).update({'status': status.wire});

  Future<void> confirmPayment(String booking) =>
      _ride(booking).update({'paidToCaptainAt': FieldValue.serverTimestamp()});

  Future<void> giveBack(String booking) => _ride(booking).update({
        'status': BookingStatus.searching.wire,
        for (final f in const [
          'driverId',
          'driverName',
          'driverPhone',
          'vehicle',
          'plate',
          'color',
          'driverPoint',
          'acceptedAt'
        ])
          f: FieldValue.delete(),
      });
}

/// A rider's request as the app writes it.
Map<String, dynamic> demoRequest(
        {String rider = 'rider_2',
        required Place from,
        required Place to,
        String type = 'Mini',
        int fare = 400,
        String payment = 'cash',
        String? preferred}) =>
    {
      'userId': rider,
      'riderName': 'Hira',
      'pickup': from.name,
      'pickupPoint': toGeo(from.point),
      'dropoff': to.name,
      'dropoffPoint': toGeo(to.point),
      'rideType': type,
      'distanceKm': 5.2,
      'minutes': 13,
      'fare': fare,
      'currency': 'PKR',
      'paymentMethod': payment,
      if (preferred != null) 'preferredDriverId': preferred,
      'status': BookingStatus.searching.wire,
      'createdAt': FieldValue.serverTimestamp(),
    };

/// Keeps the preview alive: captains that answer requests and drive by
/// themselves, and a rider who calls when the viewer goes online as a captain.
class DemoTown {
  DemoTown(this.db, this.maps, this.viewer);

  final FirebaseFirestore db;
  final MapsApi maps;
  final String viewer;
  final _taken = <String>{};
  bool _called = false;

  Future<void> open() async {
    final around = Catalog.places[0].point;
    LatLng near(double lat, double lng) =>
        LatLng(around.latitude + lat, around.longitude + lng);
    final captains = [
      DemoCaptain(db, at: near(0.006, 0.004)),
      DemoCaptain(db,
          id: 'captain_2',
          name: 'Bilal Ahmed',
          type: 'Comfort',
          vehicle: 'Honda City',
          at: near(-0.005, 0.007)),
      DemoCaptain(db,
          id: 'captain_3',
          name: 'Usman Ali',
          type: 'Moto',
          vehicle: 'Honda CD 70',
          at: near(0.003, -0.006)),
      DemoCaptain(db,
          id: 'captain_4',
          name: 'Kamran Shah',
          type: 'Executive',
          vehicle: 'Toyota Corolla',
          at: near(-0.008, -0.003)),
    ];
    for (final c in captains) {
      await c.moveTo(c.at);
    }
    Timer.periodic(const Duration(seconds: 20), (_) {
      for (final c in captains) {
        c.moveTo(c.at, busy: _taken.contains(c.id));
      }
    });
    db
        .collection('bookings')
        .where('status', isEqualTo: BookingStatus.searching.wire)
        .snapshots()
        .listen((s) {
      for (final doc in s.docs) {
        final b = Booking.fromFirestore(doc);
        if (b == null || b.riderId != viewer || !_taken.add(b.id)) continue;
        _drive(captains.firstWhere((c) => c.type == b.rideType), b);
      }
    });
    db.collection('drivers').doc(viewer).snapshots().listen((doc) {
      if (doc.data()?['isOnline'] == true && !_called) {
        _called = true;
        _call(doc.data()!['vehicleType'] as String);
      }
    });
  }

  Future<bool> _is(String booking, BookingStatus status) async {
    final now = await db.collection('bookings').doc(booking).get();
    return now.data()?['status'] == status.wire;
  }

  Future<void> _drive(DemoCaptain c, Booking b) async {
    await Future<void>.delayed(const Duration(seconds: 5));
    if (!await _is(b.id, BookingStatus.searching)) return;
    await c.accept(b.id);
    await _follow(c, b.pickupPoint, 15);
    if (!await _is(b.id, BookingStatus.captainAssigned)) return;
    await c.set(b.id, BookingStatus.captainArrived);
    await Future<void>.delayed(const Duration(seconds: 6));
    if (!await _is(b.id, BookingStatus.captainArrived)) return;
    await c.set(b.id, BookingStatus.onTrip);
    await _follow(c, b.dropoffPoint, 30);
    await c.set(b.id, BookingStatus.arrived);
  }

  Future<void> _follow(DemoCaptain c, LatLng to, int seconds) async {
    final way = await maps.route(c.at, to) ?? RoadRoute.straight(c.at, to);
    for (var s = 1; s <= seconds; s++) {
      await Future<void>.delayed(const Duration(seconds: 1));
      await c.moveTo(way.at(s / seconds), busy: true);
    }
  }

  Future<void> _call(String type) async {
    await Future<void>.delayed(const Duration(seconds: 4));
    final at = await db.collection('drivers').doc(viewer).get();
    final here = LatLng((at.data()!['latitude'] as num).toDouble(),
        (at.data()!['longitude'] as num).toDouble());
    final places = Catalog.placesNear(here);
    final ref = db.collection('bookings').doc();
    await ref.set(demoRequest(
        from: places[1], to: places[4], type: type, payment: 'wallet'));
    ref.snapshots().listen((doc) async {
      final b = Booking.fromFirestore(doc);
      if (b?.status != BookingStatus.arrived || !_taken.add(b!.id)) return;
      await Future<void>.delayed(const Duration(seconds: 3));
      await ref.update({
        'status': BookingStatus.completed.wire,
        'totalPaid': b.fare + 50,
        'paymentStatus': 'paid',
        'rating': 5,
      });
    });
  }
}
