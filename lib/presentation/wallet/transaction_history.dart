import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../app/app_theme.dart';
import '../../core/widgets/app_widgets.dart';
import '../home/home_tab.dart';
import 'controllers/wallet_controller.dart';

class TransactionRow extends StatelessWidget {
  final WalletTx tx;
  final String Function(num) money;

  const TransactionRow(this.tx, {super.key, required this.money});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ListRow(
      icon: tx.isCredit ? Icons.south_west_rounded : Icons.north_east_rounded,
      title: tx.title,
      subtitle: rideDate(tx.date),
      value: '${tx.isCredit ? '+' : '-'}${money(tx.amount)}',
      valueColor: tx.isCredit
          ? (dark ? const Color(0xFF4FCB88) : AppTheme.success)
          : null,
    );
  }
}

class TransactionHistoryScreen extends StatelessWidget {
  const TransactionHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final wallet = Get.find<WalletController>();
    return Obx(() {
      final byMonth = <String, List<WalletTx>>{};
      for (final t in wallet.transactions) {
        byMonth
            .putIfAbsent(DateFormat('MMMM yyyy').format(t.date), () => [])
            .add(t);
      }
      return AppPage(
        title: 'Wallet history',
        children: [
          if (byMonth.isEmpty)
            const AppCard(
              child: EmptyState(
                  icon: Icons.receipt_long_rounded,
                  title: 'No transactions yet',
                  message: 'Top-ups and ride payments are listed here.'),
            ),
          for (final month in byMonth.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: AppCard(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionHeader(month.key),
                    const SizedBox(height: 4),
                    for (final t in month.value)
                      TransactionRow(t, money: wallet.money),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}
