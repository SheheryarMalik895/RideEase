import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../app/app_theme.dart';
import '../../app/location_controller.dart';
import '../../app/modules/booking/booking_controller.dart';
import '../../app/modules/profile/profile_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/card_stack.dart';
import '../profile/profile_sheets.dart';
import '../rides/ride_navigation.dart';
import '../wallet/controllers/wallet_controller.dart';
import 'controllers/home_controller.dart';
import 'main_shell.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = Get.find<ProfileController>();
    final wallet = Get.find<WalletController>();
    final home = Get.find<HomeController>();
    final c = context.colors;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, kNavClearance),
      children: [
        Row(
          children: [
            RoundButton(
                icon: Icons.notes_rounded, tooltip: 'Menu', onTap: _showMenu),
            const Spacer(),
            RoundButton(
                icon: Icons.notifications_none_rounded,
                tooltip: 'Updates',
                onTap: _showUpdates),
            const SizedBox(width: 10),
            Tooltip(
              message: 'Profile',
              child: GestureDetector(
                onTap: () => home.tab.value = 3,
                child: Obx(() => Avatar(
                    name: profile.displayName,
                    photoUrl: profile.photoUrl.value)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Obx(() => Text('Hello ${profile.firstName}!',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                fontSize: 27, height: 1.2, fontWeight: FontWeight.w600))),
        const SizedBox(height: 2),
        Text('Where are you going today?',
            style: TextStyle(fontSize: 13.5, color: c.sub)),
        const SizedBox(height: 18),
        Obx(() {
          wallet.transactions.length; // rebuild when a payment comes in
          return CardStack(
            backLeading: const Icon(Icons.confirmation_number_rounded,
                color: Colors.black, size: 20),
            backText: 'Promo codes',
            onBackTap: () => Get.toNamed(AppRoutes.promoCode),
            actionLabel: 'Top up',
            onAction: () => Get.toNamed(AppRoutes.addMoney),
            front: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.account_balance_wallet_rounded,
                    color: Colors.white, size: 22),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Balance', style: TextStyle(fontSize: 13)),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(wallet.money(wallet.balance.value),
                                style: const TextStyle(
                                    fontSize: 30,
                                    height: 1.25,
                                    fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('This week', style: TextStyle(fontSize: 11)),
                        Text(wallet.money(wallet.spentThisWeek),
                            style: const TextStyle(fontSize: 14)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Name', style: TextStyle(fontSize: 11)),
                Padding(
                  padding: const EdgeInsets.only(right: 142),
                  child: Text(profile.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14)),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 14),
        const _WhereTo(),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Action(Icons.north_east_rounded, 'Ride', resumeRide),
              _Action(Icons.map_outlined, 'Nearby',
                  () => Get.toNamed(AppRoutes.nearbyMap)),
              _Action(Icons.credit_card_rounded, 'Cards',
                  () => Get.toNamed(AppRoutes.cardManagement)),
              _Action(Icons.more_horiz_rounded, 'More', _showMenu),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _NotchedCard(
          child: Obx(() {
            final rides = profile.rides.take(4).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader('Recent rides',
                    action: rides.isEmpty ? null : 'View all',
                    onAction: () => home.tab.value = 2),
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
                    ),
              ],
            );
          }),
        ),
      ],
    );
  }

  void _showMenu() {
    void go(BuildContext context, VoidCallback next) {
      Navigator.of(context).pop();
      next();
    }

    showAppSheet<void>(
      title: 'More',
      builder: (context) => Column(
        children: [
          ListRow(
              icon: Icons.confirmation_number_outlined,
              title: 'Promo codes',
              onTap: () => go(context, () => Get.toNamed(AppRoutes.promoCode))),
          ListRow(
              icon: Icons.receipt_long_rounded,
              title: 'Wallet history',
              onTap: () =>
                  go(context, () => Get.toNamed(AppRoutes.transactionHistory))),
          ListRow(
              icon: Icons.emergency_outlined,
              title: 'Emergency contact',
              onTap: () => go(context, showEmergencySheet)),
          ListRow(
              icon: Icons.tune_rounded,
              title: 'Settings',
              onTap: () => go(context, showSettingsSheet)),
        ],
      ),
    );
  }

  void _showUpdates() {
    final wallet = Get.find<WalletController>();
    showAppSheet<void>(
      title: 'Updates',
      builder: (_) => Obx(() {
        final latest = wallet.transactions.take(5).toList();
        if (latest.isEmpty) {
          return const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'Nothing new',
              message: 'Wallet and ride updates appear here.');
        }
        return Column(
          children: [
            for (final t in latest)
              ListRow(
                icon: t.isCredit
                    ? Icons.south_west_rounded
                    : Icons.north_east_rounded,
                title: t.title,
                subtitle: rideDate(t.date),
                value: '${t.isCredit ? '+' : '-'}${wallet.money(t.amount)}',
              ),
          ],
        );
      }),
    );
  }
}

/// The year is left out for this year, so the text fits next to an amount.
String rideDate(DateTime? date) {
  if (date == null) return '';
  final thisYear = date.year == DateTime.now().year;
  return DateFormat(thisYear ? 'hh:mm a  •  d MMM' : 'd MMM yyyy').format(date);
}

/// Destination search, or the way back into a ride that is still running.
class _WhereTo extends StatelessWidget {
  const _WhereTo();

  @override
  Widget build(BuildContext context) {
    final booking = Get.find<BookingController>();
    final gps = Get.find<LocationController>();
    return Obx(() {
      final active = booking.isActive;
      return AppCard(
        color: active ? AppTheme.yellow : null,
        padding: const EdgeInsets.fromLTRB(8, 8, 18, 8),
        onTap: resumeRide,
        child: Row(
          children: [
            IconCircle(
              active
                  ? Icons.directions_car_filled_rounded
                  : Icons.search_rounded,
              color: active ? Colors.black : AppTheme.purple,
              iconColor: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    switch (booking.stage.value) {
                      RideStage.planning => 'Where to?',
                      RideStage.arrived => 'Ride finished, settle the fare',
                      _ => 'Ride to ${booking.dropoff.value?.name ?? ''}',
                    },
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: active ? Colors.black : context.colors.text),
                  ),
                  if (!active)
                    Text(
                      'From ${booking.pickup.value.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: context.colors.sub),
                    ),
                ],
              ),
            ),
            if (active)
              const Text('Open',
                  style: TextStyle(fontSize: 12.5, color: Colors.black))
            else if (gps.isLive && booking.pickupIsLive.value)
              const _LiveTag(),
          ],
        ),
      );
    });
  }
}

/// Shown while the pickup follows the phone's GPS.
class _LiveTag extends StatelessWidget {
  const _LiveTag();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.circle, size: 8, color: AppTheme.success),
        const SizedBox(width: 6),
        Text('Live',
            style: TextStyle(fontSize: 12.5, color: context.colors.sub)),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _Action(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              IconCircle(icon, size: 52),
              const SizedBox(height: 8),
              Text(label,
                  maxLines: 1,
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Card with the small half-round cut at the top edge.
class _NotchedCard extends StatelessWidget {
  final Widget child;

  const _NotchedCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        AppCard(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12), child: child),
        Container(
          width: 28,
          height: 11,
          decoration: BoxDecoration(
            color: context.colors.bg,
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(14)),
          ),
        ),
      ],
    );
  }
}
