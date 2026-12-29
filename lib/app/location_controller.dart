import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

enum GpsState { idle, starting, live, off, denied, blocked, unavailable }

class GpsProblem implements Exception {
  final GpsState state;
  const GpsProblem(this.state);
}

/// Opens the GPS stream. [ask] is false when no permission dialog may appear,
/// [background] keeps it running while the app is not on screen.
typedef GpsSource = Future<Stream<LatLng>> Function(
    {required bool ask, required bool background});

/// The phone's live position. It stops when the app leaves the screen, except
/// while a captain is online.
class LocationController extends GetxController {
  LocationController({GpsSource? source}) : _source = source ?? _gps;

  final GpsSource _source;
  final position = Rxn<LatLng>();
  final state = GpsState.idle.obs;

  StreamSubscription<LatLng>? _sub;
  AppLifecycleListener? _lifecycle;
  bool _background = false;

  bool get isLive => state.value == GpsState.live;

  Future<void> start({bool ask = true}) async {
    _lifecycle ??= AppLifecycleListener(
        onPause: _pause, onResume: () => start(ask: false));
    if (_sub != null || state.value == GpsState.starting) return;
    state.value = GpsState.starting;
    try {
      final fixes = await _source(ask: ask, background: _background);
      _sub = fixes.listen((p) {
        position.value = p;
        state.value = GpsState.live;
      }, onError: (_) => _fail(GpsState.off));
    } on GpsProblem catch (e) {
      _fail(e.state);
    } catch (e) {
      debugPrint('GPS is not available: $e');
      _fail(GpsState.unavailable);
    }
  }

  /// Starts GPS, or opens the settings page that keeps it from starting.
  Future<void> fix() async {
    switch (state.value) {
      case GpsState.off:
        await Geolocator.openLocationSettings();
      case GpsState.blocked:
        await Geolocator.openAppSettings();
      default:
        await start();
    }
  }

  /// Used by captains: riders must see them move while they use another app.
  Future<void> keepInBackground(bool on) async {
    if (_background == on) return;
    _background = on;
    if (_sub == null) return;
    _stop();
    await start(ask: false);
  }

  void _pause() {
    if (_sub != null && !_background) _stop();
  }

  void _stop() {
    _sub?.cancel();
    _sub = null;
    state.value = GpsState.idle;
  }

  void _fail(GpsState reason) {
    _sub?.cancel();
    _sub = null;
    position.value = null;
    state.value = reason;
  }

  @override
  void onClose() {
    _sub?.cancel();
    _lifecycle?.dispose();
    super.onClose();
  }

  static Future<Stream<LatLng>> _gps(
      {required bool ask, required bool background}) async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const GpsProblem(GpsState.off);
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && ask) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw const GpsProblem(GpsState.denied);
    }
    if (permission == LocationPermission.deniedForever) {
      throw const GpsProblem(GpsState.blocked);
    }
    const accuracy = LocationAccuracy.high;
    final settings = background &&
            !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: accuracy,
            distanceFilter: 5,
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationTitle: 'You are online',
              notificationText: 'Riders can see where you are.',
              setOngoing: true,
            ),
          )
        : const LocationSettings(accuracy: accuracy, distanceFilter: 5);
    return Geolocator.getPositionStream(locationSettings: settings)
        .map((p) => LatLng(p.latitude, p.longitude));
  }
}
