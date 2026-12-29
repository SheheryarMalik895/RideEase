import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/data/booking.dart';
import '../../../core/data/catalog.dart';
import '../../../core/services/backend.dart';
import '../../../core/services/maps_api.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../presentation/home/controllers/home_controller.dart';
import '../../../presentation/wallet/controllers/wallet_controller.dart';
import '../../location_controller.dart';
import '../profile/profile_controller.dart';

enum RideStage {
  planning,
  searching,
  captainFound,
  captainArrived,
  onTrip,
  arrived
}

/// The rider's side of a ride. While a ride is running, `bookings/{id}` in
/// Firestore is the single source of truth: the captain's phone changes it and
/// every screen here follows.
class BookingController extends GetxController {
  BookingController({
    this.searchTimeout = const Duration(minutes: 2),
    this.preferredFor = const Duration(seconds: 30),
  });

  /// How long to look for a captain before giving up.
  final Duration searchTimeout;

  /// How long only the captain the rider asked for may accept.
  final Duration preferredFor;

  final _maps = Get.isRegistered<MapsApi>() ? Get.find<MapsApi>() : MapsApi();

  final pickup = Catalog.places.first.obs;
  final dropoff = Rxn<Place>();
  final rideType = Catalog.rideTypes[1].obs;
  final payment = Catalog.payments.first.obs;
  final stage = RideStage.planning.obs;
  final busy = false.obs;

  /// Rupees the rider adds to the usual fare, or takes off.
  final fareChange = 0.0.obs;

  /// True once the captain confirmed cash or a transfer.
  final paidByHand = false.obs;

  /// The captain of this ride, with their live position.
  final driver = Rxn<DriverModel>();

  /// Pickup to drop-off along real streets, once it has loaded.
  final route = Rxn<RoadRoute>();
  final progress = 0.0.obs;

  /// The captain's way to the pickup.
  final approach = Rxn<RoadRoute>();
  final approachProgress = 0.0.obs;

  /// True while the pickup follows the rider's GPS position.
  final pickupIsLive = true.obs;

  String? preferredDriverId;
  String? _bookingId;
  final _agreed = Rxn<(FareQuote, double, int)>();

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _bookingSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _driverSub;
  Timer? _searchTimer;
  Timer? _preferredTimer;
  Timer? _pickupTimer;
  DateTime _pickupMovedAt = DateTime(2000);
  (LatLng, LatLng)? _routeEnds;
  bool _routeQueued = false;

  LocationController? get _gps => Get.isRegistered<LocationController>()
      ? Get.find<LocationController>()
      : null;
  CollectionReference<Map<String, dynamic>> get _bookings =>
      Backend.db.collection('bookings');

  @override
  void onInit() {
    super.onInit();
    everAll([pickup, dropoff], (_) => _queueRoute());
    everAll([dropoff, rideType], (_) => fareChange.value = 0.0);
    final gps = _gps;
    if (gps != null) ever(gps.position, _followRider);
    _authSub = Backend.auth.authStateChanges().listen((user) {
      if (isActive) reset();
      if (user != null) _restore(user.uid);
    });
  }

  // ---------------------------------------------------------------- planning

  RoadRoute get _way =>
      route.value ??
      RoadRoute.straight(
          pickup.value.point, dropoff.value?.point ?? pickup.value.point);

  // Fixed once the ride is requested, so the bill always matches the offer.
  FareQuote get fare => _agreed.value?.$1 ?? _offer;
  double get km => _agreed.value?.$2 ?? (dropoff.value == null ? 0 : _way.km);
  int get minutes => _agreed.value?.$3 ?? _way.minutes;

  FareQuote get _offer {
    final q = Catalog.quote(rideType.value, km);
    return q.offering(q.usual + _within(q, fareChange.value));
  }

  /// Between 40% below the usual fare, which hardly any captain would accept,
  /// and three times the usual fare.
  static double _within(FareQuote q, double change) =>
      change.clamp(q.usual * -0.4, q.usual * 2);

  /// One press on plus or minus.
  int get fareStep => switch (fare.usual) {
        < 500 => 10,
        < 1500 => 20,
        _ => 50,
      };
  bool get canLowerFare => _changed(-fareStep) < fareChange.value;
  bool get canRaiseFare => _changed(fareStep) > fareChange.value;

  /// Moves the fare to the next round amount: 308 becomes 310 or 300.
  void changeFare(int by) {
    if (!isActive) fareChange.value = _changed(by);
  }

  double _changed(int by) {
    final q = Catalog.quote(rideType.value, km);
    final steps = (q.usual + fareChange.value).round() / by.abs();
    final next = (by > 0 ? steps.floor() + 1 : steps.ceil() - 1) * by.abs();
    return _within(q, next - q.usual);
  }

  bool get isActive => stage.value != RideStage.planning;
  bool get canCancel => switch (stage.value) {
        RideStage.searching ||
        RideStage.captainFound ||
        RideStage.captainArrived =>
          true,
        _ => false,
      };

  void setRoute({Place? from, Place? to}) {
    if (isActive) return; // the route of a running ride is fixed
    if (from != null) {
      pickupIsLive.value = false;
      pickup.value = from;
    }
    if (to != null) dropoff.value = to;
  }

  void swapRoute() {
    final to = dropoff.value;
    if (to == null || isActive) return;
    pickupIsLive.value = false;
    dropoff.value = pickup.value;
    pickup.value = to;
  }

  /// Lets the pickup follow the rider again.
  void useLivePickup() {
    if (isActive) return;
    pickupIsLive.value = true;
    _pickupMovedAt = DateTime(2000);
    _followRider(_gps?.position.value);
  }

  Future<void> _followRider(LatLng? rider) async {
    if (rider == null || isActive || !pickupIsLive.value) return;
    final now = DateTime.now();
    final isSet = pickup.value.id == _liveId;
    if (isSet && metersBetween(pickup.value.point, rider) < 40) return;
    // On the move, look the address up at most every 15 seconds.
    final wait = const Duration(seconds: 15) - now.difference(_pickupMovedAt);
    if (wait > Duration.zero) {
      _pickupTimer?.cancel();
      _pickupTimer = Timer(wait, () => _followRider(_gps?.position.value));
      return;
    }
    _pickupMovedAt = now;
    pickup.value = _livePlace(rider, 'Current location');
    final name = await _maps.nameOf(rider);
    if (name != null &&
        !isActive &&
        pickup.value.id == _liveId &&
        pickup.value.point == rider) {
      pickup.value = _livePlace(rider, name);
    }
  }

  static const _liveId = 'live';
  static Place _livePlace(LatLng at, String name) =>
      Place(_liveId, name, 'Your live location', at, Icons.my_location_rounded);

  /// Loads the road route once per change, even when both ends changed.
  void _queueRoute() {
    if (_routeQueued) return;
    _routeQueued = true;
    scheduleMicrotask(() {
      _routeQueued = false;
      _loadRoute();
    });
  }

  Future<void> _loadRoute() async {
    final from = pickup.value.point, to = dropoff.value?.point;
    final ends = to == null ? null : (from, to);
    if (ends != null && ends == _routeEnds) return; // only a name changed
    _routeEnds = ends;
    route.value = null;
    if (to == null) return;
    final found = await _maps.route(from, to);
    if (_routeEnds != ends || isClosed) return; // changed while loading
    if (found == null) _routeEnds = null; // try again next time
    route.value = found;
  }

  // ----------------------------------------------------------------- request

  /// Sends the request to every matching captain nearby.
  Future<bool> requestRide() async {
    final to = dropoff.value, uid = Backend.uid;
    if (busy.value || isActive || to == null || uid == null) return false;
    busy.value = true;
    final offer = (fare, km, minutes);
    try {
      final ref = _bookings.doc();
      final data = {
        'userId': uid,
        'riderName': Get.find<ProfileController>().firstName,
        'pickup': pickup.value.name,
        'pickupPoint': toGeo(pickup.value.point),
        'dropoff': to.name,
        'dropoffPoint': toGeo(to.point),
        'rideType': rideType.value.name,
        'distanceKm': (offer.$2 * 10).round() / 10,
        'minutes': offer.$3,
        'fare': offer.$1.total.round(),
        'currency': 'PKR',
        'paymentMethod': payment.value.id,
        if (preferredDriverId != null) 'preferredDriverId': preferredDriverId,
        'status': BookingStatus.searching.wire,
        'createdAt': FieldValue.serverTimestamp(),
      };
      // A transaction fails right away without internet. A plain write would
      // wait on the phone and call a captain much later.
      await Backend.db
          .runTransaction((t) async => t.set(ref, data))
          .timeout(const Duration(seconds: 12));
      _agreed.value = offer;
      stage.value = RideStage.searching;
      _watch(ref.id);
      return true;
    } catch (e) {
      debugPrint('Ride request failed: $e');
      toast('Request not sent', whyItFailed(e), error: true);
      return false;
    } finally {
      busy.value = false;
    }
  }

  void _watch(String id) {
    _bookingId = id;
    _bookingSub?.cancel();
    _bookingSub = _bookings.doc(id).snapshots().listen((doc) {
      final b = Booking.fromFirestore(doc);
      if (b != null && b.id == _bookingId) _onBooking(b);
    }, onError: (Object e) => debugPrint('Booking stream: $e'));
  }

  /// Offers more while captains are still looking at the request.
  Future<void> raiseFare(int by) async {
    final id = _bookingId;
    if (id == null || by <= 0 || busy.value) return;
    busy.value = true;
    try {
      final raised = await Backend.db.runTransaction((t) async {
        final ref = _bookings.doc(id);
        final now = Booking.fromFirestore(await t.get(ref));
        if (now?.status != BookingStatus.searching) return false;
        t.update(ref, {'fare': now!.fare.round() + by});
        return true;
      }).timeout(const Duration(seconds: 12));
      if (raised) toast('Fare raised', 'Captains see your new fare now.');
    } catch (e) {
      debugPrint('Fare was not raised: $e');
      toast('Fare not changed', whyItFailed(e), error: true);
    } finally {
      busy.value = false;
    }
  }

  /// The payment method can change until the ride is paid.
  void choosePayment(PaymentOption option) {
    if (paidByHand.value || payment.value.id == option.id) return;
    payment.value = option;
    if (isActive) _patch({'paymentMethod': option.id});
  }

  PaymentOption _methodOf(Booking b) => Catalog.payments
      .firstWhere((p) => p.id == b.paymentMethod, orElse: () => payment.value);

  void _agreeOn(Booking b) {
    if (_agreed.value?.$1.total.round() == b.fare.round()) return;
    _agreed.value =
        (Catalog.quote(rideType.value, b.km).offering(b.fare), b.km, b.minutes);
  }

  void _onBooking(Booking b) {
    _agreeOn(b);
    paidByHand.value = b.paidByHand;
    if (b.paidByHand) payment.value = _methodOf(b); // settled this way
    switch (b.status) {
      case BookingStatus.searching:
        _startSearch(b);
      case BookingStatus.captainAssigned:
        _setCaptain(b);
        stage.value = RideStage.captainFound;
      case BookingStatus.captainArrived:
        _setCaptain(b);
        approachProgress.value = 1;
        stage.value = RideStage.captainArrived;
      case BookingStatus.onTrip:
        _setCaptain(b);
        stage.value = RideStage.onTrip;
      case BookingStatus.arrived:
        _setCaptain(b);
        progress.value = 1;
        stage.value = RideStage.arrived;
      case BookingStatus.noCaptain:
        reset(keepRoute: true);
        toast('No captain available',
            'Nobody nearby could take this ride. Please try again.',
            error: true);
      case BookingStatus.cancelled:
        reset(keepRoute: true);
      case BookingStatus.completed:
        break; // settle() finishes on this side
    }
  }

  void _startSearch(Booking b) {
    if (stage.value != RideStage.searching) {
      if (driver.value != null) {
        toast('Your captain had to cancel', 'Looking for another one now.');
      }
      _forgetCaptain();
      stage.value = RideStage.searching;
    }
    _searchTimer ??= Timer(
        searchTimeout, () => _endIfAllowed(BookingStatus.noCaptain, const {}));
    if (b.preferredDriverId != null) {
      _preferredTimer ??= Timer(preferredFor, () {
        if (stage.value == RideStage.searching) {
          _patch({'preferredDriverId': null}); // now everybody may accept
        }
      });
    }
  }

  /// Ends the request, unless a captain moved it on in the same moment.
  Future<bool> _endIfAllowed(
      BookingStatus to, Map<String, dynamic> extra) async {
    final id = _bookingId;
    if (id == null) return false;
    final allowed = to == BookingStatus.noCaptain
        ? const [BookingStatus.searching]
        : const [
            BookingStatus.searching,
            BookingStatus.captainAssigned,
            BookingStatus.captainArrived
          ];
    try {
      return await Backend.db.runTransaction((t) async {
        final ref = _bookings.doc(id);
        final now = Booking.fromFirestore(await t.get(ref));
        if (now == null || !allowed.contains(now.status)) return false;
        t.update(ref, {'status': to.wire, ...extra});
        return true;
      }).timeout(const Duration(seconds: 12));
    } catch (e) {
      debugPrint('Could not end the request: $e');
      return false;
    }
  }

  Future<void> cancelRide() async {
    if (!canCancel || busy.value) return;
    busy.value = true;
    final done = await _endIfAllowed(
        BookingStatus.cancelled, {'cancelledAt': FieldValue.serverTimestamp()});
    busy.value = false;
    if (done) {
      reset(keepRoute: true);
    } else {
      toast('Not cancelled', 'The trip has just started, or you are offline.',
          error: true);
    }
  }

  // ----------------------------------------------------------------- captain

  void _setCaptain(Booking b) {
    _searchTimer?.cancel();
    _preferredTimer?.cancel();
    _searchTimer = _preferredTimer = null;
    final id = b.driverId;
    if (id == null || driver.value?.id == id) return;
    final at = b.driverPoint ?? b.pickupPoint;
    driver.value = DriverModel(
        id: id,
        name: b.driverName,
        rating: 0,
        vehicleName: b.vehicle,
        plate: b.plate,
        color: b.color,
        phone: b.driverPhone,
        latitude: at.latitude,
        longitude: at.longitude,
        vehicleType: b.rideType);

    // Only the captain who took the ride gets the rider's number.
    final phone = Get.find<ProfileController>().phone.value;
    if (phone.isNotEmpty && b.riderPhone.isEmpty) _patch({'riderPhone': phone});

    if (b.status == BookingStatus.captainAssigned) {
      _maps.route(at, b.pickupPoint).then((way) {
        if (driver.value?.id != id) return;
        approach.value = way ?? RoadRoute.straight(at, b.pickupPoint);
        _measure();
      });
    }
    _driverSub?.cancel();
    _driverSub =
        Backend.db.collection('drivers').doc(id).snapshots().listen((doc) {
      final now = DriverModel.fromFirestore(doc), current = driver.value;
      if (now == null || current?.id != id) return;
      driver.value = current!.movedTo(now.point, rating: now.rating);
      _measure();
    }, onError: (Object e) => debugPrint('Captain stream: $e'));
  }

  /// Works out how far the captain is from their live position.
  void _measure() {
    final at = driver.value?.point;
    if (at == null) return;
    if (stage.value == RideStage.captainFound) {
      approachProgress.value = approach.value?.progressAt(at) ?? 0;
    } else if (stage.value == RideStage.onTrip) {
      progress.value = _way.progressAt(at);
    }
  }

  /// Where the captain's car is right now.
  LatLng get carPosition => driver.value?.point ?? pickup.value.point;

  double get remainingKm => km * (1 - progress.value);
  int get remainingMinutes => (minutes * (1 - progress.value)).ceil();

  /// Minutes until the captain is at the pickup.
  int get captainEta {
    final way =
        approach.value ?? RoadRoute.straight(carPosition, pickup.value.point);
    return math.max(1, (way.minutes * (1 - approachProgress.value)).ceil());
  }

  /// Way out for the rider when the captain's phone is off or offline.
  Future<void> endTripMyself() async {
    if (stage.value != RideStage.onTrip) return;
    await _patch({
      'status': BookingStatus.arrived.wire,
      'arrivedAt': FieldValue.serverTimestamp()
    });
  }

  // ------------------------------------------------------------------ finish

  /// Settles the ride. Returns a receipt, or null if the wallet could not pay.
  Future<RideReceipt?> settle(
      {required int rating, required double tip}) async {
    final uid = Backend.uid, id = _bookingId, to = dropoff.value;
    if (busy.value || stage.value != RideStage.arrived) return null;
    if (uid == null || id == null || to == null) return null;
    busy.value = true;
    try {
      final byWallet = payment.value.isWallet;
      final total = fare.total.roundToDouble() + tip;
      final receipt = RideReceipt(
        id: id,
        total: total,
        tip: tip,
        rating: rating,
        paidFromWallet: byWallet,
        paidByHand: paidByHand.value,
        sendTo: payment.value.isTransfer ? driver.value?.phone ?? '' : '',
        method: payment.value.title,
        pickup: pickup.value.name,
        dropoff: to.name,
        captain: driver.value?.name ?? '',
        date: DateTime.now(),
      );
      // One history entry per booking, however often this is retried.
      final history = Backend.db.collection('rides').doc(id);
      final ride = {
        'userId': uid,
        'bookingId': id,
        'pickupLocation': receipt.pickup,
        'dropoffLocation': receipt.dropoff,
        'rideType': rideType.value.name,
        'distanceKm': (km * 10).round() / 10,
        'fare': total,
        'tip': tip,
        'currency': 'PKR',
        'rating': rating,
        'driverId': driver.value?.id,
        'driverName': receipt.captain,
        'paymentMethod': receipt.method,
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
      };
      final done = {
        'status': BookingStatus.completed.wire,
        'totalPaid': total,
        'rating': rating,
        'paymentStatus': byWallet ? 'paid' : 'pay_captain',
        'paymentMethod': payment.value.id,
        'completedAt': FieldValue.serverTimestamp(),
      };
      if (byWallet) {
        final paid = await Get.find<WalletController>()
            .payForRide(total, 'Ride to ${to.name}', id,
                also: (t) => t
                  ..set(history, ride)
                  ..update(_bookings.doc(id), done));
        if (!paid) return null;
      } else {
        await _finishByHand(Backend.db.batch()
          ..set(history, ride)
          ..update(_bookings.doc(id), done));
      }
      reset();
      return receipt;
    } finally {
      busy.value = false;
    }
  }

  /// No money moves in the app here, so this may wait on the phone until it is
  /// online again.
  Future<void> _finishByHand(WriteBatch batch) async {
    try {
      await batch.commit().timeout(const Duration(seconds: 8));
    } on TimeoutException {
      toast('Saved on this phone',
          'Your history updates as soon as you are online again.');
    } catch (e) {
      debugPrint('Ride was not saved: $e');
      toast('Ride not saved', whyItFailed(e), error: true);
    }
  }

  /// Continues a ride after the app was closed or the phone restarted.
  Future<void> _restore(String uid) async {
    try {
      final open = await _bookings
          .where('userId', isEqualTo: uid)
          .where('status', whereIn: [
        BookingStatus.searching.wire,
        BookingStatus.captainAssigned.wire,
        BookingStatus.captainArrived.wire,
        BookingStatus.onTrip.wire,
        BookingStatus.arrived.wire,
      ]).get();
      final rides = open.docs
          .map(Booking.fromFirestore)
          .whereType<Booking>()
          .toList()
        ..sort((a, b) => (b.createdAt ?? DateTime(2000))
            .compareTo(a.createdAt ?? DateTime(2000)));
      if (rides.isEmpty || isActive || Backend.uid != uid) return;
      final b = rides.first;
      final asked = b.createdAt;
      if (b.status == BookingStatus.searching &&
          asked != null &&
          DateTime.now().difference(asked) > searchTimeout) {
        // Nobody took it while the app was closed: do not call captains now.
        _bookingId = b.id;
        await _endIfAllowed(BookingStatus.noCaptain, const {});
        if (_bookingId == b.id && !isActive) _bookingId = null;
        return;
      }
      pickup.value = Place(
          'saved_from', b.pickup, '', b.pickupPoint, Icons.trip_origin_rounded);
      dropoff.value =
          Place('saved_to', b.dropoff, '', b.dropoffPoint, Icons.flag_rounded);
      rideType.value = Catalog.rideTypes.firstWhere((t) => t.name == b.rideType,
          orElse: () => rideType.value);
      payment.value = _methodOf(b);
      _watch(b.id);
      _onBooking(b);
    } catch (e) {
      debugPrint('Could not look for a running ride: $e');
    }
  }

  void _forgetCaptain() {
    _driverSub?.cancel();
    _driverSub = null;
    driver.value = null;
    approach.value = null;
    approachProgress.value = 0;
    progress.value = 0;
  }

  void reset({bool keepRoute = false}) {
    _bookingSub?.cancel();
    _searchTimer?.cancel();
    _preferredTimer?.cancel();
    _searchTimer = _preferredTimer = null;
    _bookingId = null;
    _agreed.value = null;
    paidByHand.value = false;
    preferredDriverId = null;
    _forgetCaptain();
    stage.value = RideStage.planning;
    if (!keepRoute) {
      fareChange.value = 0.0;
      dropoff.value = null;
      useLivePickup();
    }
  }

  Future<void> _patch(Map<String, dynamic> data) async {
    final id = _bookingId;
    if (id == null) return;
    try {
      await _bookings.doc(id).update(data);
    } catch (e) {
      debugPrint('Booking update failed: $e');
    }
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _bookingSub?.cancel();
    _driverSub?.cancel();
    _searchTimer?.cancel();
    _preferredTimer?.cancel();
    _pickupTimer?.cancel();
    super.onClose();
  }
}

class RideReceipt {
  final String id;
  final double total;
  final double tip;
  final int rating;
  final bool paidFromWallet;

  /// The captain already confirmed the fare; only a new tip is still open.
  final bool paidByHand;

  /// The captain's number for a transfer, empty for cash and wallet.
  final String sendTo;
  final String method;
  final String pickup;
  final String dropoff;
  final String captain;
  final DateTime date;

  const RideReceipt({
    required this.id,
    required this.total,
    required this.tip,
    required this.rating,
    required this.paidFromWallet,
    required this.paidByHand,
    required this.sendTo,
    required this.method,
    required this.pickup,
    required this.dropoff,
    required this.captain,
    required this.date,
  });

  /// What the rider still has to give the captain.
  double get due => paidFromWallet ? 0 : (paidByHand ? tip : total);
}
