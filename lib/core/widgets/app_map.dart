import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';

import '../../app/app_theme.dart';
import '../../app/location_controller.dart';
import '../../presentation/home/controllers/home_controller.dart';
import '../data/catalog.dart';
import '../services/maps_api.dart';
import 'app_widgets.dart';

// OpenStreetMap needs no key, but its servers refuse apps that do not send a
// real name (com.example.* is blocked) and are not meant for heavy traffic.
// Move to a paid tile provider before a public launch.

/// Grey version of the coloured tiles.
const _lightTiles = <double>[
  0.21, 0.71, 0.07, 0, 4, //
  0.21, 0.71, 0.07, 0, 4,
  0.21, 0.71, 0.07, 0, 4,
  0, 0, 0, 1, 0,
];

/// Grey and inverted: near-black land with light labels.
const _darkTiles = <double>[
  -0.18, -0.60, -0.06, 0, 226, //
  -0.18, -0.60, -0.06, 0, 226,
  -0.18, -0.60, -0.06, 0, 226,
  0, 0, 0, 1, 0,
];

/// Street map in the app's grey / black style, with the rider's live position.
class AppMap extends StatefulWidget {
  final LatLng? pickup;
  final LatLng? dropoff;
  final LatLng? car;

  /// Points along real streets. Empty while the route is still loading.
  final List<LatLng> route;
  final List<DriverModel> drivers;
  final ValueChanged<DriverModel>? onDriverTap;
  final bool interactive;

  /// Keeps the car in the middle until the rider moves the map.
  final bool followCar;
  final EdgeInsets fitPadding;

  const AppMap({
    super.key,
    this.pickup,
    this.dropoff,
    this.car,
    this.route = const [],
    this.drivers = const [],
    this.onDriverTap,
    this.interactive = true,
    this.followCar = false,
    this.fitPadding = const EdgeInsets.all(48),
  });

  /// Tests switch tiles off because they have no network.
  static bool showTiles = true;

  @override
  State<AppMap> createState() => _AppMapState();
}

class _AppMapState extends State<AppMap> with SingleTickerProviderStateMixin {
  final _map = MapController();
  final _gps = Get.find<LocationController>();
  late final AnimationController _drive;
  late final Worker _firstFix;
  LatLng? _carFrom;
  bool _ready = false;
  bool _movedByHand = false;

  @override
  void initState() {
    super.initState();
    _carFrom = widget.car;
    _drive = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 950), value: 1)
      ..addListener(_follow);
    // Without a route the map is about the rider: show them once GPS is ready.
    _firstFix = once(_gps.position, (_) {
      if (widget.pickup == null) _fit();
    });
  }

  @override
  void didUpdateWidget(AppMap old) {
    super.didUpdateWidget(old);
    if (widget.car != old.car) {
      _carFrom = old.car == null ? widget.car : _carAt(old.car);
      _drive.forward(from: 0);
    }
    if (widget.pickup != old.pickup ||
        widget.dropoff != old.dropoff ||
        widget.route.length != old.route.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fit());
    }
  }

  @override
  void dispose() {
    _firstFix.dispose();
    _drive.dispose();
    _map.dispose();
    super.dispose();
  }

  LatLng? _carAt(LatLng? to) {
    final from = _carFrom;
    if (to == null || from == null) return to;
    final t = _drive.value;
    return LatLng(from.latitude + (to.latitude - from.latitude) * t,
        from.longitude + (to.longitude - from.longitude) * t);
  }

  void _follow() {
    final car = _carAt(widget.car);
    if (widget.followCar && _ready && !_movedByHand && car != null) {
      _map.move(car, _map.camera.zoom);
    }
  }

  List<LatLng> get _focus {
    final w = widget, me = _gps.position.value;
    if (w.followCar && w.car != null) return [w.car!];
    return [
      if (w.pickup != null) w.pickup!,
      if (w.dropoff != null) w.dropoff!,
      if (w.car != null && w.dropoff == null) w.car!,
      ...w.route,
      if (w.pickup == null && me != null) me,
      if (w.pickup == null) ...w.drivers.map((d) => d.point),
    ];
  }

  CameraFit? get _cameraFit {
    final points = _focus;
    return points.toSet().length < 2
        ? null
        : CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(points),
            padding: widget.fitPadding,
            maxZoom: 15.5);
  }

  void _fit() {
    if (!mounted || !_ready || _movedByHand) return;
    final fit = _cameraFit;
    if (fit != null) _map.fitCamera(fit);
  }

  Future<void> _locate() async {
    if (widget.followCar) {
      _movedByHand = false;
      _follow();
      return;
    }
    if (_gps.position.value == null) await _gps.fix();
    final me = _gps.position.value;
    if (me != null && _ready) {
      _movedByHand = true;
      _map.move(me, 16);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final w = widget;
    final focus = _focus;

    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: focus.isEmpty ? Catalog.cityCenter : focus.first,
        initialZoom: w.followCar ? 15.5 : 14,
        initialCameraFit: _cameraFit,
        backgroundColor:
            dark ? const Color(0xFF0E0E0E) : const Color(0xFFE4E4E4),
        onMapReady: () => _ready = true,
        onPositionChanged: (_, byHand) {
          if (byHand) _movedByHand = true;
        },
        interactionOptions: InteractionOptions(
          flags: w.interactive
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
      ),
      children: [
        if (AppMap.showTiles)
          ColorFiltered(
            colorFilter: ColorFilter.matrix(dark ? _darkTiles : _lightTiles),
            child: TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              maxNativeZoom: 19,
              retinaMode: RetinaMode.isHighDensity(context),
              tileProvider: NetworkTileProvider(
                  headers: {'User-Agent': MapsApi.userAgent}),
            ),
          ),
        if (w.route.length > 1)
          PolylineLayer(polylines: [
            Polyline(points: w.route, strokeWidth: 5, color: AppTheme.purple),
          ])
        else if (w.pickup != null && w.dropoff != null)
          PolylineLayer(polylines: [
            Polyline(
                points: [w.pickup!, w.dropoff!],
                strokeWidth: 4,
                color: AppTheme.purple.withValues(alpha: 0.35)),
          ]),
        Obx(() {
          final me = _gps.position.value;
          return MarkerLayer(markers: [
            for (final d in w.drivers)
              Marker(
                point: d.point,
                width: 46,
                height: 46,
                child: GestureDetector(
                  onTap: w.onDriverTap == null ? null : () => w.onDriverTap!(d),
                  child: const _MapDot(Icons.directions_car_filled_rounded,
                      bg: Colors.black, fg: AppTheme.yellow),
                ),
              ),
            if (w.pickup != null)
              Marker(
                  point: w.pickup!,
                  width: 34,
                  height: 34,
                  child: const _MapDot(Icons.trip_origin_rounded,
                      bg: Colors.black, fg: Colors.white)),
            if (w.dropoff != null)
              Marker(
                  point: w.dropoff!,
                  width: 40,
                  height: 40,
                  child: const _MapDot(Icons.flag_rounded,
                      bg: AppTheme.purple, fg: Colors.white)),
            if (me != null)
              Marker(point: me, width: 44, height: 44, child: const _MeDot()),
          ]);
        }),
        if (w.car != null)
          AnimatedBuilder(
            animation: _drive,
            builder: (_, __) => MarkerLayer(markers: [
              Marker(
                  point: _carAt(w.car)!,
                  width: 50,
                  height: 50,
                  child: const _MapDot(Icons.directions_car_filled_rounded,
                      bg: AppTheme.yellow, fg: Colors.black)),
            ]),
          ),
        if (AppMap.showTiles)
          Align(
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
              child: Text('© OpenStreetMap contributors',
                  style: TextStyle(
                      fontSize: 10, color: dark ? Colors.white : Colors.black)),
            ),
          ),
        if (w.interactive)
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 20),
              child: RoundButton(
                  icon: Icons.my_location_rounded,
                  tooltip: w.followCar ? 'Follow the car' : 'My location',
                  onTap: _locate),
            ),
          ),
      ],
    );
  }
}

/// The rider's own live position.
class _MeDot extends StatelessWidget {
  const _MeDot();

  static const _blue = Color(0xFF2F80ED);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
          color: _blue.withValues(alpha: 0.22), shape: BoxShape.circle),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _blue,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
        ),
      ),
    );
  }
}

class _MapDot extends StatelessWidget {
  final IconData icon;
  final Color bg;
  final Color fg;

  const _MapDot(this.icon, {required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2.5),
        boxShadow: const [
          BoxShadow(
              color: Color(0x40000000), blurRadius: 8, offset: Offset(0, 3))
        ],
      ),
      child: FittedBox(
          child: Padding(
              padding: const EdgeInsets.all(8), child: Icon(icon, color: fg))),
    );
  }
}
