import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/booking/booking_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_widgets.dart';
import 'fare_estimate.dart';
import 'ride_navigation.dart';
import 'route_card.dart';

class TripSummaryScreen extends StatefulWidget {
  const TripSummaryScreen({super.key});

  @override
  State<TripSummaryScreen> createState() => _TripSummaryScreenState();
}

class _TripSummaryScreenState extends State<TripSummaryScreen> {
  static const _tips = [0, 50, 100, 200];

  final _booking = Get.find<BookingController>();
  int _rating = 5;
  int _tip = 0;

  Future<void> _settle() async {
    final receipt =
        await _booking.settle(rating: _rating, tip: _tip.toDouble());
    if (receipt != null) {
      nextRideStep(AppRoutes.paymentSuccess, arguments: receipt);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final driver = _booking.driver.value;
      final to = _booking.dropoff.value;
      if (driver == null || to == null) return const Scaffold();
      final fare = _booking.fare.total.roundToDouble();
      final total = Money.pkr(fare + _tip);
      final wallet = _booking.payment.value.isWallet;
      final paid = _booking.paidByHand.value;
      final action = wallet && !paid
          ? 'Pay $total'
          : !paid
              ? 'Finish, pay captain $total'
              : _tip == 0
                  ? 'Finish'
                  : 'Finish, tip captain ${Money.pkr(_tip)}';
      return AppPage(
        title: 'You have arrived',
        subtitle: to.name,
        footer: PillButton(
          label: action,
          loading: _booking.busy.value,
          onTap: _settle,
        ),
        children: [
          AppCard(
            child: Column(
              children: [
                CaptainHeader(
                    name: driver.name,
                    details: '${driver.vehicleName}  •  ${driver.plate}',
                    rating: driver.rating),
                const Divider(height: 32),
                const Text('How was your ride?',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 1; i <= 5; i++)
                        IconButton(
                          tooltip: '$i ${i == 1 ? 'star' : 'stars'}',
                          onPressed: () => setState(() => _rating = i),
                          icon: Icon(
                            i <= _rating
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            size: 34,
                            color: i <= _rating
                                ? AppTheme.yellow
                                : context.colors.sub,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader('Add a tip'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final t in _tips) ...[
                      if (t != _tips.first) const SizedBox(width: 8),
                      Expanded(
                        child: ChoicePill(
                            label: t == 0 ? 'None' : '$t',
                            selected: t == _tip,
                            onTap: () => setState(() => _tip = t)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                AmountRow('Fare', Money.pkr(fare)),
                AmountRow('Tip', Money.pkr(_tip)),
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider()),
                AmountRow('Total', total, strong: true),
              ],
            ),
          ),
          const SizedBox(height: 14),
          PaymentPicker(booking: _booking),
        ],
      );
    });
  }
}
