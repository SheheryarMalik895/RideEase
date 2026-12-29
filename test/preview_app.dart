// Runs the whole app with sample data and without Firebase:
//   flutter run -d chrome -t test/preview_app.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:latlong2/latlong.dart';
import 'package:ride_ease/app/bindings/initial_binding.dart';
import 'package:ride_ease/app/location_controller.dart';
import 'package:ride_ease/core/services/maps_api.dart';
import 'package:ride_ease/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_captain.dart';
import 'support.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await fakeBackend(withData: true);
  Get.testMode = false;
  // Browsers without GPS get a sample drive through the city.
  if (kIsWeb) {
    Get.put(
        LocationController(
            source: ({required ask, required background}) async =>
                Stream.periodic(const Duration(seconds: 2),
                    (i) => LatLng(30.6655 - i * 0.0001, 73.1080))),
        permanent: true);
  }
  registerControllers(await SharedPreferences.getInstance());
  await DemoTown(db, Get.find<MapsApi>(), uid).open();
  runApp(const MyApp());
}
