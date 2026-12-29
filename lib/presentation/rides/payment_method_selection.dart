import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/booking/booking_controller.dart';
import '../../core/data/catalog.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_widgets.dart';
import '../wallet/controllers/wallet_controller.dart';

class PaymentMethodScreen extends StatelessWidget {
  const PaymentMethodScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final booking = Get.find<BookingController>();
    final wallet = Get.find<WalletController>();
    return Obx(() {
      final selected = booking.payment.value;
      return AppPage(
        title: 'Payment method',
        footer: PillButton(
            label: 'Use ${selected.title}', onTap: () => goBack(context)),
        children: [
          for (final p in Catalog.payments)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                borderColor: p.id == selected.id ? AppTheme.purple : null,
                onTap: () => booking.choosePayment(p),
                child: ListRow(
                  icon: p.icon,
                  title: p.title,
                  subtitle: p.isWallet
                      ? 'Balance ${Money.pkr(wallet.balance.value)}'
                      : p.subtitle,
                  trailing: Icon(
                    p.id == selected.id
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    color: p.id == selected.id
                        ? AppTheme.purple
                        : context.colors.sub,
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}
