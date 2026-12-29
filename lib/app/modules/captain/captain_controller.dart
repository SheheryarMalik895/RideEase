import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/data/booking.dart';
import '../../../core/data/catalog.dart';
import '../../../core/services/backend.dart';
import '../../../core/services/maps_api.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../presentation/wallet/controllers/wallet_controller.dart';
import '../../location_controller.dart';
import '../../routes/app_routes.dart';
import '../profile/profile_controller.dart';

/// The vehicle a captain drives with, stored in `drivers/{uid}`.
class CaptainVehicle {
  final String type;
  final String name;
  final String plate;
  final String color;

  const CaptainVehicle(
      {required this.type,
      required this.name,
      required this.plate,
      required this.color});
}

/// The captain's side of a ride: going online, sharing the live position,
/// taking requests and moving a ride through its steps.
class CaptainController extends GetxController {
  CaptainController({
    this.reportEvery = const Duration(seconds: 5),
    this.heartbeat = const Duration(seconds: 30),
    this.fixTimeout = const Duration(seconds: 20),
  });

  static const requestRadiusKm = 10.0;
  static const _requestLife = Duration(minutes: 3);

  /// Position updates cost a database write, so they are not sent more often.
  final Duration reportEvery;
  final Duration heartbeat;
  final Duration fixTimeout;

  final vehicle = Rxn<CaptainVehicle>();
  final isLoaded = false.obs;
  final isOnline = false.obs;
  final busy = false.obs;

  /// Open requests this captain may take, closest first.
  final requests = <Booking>[].obs;

  /// The ride being driven, null when free.
  final ride = Rxn<Booking>();
  final way = Rxn<RoadRoute>();
  final finished = <Booking>[].obs;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _selfSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _requestSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _historySub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _rideSub;

  /// Kept from sign-in, so nothing is ever written for another account.
  String? _uid;
  String? _rideId;
  Worker? _moves;
  Timer? _beat;
  Timer? _late;
  DateTime _reportedAt = DateTime(2000);
  LatLng? _reported;
  List<Booking> _open = const [];
  final _hidden = <String>{};

  final _gps = Get.find<LocationController>();
  final _maps = Get.find<MapsApi>();

  CollectionReference<Map<String, dynamic>> get _bookings =>
      Backend.db.collection('bookings');
  DocumentReference<Map<String, dynamic>>? get _self {
    final uid = _uid;
    return uid == null ? null : Backend.db.collection('drivers').doc(uid);
  }

  @override
  void onInit() {
    super.onInit();
    _authSub = Backend.auth.authStateChanges().listen((user) {
      _stopListening();
      if (user != null) _listen(user.uid);
    });
  }

  void _listen(String uid) {
    _uid = uid;
    var first = true;
    _selfSub = _self!.snapshots().listen((doc) {
      final d = doc.data();
      String text(String key) => (d?[key] ?? '').toString();
      vehicle.value = d == null
          ? null
          : CaptainVehicle(
              type: text('vehicleType'),
              name: text('vehicleName'),
              plate: text('plate'),
              color: text('color'));
      isLoaded.value = true;
      if (first) {
        first = false;
        // The app was closed while online: carry on, or tell riders.
        if (d?['isOnline'] == true) _resume();
      }
    }, onError: (Object e) {
      debugPrint('Captain profile stream: $e');
      isLoaded.value = true;
    });

    _historySub = _bookings
        .where('driverId', isEqualTo: uid)
        .snapshots()
        .listen((snapshot) {
      final mine =
          snapshot.docs.map(Booking.fromFirestore).whereType<Booking>();
      finished.assignAll(mine.where((b) =>
          b.status == BookingStatus.completed ||
          b.status == BookingStatus.arrived));
      final running = mine.where(_isRunning).firstOrNull;
      if (running != null) _follow(running.id);
      for (final b in mine.where((b) => b.owedToCaptain)) {
        _receive(b.id);
      }
    }, onError: (Object e) => debugPrint('Captain history stream: $e'));
  }

  final _receiving = <String>{};

  Future<void> _receive(String bookingId) async {
    final uid = _uid;
    if (uid == null || !_receiving.add(bookingId)) return;
    await Get.find<WalletController>().receiveRide(uid, bookingId);
    _receiving.remove(bookingId);
  }

  static bool _isRunning(Booking b) => switch (b.status) {
        BookingStatus.captainAssigned ||
        BookingStatus.captainArrived ||
        BookingStatus.onTrip =>
          true,
        _ => false,
      };

  void _stopListening() {
    for (final sub in [_selfSub, _requestSub, _historySub, _rideSub]) {
      sub?.cancel();
    }
    _moves?.dispose();
    _beat?.cancel();
    _late?.cancel();
    _moves = null;
    _uid = null;
    vehicle.value = null;
    isLoaded.value = false;
    if (isOnline.value) _gps.keepInBackground(false);
    isOnline.value = false;
    _rideId = null;
    ride.value = null;
    way.value = null;
    _open = const [];
    requests.clear();
    finished.clear();
  }

  /// What this captain earned today, tips included.
  double get earnedToday {
    final now = DateTime.now();
    return finished.where((b) {
      final at = b.createdAt;
      return at != null &&
          at.year == now.year &&
          at.month == now.month &&
          at.day == now.day;
    }).fold(0, (sum, b) => sum + (b.totalPaid ?? b.fare));
  }

  // ------------------------------------------------------------ registration

  Future<bool> saveVehicle(CaptainVehicle v) async {
    final self = _self;
    if (self == null || busy.value) return false;
    busy.value = true;
    try {
      await self.set({
        'name': Get.find<ProfileController>().displayName,
        'vehicleType': v.type,
        'vehicleName': v.name.trim(),
        'plate': v.plate.trim().toUpperCase(),
        'color': v.color.trim(),
        if (vehicle.value == null) 'isOnline': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 12));
      return true;
    } catch (e) {
      debugPrint('Vehicle was not saved: $e');
      toast('Not saved', whyItFailed(e), error: true);
      return false;
    } finally {
      busy.value = false;
    }
  }

  // ----------------------------------------------------------------- online

  Future<void> goOnline() async {
    if (isOnline.value || busy.value || vehicle.value == null) return;
    busy.value = true;
    try {
      await _gps.keepInBackground(true);
      await _gps.start();
      if (!await _hasFix()) {
        await _gps.keepInBackground(false);
        toast('Location needed',
            'Riders can only find you while your location is on.',
            error: true);
        return;
      }
      await _report(force: true);
      _startWork();
    } catch (e) {
      debugPrint('Could not go online: $e');
      await _gps.keepInBackground(false);
      toast('Still offline', whyItFailed(e), error: true);
    } finally {
      busy.value = false;
    }
  }

  Future<bool> _hasFix() async {
    if (_gps.position.value != null) return true;
    if (_gps.state.value != GpsState.live &&
        _gps.state.value != GpsState.starting) {
      return false;
    }
    try {
      await _gps.position.stream
          .firstWhere((p) => p != null)
          .timeout(fixTimeout);
      return true;
    } on TimeoutException {
      return false;
    }
  }

  Future<void> _resume() async {
    await _gps.keepInBackground(true);
    await _gps.start(ask: false);
    if (await _hasFix() && vehicle.value != null) {
      try {
        await _report(force: true);
        _startWork();
        return;
      } catch (e) {
        debugPrint('Could not resume: $e');
      }
    }
    await goOffline();
  }

  void _startWork() {
    isOnline.value = true;
    _moves?.dispose();
    _moves = ever(_gps.position, (_) {
      _refreshRequests();
      _report().catchError((Object e) => debugPrint('Position not sent: $e'));
    });
    _beat?.cancel();
    _beat = Timer.periodic(heartbeat, (_) {
      // Location was switched off and may be on again by now.
      if (_gps.position.value == null) _gps.start(ask: false);
      _refreshRequests();
      _report(force: true)
          .catchError((Object e) => debugPrint('Position not sent: $e'));
    });
    _requestSub?.cancel();
    _requestSub = _bookings
        .where('status', isEqualTo: BookingStatus.searching.wire)
        .snapshots()
        .listen((snapshot) {
      _open = snapshot.docs
          .map(Booking.fromFirestore)
          .whereType<Booking>()
          .toList();
      _refreshRequests();
    }, onError: (Object e) => debugPrint('Requests stream: $e'));
  }

  Future<void> goOffline() async {
    if (ride.value != null) return; // finish the ride first
    _requestSub?.cancel();
    _beat?.cancel();
    _late?.cancel();
    _moves?.dispose();
    _moves = null;
    isOnline.value = false;
    _open = const [];
    requests.clear();
    await _gps.keepInBackground(false);
    try {
      // The last position is removed too: offline means nobody can see you.
      await _self?.update({
        'isOnline': false,
        'latitude': FieldValue.delete(),
        'longitude': FieldValue.delete(),
        'updatedAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 6));
    } catch (e) {
      debugPrint('Could not go offline: $e');
    }
  }

  /// Sends the position when it is due. The last move is never lost: it is
  /// sent as soon as the pause is over.
  Future<void> _report({bool force = false}) async {
    final at = _gps.position.value, self = _self;
    if (at == null || self == null) return;
    if (!force) {
      if (_reported == at) return;
      final wait = reportEvery - DateTime.now().difference(_reportedAt);
      if (wait > Duration.zero) {
        _late?.cancel();
        _late = Timer(
            wait,
            () => _report()
                .catchError((Object e) => debugPrint('Position not sent: $e')));
        return;
      }
    }
    _reportedAt = DateTime.now();
    _reported = at;
    await self.update({
      'isOnline': true,
      'isBusy': ride.value != null,
      'latitude': at.latitude,
      'longitude': at.longitude,
      'updatedAt': FieldValue.serverTimestamp(),
    }).timeout(const Duration(seconds: 12));
  }

  // --------------------------------------------------------------- requests

  void _refreshRequests() {
    final here = _gps.position.value, uid = _uid;
    final before = requests.map((b) => b.id).toSet();
    final now = DateTime.now();
    final mine = here == null || ride.value != null || !isOnline.value
        ? <Booking>[]
        : _open
            .where((b) =>
                b.riderId != uid &&
                !_hidden.contains(b.id) &&
                b.rideType == vehicle.value?.type &&
                (b.preferredDriverId == null || b.preferredDriverId == uid) &&
                now.difference(b.createdAt ?? now) < _requestLife &&
                Catalog.roadKm(here, b.pickupPoint) <= requestRadiusKm)
            .toList();
    if (here != null) {
      mine.sort((a, b) => Catalog.roadKm(here, a.pickupPoint)
          .compareTo(Catalog.roadKm(here, b.pickupPoint)));
    }
    requests.assignAll(mine);
    if (mine.any((b) => !before.contains(b.id))) {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
      if (Get.currentRoute != AppRoutes.captain) {
        toast('New ride request',
            '${Money.pkr(mine.first.fare)}, open Drive with RideEase to accept.');
      }
    }
  }

  void skip(Booking b) {
    _hidden.add(b.id);
    _refreshRequests();
  }

  void _tooLate(Booking b) {
    toast('Already gone', 'Another captain took it, or it was cancelled.');
    skip(b);
  }

  /// Takes a request. Only the first captain gets it.
  Future<bool> accept(Booking b) async {
    final v = vehicle.value, uid = _uid, at = _gps.position.value;
    if (busy.value || v == null || uid == null || at == null) return false;
    busy.value = true;
    final me = Get.find<ProfileController>();
    try {
      final mine = await Backend.db.runTransaction((t) async {
        final ref = _bookings.doc(b.id);
        final now = Booking.fromFirestore(await t.get(ref));
        if (now?.status != BookingStatus.searching) return false;
        t.update(ref, {
          'status': BookingStatus.captainAssigned.wire,
          'driverId': uid,
          'driverName': me.displayName,
          'driverPhone': me.phone.value,
          'vehicle': v.name,
          'plate': v.plate,
          'color': v.color,
          'driverPoint': toGeo(at),
          'acceptedAt': FieldValue.serverTimestamp(),
        });
        return true;
      }).timeout(const Duration(seconds: 12));
      if (!mine) {
        _tooLate(b);
        return false;
      }
      _follow(b.id);
      return true;
    } catch (e) {
      debugPrint('Accept failed: $e');
      if (e is FirebaseException && e.code == 'permission-denied') {
        // Once another captain has a ride, nobody else may even read it.
        _tooLate(b);
      } else {
        toast('Not accepted', whyItFailed(e), error: true);
      }
      return false;
    } finally {
      busy.value = false;
    }
  }

  // ------------------------------------------------------------------- ride

  void _follow(String id) {
    if (_rideId == id) return;
    _rideId = id;
    _rideSub?.cancel();
    _rideSub = _bookings.doc(id).snapshots().listen((doc) {
      final now = Booking.fromFirestore(doc);
      if (now == null || _rideId != id) return;
      switch (now.status) {
        case BookingStatus.searching:
          return; // still being taken, or already given back
        case BookingStatus.cancelled:
          _free();
          toast('Ride cancelled', 'The rider cancelled. You are free again.');
          return;
        default:
          final before = ride.value;
          ride.value = now;
          if (before?.status != now.status) _loadWay(now);
          if (before == null) {
            _refreshRequests();
            _report(force: true)
                .catchError((Object e) => debugPrint('Position not sent: $e'));
          }
      }
    }, onError: (Object e) => debugPrint('Ride stream: $e'));
  }

  /// The road to the next stop: the pickup first, then the drop-off.
  Future<void> _loadWay(Booking b) async {
    final toPickup = b.status == BookingStatus.captainAssigned;
    final from = toPickup
        ? _gps.position.value ?? b.driverPoint ?? b.pickupPoint
        : b.pickupPoint;
    final to = toPickup ? b.pickupPoint : b.dropoffPoint;
    final found = await _maps.route(from, to);
    if (ride.value?.id == b.id && ride.value?.status == b.status) {
      way.value = found ?? RoadRoute.straight(from, to);
    }
  }

  Future<void> atPickup() =>
      _advance(BookingStatus.captainArrived, 'arrivedAtPickupAt');
  Future<void> startTrip() => _advance(BookingStatus.onTrip, 'startedAt');
  Future<void> endTrip() => _advance(BookingStatus.arrived, 'arrivedAt');

  /// The rider handed over cash or sent a transfer. Possible from the pickup on.
  Future<void> confirmPayment() async {
    if (ride.value?.paidByHand == true) return;
    await _change({'paidToCaptainAt': FieldValue.serverTimestamp()});
  }

  Future<void> _advance(BookingStatus to, String timeField) =>
      _change({'status': to.wire, timeField: FieldValue.serverTimestamp()});

  Future<bool> _change(Map<String, dynamic> data) async {
    final b = ride.value;
    if (b == null || busy.value) return false;
    busy.value = true;
    try {
      await _bookings
          .doc(b.id)
          .update(data)
          .timeout(const Duration(seconds: 12));
      return true;
    } catch (e) {
      debugPrint('Ride update failed: $e');
      toast('Not updated', whyItFailed(e), error: true);
      return false;
    } finally {
      busy.value = false;
    }
  }

  /// Gives the ride back, so the rider's search continues.
  Future<void> release() async {
    final b = ride.value;
    if (b == null || b.status != BookingStatus.captainAssigned) return;
    _hidden.add(b.id);
    final gone = FieldValue.delete();
    if (await _change({
      'status': BookingStatus.searching.wire,
      for (final field in const [
        'driverId',
        'driverName',
        'driverPhone',
        'vehicle',
        'plate',
        'color',
        'driverPoint',
        'acceptedAt'
      ])
        field: gone,
    })) {
      _free();
    }
  }

  /// The money is settled: ready for the next request.
  void closeRide() {
    if (ride.value?.status == BookingStatus.arrived ||
        ride.value?.status == BookingStatus.completed) {
      _free();
    }
  }

  void _free() {
    _rideSub?.cancel();
    _rideId = null;
    ride.value = null;
    way.value = null;
    _refreshRequests();
    if (isOnline.value) {
      _report(force: true)
          .catchError((Object e) => debugPrint('Position not sent: $e'));
    }
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _stopListening();
    super.onClose();
  }
}
