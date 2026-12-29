import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/booking/booking_controller.dart';
import '../../core/data/catalog.dart';
import '../../core/widgets/app_map.dart';
import '../../core/widgets/app_widgets.dart';
import '../rides/ride_navigation.dart';
import 'controllers/home_controller.dart';

/// Captains around the user on a live map.
class NearbyMapScreen extends StatelessWidget {
  const NearbyMapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final home = Get.find<HomeController>();
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Obx(() => AppMap(
                  drivers: home.nearbyDrivers.toList(),
                  onDriverTap: _showCaptain,
                  fitPadding: const EdgeInsets.fromLTRB(50, 130, 50, 270),
                )),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  RoundButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Back',
                      onTap: () => goBack(context)),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      decoration: BoxDecoration(
                          color: context.colors.control,
                          borderRadius: BorderRadius.circular(24)),
                      child: Obx(() => Text(
                          home.nearbyDrivers.isEmpty
                              ? 'No captains nearby'
                              : '${home.nearbyDrivers.length} captains nearby',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w500))),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              minimum: const EdgeInsets.fromLTRB(20, 0, 20, 34),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: AppCard(
                  child: Obx(() => Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final d in home.nearbyDrivers.take(2))
                            _CaptainRow(d, onTap: () => _showCaptain(d)),
                          if (home.nearbyDrivers.isEmpty)
                            Text(
                                'Nobody is online around you right now. Captains appear here the moment they go online.',
                                style: TextStyle(
                                    fontSize: 13, color: context.colors.sub)),
                          const SizedBox(height: 10),
                          PillButton(
                              label: 'Book a ride',
                              icon: Icons.north_east_rounded,
                              onTap: resumeRide),
                        ],
                      )),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showCaptain(DriverModel d) {
    showAppSheet<void>(
      title: d.name,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListRow(
              icon: Icons.directions_car_outlined,
              title: d.vehicleName,
              subtitle:
                  [d.color, d.plate].where((s) => s.isNotEmpty).join(' • ')),
          ListRow(
              icon: Icons.star_outline_rounded,
              title: d.rating > 0 ? d.rating.toStringAsFixed(1) : 'New captain',
              subtitle: 'Rating'),
          ListRow(
              icon: Icons.schedule_rounded, title: _eta(d), subtitle: 'Away'),
          const SizedBox(height: 14),
          PillButton(
            label: 'Ride with ${d.name.split(' ').first}',
            onTap: () {
              Get.find<BookingController>().preferredDriverId = d.id;
              Navigator.of(context).pop();
              resumeRide();
            },
          ),
        ],
      ),
    );
  }
}

String _eta(DriverModel d) {
  final from = Get.find<BookingController>().pickup.value.point;
  return '${Catalog.minutesFor(Catalog.roadKm(d.point, from))} min';
}

class _CaptainRow extends StatelessWidget {
  final DriverModel driver;
  final VoidCallback onTap;

  const _CaptainRow(this.driver, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Avatar(name: driver.name, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(driver.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500)),
                  Text(driver.vehicleName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontSize: 12, color: context.colors.sub)),
                ],
              ),
            ),
            Text(_eta(driver),
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
