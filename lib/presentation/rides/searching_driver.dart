import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/app_theme.dart';
import '../../app/modules/booking/booking_controller.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_widgets.dart';
import '../home/controllers/home_controller.dart';
import 'route_card.dart';

class SearchingDriverScreen extends StatefulWidget {
  const SearchingDriverScreen({super.key});

  @override
  State<SearchingDriverScreen> createState() => _SearchingDriverScreenState();
}

class _SearchingDriverScreenState extends State<SearchingDriverScreen>
    with SingleTickerProviderStateMixin {
  final _booking = Get.find<BookingController>();
  late final AnimationController _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))
    ..repeat();
  final _home = Get.find<HomeController>();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => AppPage(
          title: 'Finding your captain',
          subtitle: switch (_home.nearbyDrivers.length) {
            0 => 'No captain is online nearby yet. We keep looking.',
            1 => '1 captain nearby',
            final n => '$n captains nearby',
          },
          footer: PillButton(
            label: 'Cancel request',
            color: context.colors.control,
            textColor: AppTheme.danger,
            loading: _booking.busy.value,
            onTap: _booking.cancelRide,
          ),
          children: [
            const SizedBox(height: 16),
            Center(
              child: SizedBox(
                width: 280,
                height: 280,
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, child) => CustomPaint(
                      painter: _PulsePainter(_pulse.value), child: child),
                  child: const Center(
                    child: IconCircle(Icons.directions_car_filled_rounded,
                        size: 84,
                        color: AppTheme.yellow,
                        iconColor: Colors.black),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            AppCard(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
              child: Column(
                children: [
                  RouteSummary(
                      pickup: _booking.pickup.value.name,
                      dropoff: _booking.dropoff.value?.name ?? ''),
                  const Divider(height: 18),
                  AmountRow(_booking.rideType.value.name,
                      Money.pkr(_booking.fare.total)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Raise your fare',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  Text('Captains answer faster to a better fare.',
                      style:
                          TextStyle(fontSize: 12.5, color: context.colors.sub)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (final by in const [20, 50, 100]) ...[
                        if (by != 20) const SizedBox(width: 8),
                        Expanded(
                          child: ChoicePill(
                              label: '+$by',
                              selected: false,
                              onTap: () => _booking.raiseFare(by)),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ));
  }
}

class _PulsePainter extends CustomPainter {
  final double t;

  const _PulsePainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      canvas.drawCircle(center, 42 + (size.width / 2 - 42) * p,
          Paint()..color = AppTheme.purple.withValues(alpha: 0.32 * (1 - p)));
    }
  }

  @override
  bool shouldRepaint(_PulsePainter old) => old.t != t;
}
