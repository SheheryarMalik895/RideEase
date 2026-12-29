import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/booking/booking_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../core/data/catalog.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_widgets.dart';

class RideTypeSelectionScreen extends StatelessWidget {
  const RideTypeSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final booking = Get.find<BookingController>();
    return Obx(() {
      final selected = booking.rideType.value;
      final km = booking.km;
      return AppPage(
        title: 'Choose a ride',
        subtitle:
            '${booking.pickup.value.name} to ${booking.dropoff.value?.name ?? ''}',
        footer: PillButton(
            label: 'Continue with ${selected.name}',
            onTap: () => Get.toNamed(AppRoutes.fareEstimate)),
        children: [
          for (final type in Catalog.rideTypes)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                borderColor: type.id == selected.id ? AppTheme.purple : null,
                onTap: () => booking.rideType.value = type,
                child: Row(
                  children: [
                    IconCircle(
                      type.icon,
                      size: 56,
                      color: type.id == selected.id ? AppTheme.purple : null,
                      iconColor: type.id == selected.id ? Colors.white : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(type.name,
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600)),
                          Text(type.description,
                              style: TextStyle(
                                  fontSize: 12.5, color: context.colors.sub)),
                          Text(
                              '${type.seats} ${type.seats == 1 ? 'seat' : 'seats'}  •  ${booking.minutes} min trip',
                              style: TextStyle(
                                  fontSize: 12.5, color: context.colors.sub)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(Money.pkr(Catalog.quote(type, km).total),
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}
