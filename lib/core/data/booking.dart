import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

/// The steps of a ride, as stored in `bookings/{id}.status`.
enum BookingStatus {
  searching('searching'),
  captainAssigned('captain_assigned'),
  captainArrived('captain_arrived'),
  onTrip('on_trip'),
  arrived('arrived'),
  completed('completed'),
  cancelled('cancelled'),
  noCaptain('no_captain');

  final String wire;
  const BookingStatus(this.wire);

  static BookingStatus? parse(Object? wire) {
    for (final s in values) {
      if (s.wire == wire) return s;
    }
    return null;
  }
}

/// One ride request, shared live between the rider and the captain.
class Booking {
  final String id;
  final BookingStatus status;
  final String riderId;
  final String riderName;
  final String riderPhone;
  final String pickup;
  final LatLng pickupPoint;
  final String dropoff;
  final LatLng dropoffPoint;
  final String rideType;
  final double km;
  final int minutes;
  final double fare;
  final String paymentMethod;
  final String? preferredDriverId;
  final String? driverId;
  final String driverName;
  final String driverPhone;
  final String vehicle;
  final String plate;
  final String color;
  final LatLng? driverPoint;
  final double? totalPaid;

  /// The captain confirmed cash or a transfer from the rider.
  final bool paidByHand;

  /// The rider paid from the wallet, but the captain has not received it yet.
  final bool owedToCaptain;
  final DateTime? createdAt;

  const Booking._({
    required this.id,
    required this.status,
    required this.riderId,
    required this.riderName,
    required this.riderPhone,
    required this.pickup,
    required this.pickupPoint,
    required this.dropoff,
    required this.dropoffPoint,
    required this.rideType,
    required this.km,
    required this.minutes,
    required this.fare,
    required this.paymentMethod,
    required this.preferredDriverId,
    required this.driverId,
    required this.driverName,
    required this.driverPhone,
    required this.vehicle,
    required this.plate,
    required this.color,
    required this.driverPoint,
    required this.totalPaid,
    required this.paidByHand,
    required this.owedToCaptain,
    required this.createdAt,
  });

  bool get paidFromWallet => paymentMethod == 'wallet';

  /// Null for documents written by older versions, which had no positions.
  static Booking? fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    if (d == null) return null;
    final status = BookingStatus.parse(d['status']);
    final from = _point(d['pickupPoint']), to = _point(d['dropoffPoint']);
    if (status == null || from == null || to == null) return null;
    String text(String key) => (d[key] ?? '').toString();
    double number(String key) => (d[key] as num?)?.toDouble() ?? 0;
    final created = d['createdAt'];
    return Booking._(
      id: doc.id,
      status: status,
      riderId: text('userId'),
      riderName: text('riderName'),
      riderPhone: text('riderPhone'),
      pickup: text('pickup'),
      pickupPoint: from,
      dropoff: text('dropoff'),
      dropoffPoint: to,
      rideType: text('rideType'),
      km: number('distanceKm'),
      minutes: number('minutes').round(),
      fare: number('fare'),
      paymentMethod: text('paymentMethod'),
      preferredDriverId: d['preferredDriverId'] as String?,
      driverId: d['driverId'] as String?,
      driverName: text('driverName'),
      driverPhone: text('driverPhone'),
      vehicle: text('vehicle'),
      plate: text('plate'),
      color: text('color'),
      driverPoint: _point(d['driverPoint']),
      totalPaid: (d['totalPaid'] as num?)?.toDouble(),
      paidByHand: d.containsKey('paidToCaptainAt'),
      owedToCaptain: status == BookingStatus.completed &&
          d['paymentStatus'] == 'paid' &&
          !d.containsKey('creditedAt'),
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }

  static LatLng? _point(Object? value) =>
      value is GeoPoint ? LatLng(value.latitude, value.longitude) : null;
}

GeoPoint toGeo(LatLng p) => GeoPoint(p.latitude, p.longitude);
