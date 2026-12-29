import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/booking/booking_controller.dart';
import '../../core/utils/money.dart';
import '../../core/utils/open_link.dart';
import '../../core/widgets/app_map.dart';
import '../../core/widgets/app_widgets.dart';
import 'fare_estimate.dart';
import 'route_card.dart';

class DriverFoundScreen extends StatelessWidget {
  const DriverFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final booking = Get.find<BookingController>();
    return Obx(() {
      final driver = booking.driver.value;
      final to = booking.dropoff.value;
      if (driver == null || to == null) return const Scaffold();
      final here = booking.stage.value == RideStage.captainArrived;
      return MapSheetLayout(
        map: AppMap(
            pickup: booking.pickup.value.point,
            route: here ? const [] : booking.approach.value?.points ?? const [],
            car: booking.carPosition),
        sheet: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
                here
                    ? 'Your captain is here'
                    : 'Arriving in ${booking.captainEta} min',
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
            Text(
                here
                    ? 'Check the plate, then get in. The captain starts the trip.'
                    : 'You can follow the car on the map.',
                style: TextStyle(fontSize: 12.5, color: context.colors.sub)),
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                children: [
                  CaptainHeader(
                      name: driver.name,
                      details: [driver.color, driver.vehicleName]
                          .where((s) => s.isNotEmpty)
                          .join(' '),
                      rating: driver.rating),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 52),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: AppTheme.yellow,
                              borderRadius: BorderRadius.circular(16)),
                          child: Text(driver.plate,
                              style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 18,
                                  letterSpacing: 1,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                      if (driver.phone.isNotEmpty) ...[
                        const SizedBox(width: 10),
                        Tooltip(
                          message: 'Call the captain',
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => callNumber(driver.phone),
                            child:
                                const IconCircle(Icons.phone_rounded, size: 52),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: Column(
                children: [
                  RouteSummary(
                      pickup: booking.pickup.value.name, dropoff: to.name),
                  AmountRow('Fare', Money.pkr(booking.fare.total),
                      strong: true),
                ],
              ),
            ),
            const SizedBox(height: 12),
            PaymentPicker(booking: booking),
            const SizedBox(height: 16),
            PillButton(
              label: 'Cancel ride',
              color: context.colors.control,
              textColor: AppTheme.danger,
              onTap: () async {
                final sure = await confirmSheet(
                    title: 'Cancel this ride?',
                    message: here
                        ? '${driver.name} is already waiting for you.'
                        : '${driver.name} is already on the way to you.',
                    confirmLabel: 'Cancel ride');
                if (!sure) return;
                await booking.cancelRide();
              },
            ),
          ],
        ),
      );
    });
  }
}
