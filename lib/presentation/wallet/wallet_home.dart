import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/card_stack.dart';
import '../home/main_shell.dart';
import 'controllers/card_controller.dart';
import 'controllers/wallet_controller.dart';
import 'transaction_history.dart';
import 'week_chart.dart';

class WalletTab extends StatelessWidget {
  const WalletTab({super.key});

  @override
  Widget build(BuildContext context) {
    final wallet = Get.find<WalletController>();
    final cards = Get.find<CardController>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, kNavClearance),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Wallet',
                  style: TextStyle(fontSize: 27, fontWeight: FontWeight.w600)),
            ),
            RoundButton(
                icon: Icons.receipt_long_rounded,
                tooltip: 'History',
                onTap: () => Get.toNamed(AppRoutes.transactionHistory)),
          ],
        ),
        const SizedBox(height: 16),
        Obx(() {
          final card = cards.primary;
          final usd = wallet.showUsd.value;
          final balance = wallet.balance.value;
          return CardStack(
            backLeading: const Icon(Icons.credit_card_rounded,
                color: Colors.black, size: 20),
            backText: card == null
                ? 'Add a card'
                : '${card.type}  **** ${card.lastFour}',
            onBackTap: () => Get.toNamed(AppRoutes.cardManagement),
            actionLabel: 'Top up',
            onAction: () => Get.toNamed(AppRoutes.addMoney),
            front: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                        child: Text('Balance', style: TextStyle(fontSize: 13))),
                    Material(
                      color: const Color(0x33000000),
                      shape: const StadiumBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: wallet.showUsd.toggle,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(usd ? 'USD' : 'PKR',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 12.5)),
                              const SizedBox(width: 4),
                              const Icon(Icons.swap_horiz_rounded,
                                  size: 16, color: Colors.white),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(wallet.money(balance),
                      style: const TextStyle(
                          fontSize: 34,
                          height: 1.25,
                          fontWeight: FontWeight.w600)),
                ),
                const SizedBox(height: 22),
                const Text('About', style: TextStyle(fontSize: 11)),
                Text(Money.format(balance, inUsd: !usd),
                    style: const TextStyle(fontSize: 14)),
              ],
            ),
          );
        }),
        const SizedBox(height: 14),
        AppCard(
          child: Obx(() => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Spent this week',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                      Text(wallet.money(wallet.spentThisWeek),
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  WeekChart(days: wallet.weekSpending, money: wallet.money),
                ],
              )),
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
          child: Obx(() {
            final latest = wallet.transactions.take(5).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader('Transactions',
                    action: latest.isEmpty ? null : 'View all',
                    onAction: () => Get.toNamed(AppRoutes.transactionHistory)),
                if (latest.isEmpty)
                  const EmptyState(
                      icon: Icons.receipt_long_rounded,
                      title: 'No transactions yet',
                      message: 'Top up to pay for rides without cash.')
                else
                  for (final t in latest)
                    TransactionRow(t, money: wallet.money),
              ],
            );
          }),
        ),
      ],
    );
  }
}
