import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../data/catalog.dart';

/// A drivable route that follows real streets.
class RoadRoute {
  final List<LatLng> points;
  final double km;
  final int minutes;

  const RoadRoute(this.points, {required this.km, required this.minutes});

  /// Used until the real route has loaded, or when there is no internet.
  factory RoadRoute.straight(LatLng a, LatLng b) {
    final km = Catalog.roadKm(a, b);
    return RoadRoute([a, b], km: km, minutes: Catalog.minutesFor(km));
  }

  /// The position after [t] (0 to 1) of the way.
  LatLng at(double t) {
    if (points.length < 2 || t <= 0) return points.first;
    if (t >= 1) return points.last;
    var left = _length(0) * t;
    for (var i = 1; i < points.length; i++) {
      final step = metersBetween(points[i - 1], points[i]);
      if (step > 0 && left <= step) {
        return _between(points[i - 1], points[i], left / step);
      }
      left -= step;
    }
    return points.last;
  }

  /// How much of the way (0 to 1) is done when standing at or near [p].
  double progressAt(LatLng p) {
    final total = _length(0);
    if (total == 0) return 1;
    var nearest = 0;
    for (var i = 1; i < points.length; i++) {
      if (metersBetween(points[i], p) < metersBetween(points[nearest], p)) {
        nearest = i;
      }
    }
    return (1 - _length(nearest) / total).clamp(0, 1).toDouble();
  }

  double _length(int from) {
    var sum = 0.0;
    for (var i = from + 1; i < points.length; i++) {
      sum += metersBetween(points[i - 1], points[i]);
    }
    return sum;
  }
}

double metersBetween(LatLng a, LatLng b) =>
    const Distance(roundResult: false).as(LengthUnit.Meter, a, b);

LatLng _between(LatLng a, LatLng b, double t) => LatLng(
    a.latitude + (b.latitude - a.latitude) * t,
    a.longitude + (b.longitude - a.longitude) * t);

/// Place search, address lookup and road routes from live OpenStreetMap data.
///
/// Photon and OSRM are free community servers: no key, but also no guarantee
/// and no heavy traffic. Before a public launch, move the two hosts below and
/// the tiles in app_map.dart to a paid or self-hosted service.
class MapsApi {
  MapsApi({http.Client? client}) : _client = client ?? http.Client();

  static const userAgent = 'RideEase/1.1 (flutter)';
  static const _photon = 'photon.komoot.io';
  static const _osrm = 'router.project-osrm.org';
  static const _maxKm = 100.0;

  final http.Client _client;

  /// Places matching [query], closest matches first. Throws when offline.
  Future<List<Place>> search(String query, LatLng near) async {
    final data = await _get(Uri.https(_photon, '/api/', {
      'q': query,
      'lat': '${near.latitude}',
      'lon': '${near.longitude}',
      'limit': '12',
      'lang': 'en',
    }));
    final seen = <String>{};
    return _features(data)
        .map(_toPlace)
        .whereType<Place>()
        .where((p) => Catalog.roadKm(near, p.point) <= _maxKm)
        .where((p) => seen.add('${p.name}|${p.address}'))
        .toList();
  }

  /// Well-known places around [point], a few of each kind, closest first.
  /// Empty when offline.
  Future<List<Place>> popularNear(LatLng point) async {
    final known = _popular;
    if (known != null && metersBetween(known.$1, point) < 2000) return known.$2;
    try {
      final data = await _get(Uri.https(_photon, '/reverse', {
        'lat': '${point.latitude}',
        'lon': '${point.longitude}',
        'radius': '15',
        'limit': '50',
        'lang': 'en',
        'osm_tag': [
          'railway:station',
          'amenity:bus_station',
          'amenity:hospital',
          'amenity:university',
          'amenity:college',
          'amenity:marketplace',
          'shop:mall',
          'leisure:park',
          'leisure:stadium',
        ],
      }));
      final picked = <(Object?, Place)>[];
      for (final f in _features(data)) {
        final kind = (f['properties'] as Map)['osm_value'];
        final place = _toPlace(f);
        if (place == null) continue;
        final same = picked.where((e) => e.$1 == kind).map((e) => e.$2);
        // Large places are often mapped several times: once is enough.
        if (same.length >= 2 ||
            same.any((p) =>
                p.name == place.name ||
                metersBetween(p.point, place.point) < 400)) {
          continue;
        }
        picked.add((kind, place));
      }
      final places = [for (final (_, p) in picked) p].take(10).toList();
      _popular = (point, places);
      return places;
    } catch (e) {
      debugPrint('Places nearby failed: $e');
      return const [];
    }
  }

  (LatLng, List<Place>)? _popular;

  /// The street or area at [point], or null when it is unknown.
  Future<String?> nameOf(LatLng point) async {
    try {
      final data = await _get(Uri.https(_photon, '/reverse', {
        'lat': '${point.latitude}',
        'lon': '${point.longitude}',
        'lang': 'en',
        'limit': '1',
        'layer': ['house', 'street', 'district'],
      }));
      final found = _features(data);
      if (found.isEmpty) return null;
      final p = found.first['properties'] as Map<String, dynamic>;
      return (p['street'] ?? p['name'] ?? p['district']) as String?;
    } catch (e) {
      debugPrint('Address lookup failed: $e');
      return null;
    }
  }

  /// The fastest road route, or null when it cannot be loaded.
  Future<RoadRoute?> route(LatLng from, LatLng to) async {
    try {
      final data = await _get(Uri.https(
          _osrm,
          '/route/v1/driving/${from.longitude},${from.latitude};'
          '${to.longitude},${to.latitude}',
          {'overview': 'full', 'geometries': 'geojson'}));
      final best = (data['routes'] as List).first as Map<String, dynamic>;
      final line = (best['geometry'] as Map)['coordinates'] as List;
      final points = [
        for (final c in line)
          LatLng(((c as List)[1] as num).toDouble(), (c[0] as num).toDouble())
      ];
      if (points.length < 2) return null;
      final km = (best['distance'] as num) / 1000;
      // OSRM assumes empty roads, so city traffic sets the lower limit.
      final free = ((best['duration'] as num) / 60).ceil();
      return RoadRoute(points,
          km: km, minutes: math.max(free, Catalog.minutesFor(km)));
    } catch (e) {
      debugPrint('Route failed: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> _get(Uri uri) async {
    final response = await _client.get(uri, headers: {
      if (!kIsWeb) 'User-Agent': userAgent, // browsers do not allow this one
    }).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) {
      throw http.ClientException('HTTP ${response.statusCode}', uri);
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  static List<Map<String, dynamic>> _features(Map<String, dynamic> data) =>
      (data['features'] as List? ?? const []).cast<Map<String, dynamic>>();

  static Place? _toPlace(Map<String, dynamic> feature) {
    final p = feature['properties'] as Map<String, dynamic>;
    final at = (feature['geometry'] as Map)['coordinates'] as List;
    final name = (p['name'] ?? p['street']) as String?;
    if (name == null) return null;
    final address = {p['street'], p['district'], p['city'] ?? p['county']}
        .whereType<String>()
        .where((s) => s != name)
        .join(', ');
    return Place(
        'osm_${p['osm_type']}${p['osm_id']}',
        name,
        address,
        LatLng((at[1] as num).toDouble(), (at[0] as num).toDouble()),
        _icons[p['osm_value']] ?? Icons.place_outlined);
  }

  static const _icons = <String, IconData>{
    'hospital': Icons.local_hospital_rounded,
    'clinic': Icons.local_hospital_rounded,
    'pharmacy': Icons.local_pharmacy_rounded,
    'school': Icons.school_rounded,
    'college': Icons.school_rounded,
    'university': Icons.school_rounded,
    'bus_stop': Icons.directions_bus_rounded,
    'bus_station': Icons.directions_bus_rounded,
    'station': Icons.train_rounded,
    'restaurant': Icons.restaurant_rounded,
    'fast_food': Icons.restaurant_rounded,
    'cafe': Icons.local_cafe_rounded,
    'bank': Icons.account_balance_rounded,
    'fuel': Icons.local_gas_station_rounded,
    'place_of_worship': Icons.mosque_rounded,
    'park': Icons.park_rounded,
    'marketplace': Icons.storefront_rounded,
    'mall': Icons.local_mall_rounded,
    'stadium': Icons.stadium_rounded,
    'hotel': Icons.hotel_rounded,
    'suburb': Icons.home_work_rounded,
    'residential': Icons.home_work_rounded,
  };
}
