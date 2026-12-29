import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/booking/booking_controller.dart';
import '../../app/modules/profile/profile_controller.dart';
import '../../core/utils/open_link.dart';
import '../../core/widgets/app_map.dart';
import '../../core/widgets/app_widgets.dart';
import '../profile/profile_sheets.dart';
import 'route_card.dart';

class LiveRideMapScreen extends StatelessWidget {
  const LiveRideMapScreen({super.key});

  BookingController get _booking => Get.find<BookingController>();

  void _safety() {
    final contact = Get.find<ProfileController>().emergencyContact;
    final driver = _booking.driver.value;
    final trip = 'I am on a RideEase trip from ${_booking.pickup.value.name} '
        'to ${_booking.dropoff.value?.name}. Captain ${driver?.name}, '
        '${driver?.vehicleName}, ${driver?.plate}.';
    showAppSheet<void>(
      title: 'Safety',
      builder: (context) => Obx(() => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ListRow(
                icon: Icons.emergency_outlined,
                title: contact.value.isEmpty
                    ? 'Add an emergency contact'
                    : 'Call ${contact.value}',
                subtitle: 'Emergency contact',
                trailing: contact.value.isEmpty
                    ? const Icon(Icons.chevron_right_rounded)
                    : null,
                onTap: () {
                  if (contact.value.isNotEmpty) {
                    callNumber(contact.value);
                    return;
                  }
                  Navigator.of(context).pop();
                  showEmergencySheet();
                },
              ),
              ListRow(
                  icon: Icons.local_police_outlined,
                  title: 'Call 15',
                  subtitle: 'Police helpline',
                  onTap: () => callNumber('15')),
              ListRow(
                  icon: Icons.medical_services_outlined,
                  title: 'Call 1122',
                  subtitle: 'Rescue and ambulance',
                  onTap: () => callNumber('1122')),
              const SizedBox(height: 14),
              PillButton(
                label: 'Copy trip details to share',
                icon: Icons.copy_rounded,
                onTap: () {
                  Clipboard.setData(ClipboardData(text: trip));
                  Navigator.of(context).pop();
                  toast('Trip details copied', 'Paste them in any message.');
                },
              ),
              const SizedBox(height: 10),
              PillButton.quiet(
                context,
                label: 'The trip is over, end it',
                onTap: () async {
                  Navigator.of(context).pop();
                  if (await confirmSheet(
                      title: 'End the trip yourself?',
                      message:
                          'Normally the captain ends it. Use this when their phone is off.',
                      confirmLabel: 'End trip')) {
                    await _booking.endTripMyself();
                  }
                },
              ),
            ],
          )),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final driver = _booking.driver.value;
      final to = _booking.dropoff.value;
      if (driver == null || to == null) return const Scaffold();
      return MapSheetLayout(
        map: AppMap(
            pickup: _booking.pickup.value.point,
            dropoff: to.point,
            route: _booking.route.value?.points ?? const [],
            car: _booking.carPosition,
            followCar: true),
        topRight: RoundButton(
            icon: Icons.shield_outlined, tooltip: 'Safety', onTap: _safety),
        sheet: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('On the way to ${to.name}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                  value: _booking.progress.value,
                  minHeight: 10,
                  backgroundColor: context.colors.card),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                    child:
                        Fact('${_booking.remainingMinutes} min', 'Time left')),
                const SizedBox(width: 12),
                Expanded(
                    child: Fact('${_booking.remainingKm.toStringAsFixed(1)} km',
                        'Distance left')),
              ],
            ),
            const SizedBox(height: 12),
            AppCard(
              child: CaptainHeader(
                  name: driver.name,
                  details: '${driver.vehicleName}  •  ${driver.plate}',
                  rating: driver.rating),
            ),
          ],
        ),
      );
    });
  }
}
