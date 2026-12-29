import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/booking/booking_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_map.dart';
import '../../core/widgets/app_widgets.dart';
import 'ride_navigation.dart';
import 'route_card.dart';

class FareEstimateScreen extends StatelessWidget {
  const FareEstimateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final booking = Get.find<BookingController>();
    return Obx(() {
      final from = booking.pickup.value;
      final to = booking.dropoff.value;
      if (to == null) return const Scaffold();
      final fare = booking.fare;
      final km = booking.km.toStringAsFixed(1);
      return AppPage(
        title: 'Confirm your ride',
        subtitle: '$km km  •  about ${booking.minutes} min',
        footer: PillButton(
          label:
              'Request ${booking.rideType.value.name} for ${Money.pkr(fare.total)}',
          loading: booking.busy.value,
          onTap: () async {
            if (await booking.requestRide()) {
              nextRideStep(rideRoute(booking.stage.value));
            }
          },
        ),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 200,
              child: AppMap(
                  pickup: from.point,
                  dropoff: to.point,
                  route: booking.route.value?.points ?? const [],
                  interactive: false),
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 10),
            child: RouteSummary(pickup: from.name, dropoff: to.name),
          ),
          const SizedBox(height: 14),
          _FareOffer(booking: booking),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader('Usual fare'),
                const SizedBox(height: 8),
                AmountRow('Base fare', Money.pkr(fare.base)),
                AmountRow('Distance ($km km)', Money.pkr(fare.distance)),
                AmountRow('Platform fee', Money.pkr(fare.platformFee)),
                if (fare.change.round() != 0)
                  AmountRow('Your change',
                      '${fare.change > 0 ? '+' : '-'} ${Money.pkr(fare.change.abs())}'),
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider()),
                AmountRow('Total', Money.pkr(fare.total), strong: true),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PaymentPicker(booking: booking),
        ],
      );
    });
  }
}

/// The rider names the fare; captains see it and decide.
class _FareOffer extends StatelessWidget {
  final BookingController booking;

  const _FareOffer({required this.booking});

  @override
  Widget build(BuildContext context) {
    final fare = booking.fare;
    final step = booking.fareStep;
    return AppCard(
      child: Column(
        children: [
          const Text('Your fare',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Row(
            children: [
              RoundButton(
                  icon: Icons.remove_rounded,
                  tooltip: 'Lower the fare by $step',
                  color: context.colors.bg,
                  onTap: booking.canLowerFare
                      ? () => booking.changeFare(-step)
                      : null),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(Money.pkr(fare.total),
                      style: const TextStyle(
                          fontSize: 32, fontWeight: FontWeight.w600)),
                ),
              ),
              RoundButton(
                  icon: Icons.add_rounded,
                  tooltip: 'Raise the fare by $step',
                  color: context.colors.bg,
                  onTap: booking.canRaiseFare
                      ? () => booking.changeFare(step)
                      : null),
            ],
          ),
          const SizedBox(height: 10),
          Text(
              fare.change < 0
                  ? 'A lower fare can take longer. Usual is ${Money.pkr(fare.usual)}.'
                  : 'Captains see this fare and accept if it suits them.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: context.colors.sub)),
        ],
      ),
    );
  }
}

/// The chosen payment method; tapping it opens the full list.
class PaymentPicker extends StatelessWidget {
  final BookingController booking;

  const PaymentPicker({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final p = booking.payment.value;
      if (booking.paidByHand.value) {
        return const AppCard(
          padding: EdgeInsets.fromLTRB(18, 8, 18, 8),
          child: ListRow(
              icon: Icons.check_circle_rounded,
              title: 'Fare paid',
              subtitle: 'Your captain confirmed the payment'),
        );
      }
      return AppCard(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
        onTap: () => Get.toNamed(AppRoutes.paymentMethod),
        child: ListRow(
          icon: p.icon,
          title: p.title,
          subtitle: p.subtitle,
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      );
    });
  }
}
