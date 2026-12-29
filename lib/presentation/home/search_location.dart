import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/location_controller.dart';
import '../../app/modules/booking/booking_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../core/data/catalog.dart';
import '../../core/services/maps_api.dart';
import '../../core/widgets/app_widgets.dart';

class SearchLocationScreen extends StatefulWidget {
  const SearchLocationScreen({super.key});

  @override
  State<SearchLocationScreen> createState() => _SearchLocationScreenState();
}

class _SearchLocationScreenState extends State<SearchLocationScreen> {
  final _booking = Get.find<BookingController>();
  final _gps = Get.find<LocationController>();
  final _maps = Get.find<MapsApi>();
  final _search = TextEditingController();
  bool _editingPickup = false;

  Timer? _typing;
  List<Place> _found = const [];
  bool _loading = false;
  bool _offline = false;

  /// Known places around the pickup, looked up when it is in another city.
  List<Place> _around = const [];
  late final Worker _moved;

  @override
  void initState() {
    super.initState();
    _moved = ever(_booking.pickup, (_) => _lookAround());
    _lookAround();
  }

  Future<void> _lookAround() async {
    final at = _booking.pickup.value.point;
    var places = Catalog.placesNear(at);
    if (places.isEmpty) places = await _maps.popularNear(at);
    if (!mounted || at != _booking.pickup.value.point) return;
    setState(() => _around = places);
  }

  @override
  void dispose() {
    _moved.dispose();
    _typing?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// Searches the live map shortly after the rider stops typing.
  void _onTyped(String text) {
    _typing?.cancel();
    final query = text.trim();
    setState(() {
      _offline = false;
      _loading = query.length >= 3;
      if (!_loading) _found = const [];
    });
    if (!_loading) return;
    _typing = Timer(const Duration(milliseconds: 450), () async {
      List<Place>? places;
      try {
        places = await _maps.search(query, _booking.pickup.value.point);
      } catch (e) {
        debugPrint('Search failed: $e');
      }
      if (!mounted || _search.text.trim() != query) return;
      setState(() {
        _loading = false;
        _offline = places == null;
        _found = places ?? const [];
      });
    });
  }

  void _clearSearch() {
    _search.clear();
    _onTyped('');
  }

  void _select(Place place) {
    if (_editingPickup) {
      _booking.setRoute(from: place);
      if (_booking.dropoff.value?.id == place.id) {
        _booking.dropoff.value = null;
      }
      _clearSearch();
      setState(() => _editingPickup = false);
    } else {
      _booking.setRoute(to: place);
      FocusScope.of(context).unfocus();
      Get.toNamed(AppRoutes.rideTypeSelection);
    }
  }

  Widget _liveLocationRow() {
    return ListRow(
      icon: Icons.my_location_rounded,
      title: 'Use my live location',
      subtitle: switch (_gps.state.value) {
        GpsState.live => 'Follows you while you plan',
        GpsState.starting => 'Finding you...',
        GpsState.off => 'Location is off. Tap to turn it on.',
        GpsState.blocked => 'Not allowed. Tap to open settings.',
        GpsState.unavailable => 'Not available on this device',
        GpsState.idle || GpsState.denied => 'Tap to allow location',
      },
      onTap: () async {
        if (!_gps.isLive) await _gps.fix();
        _booking.useLivePickup();
        if (!mounted || !_gps.isLive) return;
        _clearSearch();
        setState(() => _editingPickup = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final pickup = _booking.pickup.value;
      final dropoff = _booking.dropoff.value;
      final typed = _search.text.trim().isNotEmpty;
      final shortcuts = _around.where((p) =>
          p.matches(_search.text) && (_editingPickup || p.id != pickup.id));
      final names = shortcuts.map((p) => p.name.toLowerCase()).toSet();
      final results = [
        ...shortcuts,
        ..._found.where((p) => !names.contains(p.name.toLowerCase())),
      ];

      return AppPage(
        title: 'Plan your ride',
        children: [
          AppCard(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      _Stop(
                        icon: Icons.my_location_rounded,
                        label: 'Pickup',
                        value: pickup.name,
                        selected: _editingPickup,
                        onTap: () => setState(() => _editingPickup = true),
                      ),
                      const Divider(indent: 48),
                      _Stop(
                        icon: Icons.flag_rounded,
                        label: 'Drop-off',
                        value: dropoff?.name ?? 'Choose a place',
                        selected: !_editingPickup,
                        onTap: () => setState(() => _editingPickup = false),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Swap pickup and drop-off',
                  onPressed: dropoff == null ? null : _booking.swapRoute,
                  icon: const Icon(Icons.swap_vert_rounded),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _search,
            onChanged: _onTyped,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) {
              if (results.length == 1) _select(results.first);
            },
            decoration: InputDecoration(
              fillColor: context.colors.control,
              hintText: _editingPickup ? 'Search pickup' : 'Search destination',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: _clearSearch),
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(typed
                    ? 'Results'
                    : _editingPickup
                        ? 'Pick you up from'
                        : 'Popular places'),
                const SizedBox(height: 4),
                if (_editingPickup) _liveLocationRow(),
                if (_loading)
                  const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: LinearProgressIndicator()),
                if (_offline)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('Live search needs internet. Try again.',
                        style:
                            TextStyle(fontSize: 13, color: context.colors.sub)),
                  ),
                if (results.isEmpty && !_loading && !_offline)
                  EmptyState(
                      icon: Icons.travel_explore_rounded,
                      title: typed ? 'No place found' : 'Search any place',
                      message: typed
                          ? 'Try another spelling or a nearby landmark.'
                          : 'Type a street, shop, school or area.')
                else
                  for (final p in results)
                    ListRow(
                      icon: p.icon,
                      title: p.name,
                      subtitle: p.address,
                      value: _editingPickup
                          ? null
                          : '${Catalog.roadKm(pickup.point, p.point).toStringAsFixed(1)} km',
                      onTap: () => _select(p),
                    ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _Stop extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;

  const _Stop(
      {required this.icon,
      required this.label,
      required this.value,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            IconCircle(icon,
                size: 38,
                color: selected ? AppTheme.purple : null,
                iconColor: selected ? Colors.white : null),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style:
                          TextStyle(fontSize: 11.5, color: context.colors.sub)),
                  Text(value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
