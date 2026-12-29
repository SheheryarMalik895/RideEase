import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../app/app_theme.dart';
import '../../app/modules/booking/booking_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_widgets.dart';
import 'route_card.dart';

class PaymentSuccessScreen extends StatelessWidget {
  const PaymentSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final r = Get.arguments;
    void home() => Get.offAllNamed(AppRoutes.home);
    if (r is! RideReceipt) {
      return AppPage(
        title: 'Receipt',
        footer: PillButton(label: 'Back to home', onTap: home),
        children: const [
          EmptyState(
              icon: Icons.receipt_long_rounded,
              title: 'No receipt to show',
              message: 'Finished rides are listed under Activity.')
        ],
      );
    }

    final date = DateFormat('d MMMM yyyy, hh:mm a').format(r.date);
    final rows = <(String, String)>[
      ('From', r.pickup),
      ('To', r.dropoff),
      ('Captain', r.captain),
      ('Payment', r.method),
      if (r.sendTo.isNotEmpty) ('Captain\'s number', r.sendTo),
      if (r.tip > 0) ('Tip', Money.pkr(r.tip)),
      ('Date', date),
      if (r.id != 'offline') ('Ride ID', r.id),
    ];

    return AppPage(
      showBack: false,
      title: 'Receipt',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PillButton(label: 'Done', onTap: home),
          const SizedBox(height: 10),
          PillButton(
            label: 'Copy receipt',
            icon: Icons.copy_rounded,
            color: context.colors.control,
            textColor: context.colors.text,
            onTap: () {
              Clipboard.setData(ClipboardData(
                  text: [
                'RideEase receipt',
                for (final (label, value) in rows) '$label: $value',
                'Total: ${Money.pkr(r.total)}',
              ].join('\n')));
              toast('Receipt copied', 'Paste it anywhere you need it.');
            },
          ),
        ],
      ),
      children: [
        const SizedBox(height: 14),
        Center(
          child: IconCircle(
              r.due == 0 ? Icons.check_rounded : Icons.payments_rounded,
              size: 88,
              color: r.due == 0 ? AppTheme.purple : AppTheme.yellow,
              iconColor: r.due == 0 ? Colors.white : Colors.black),
        ),
        const SizedBox(height: 18),
        Text(
            r.paidFromWallet
                ? 'Paid from your wallet to your captain'
                : r.due == 0
                    ? 'Paid to your captain'
                    : r.paidByHand
                        ? 'Fare paid, please give the ${Money.pkr(r.due)} tip'
                        : 'Please pay your captain',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: context.colors.sub)),
        Text(Money.pkr(r.total),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w600)),
        const SizedBox(height: 22),
        AppCard(
          child: Column(
            children: [
              for (final (label, value) in rows) AmountRow(label, value)
            ],
          ),
        ),
      ],
    );
  }
}
