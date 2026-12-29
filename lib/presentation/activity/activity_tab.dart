import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/profile/profile_controller.dart';
import '../../core/widgets/app_widgets.dart';
import '../home/home_tab.dart';
import '../home/main_shell.dart';
import '../rides/route_card.dart';
import '../wallet/controllers/wallet_controller.dart';

/// Every finished ride with the totals on top.
class ActivityTab extends StatelessWidget {
  const ActivityTab({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = Get.find<ProfileController>();
    final wallet = Get.find<WalletController>();
    return Obx(() {
      final rides = profile.rides.toList();
      final total = rides.fold<double>(0, (sum, r) => sum + r.farePkr);
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, kNavClearance),
        children: [
          const SizedBox(
            height: 48,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Activity',
                  style: TextStyle(fontSize: 27, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: _Total(
                      label: 'Rides',
                      value: '${rides.length}',
                      bg: AppTheme.purple,
                      fg: Colors.white)),
              const SizedBox(width: 12),
              Expanded(
                  child: _Total(
                      label: 'Total spent',
                      value: wallet.money(total),
                      bg: AppTheme.yellow,
                      fg: Colors.black)),
            ],
          ),
          const SizedBox(height: 14),
          AppCard(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader('All rides'),
                const SizedBox(height: 4),
                if (rides.isEmpty)
                  const EmptyState(
                      icon: Icons.route_rounded,
                      title: 'No rides yet',
                      message: 'Your trips will show up here.')
                else
                  for (final r in rides)
                    ListRow(
                      icon: Icons.directions_car_outlined,
                      title: r.dropoff,
                      subtitle: rideDate(r.date),
                      value: wallet.money(r.farePkr),
                      onTap: () => _details(r, wallet),
                    ),
              ],
            ),
          ),
        ],
      );
    });
  }

  void _details(RideRecord r, WalletController wallet) {
    showAppSheet<void>(
      title: 'Ride details',
      builder: (_) => Column(
        children: [
          if (r.pickup.isNotEmpty) AmountRow('From', r.pickup),
          AmountRow('To', r.dropoff),
          if (r.driver.isNotEmpty) AmountRow('Captain', r.driver),
          if (r.date != null) AmountRow('Date', rideDate(r.date)),
          if (r.rating > 0) AmountRow('Your rating', '${r.rating} of 5'),
          const Divider(height: 24),
          AmountRow('Total', wallet.money(r.farePkr), strong: true),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  final String label;
  final String value;
  final Color bg;
  final Color fg;

  const _Total(
      {required this.label,
      required this.value,
      required this.bg,
      required this.fg});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: bg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: fg)),
          const SizedBox(height: 4),
          SizedBox(
            height: 34,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value,
                  style: TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w600, color: fg)),
            ),
          ),
        ],
      ),
    );
  }
}
