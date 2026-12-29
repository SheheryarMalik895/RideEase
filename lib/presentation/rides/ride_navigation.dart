import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../app/modules/booking/booking_controller.dart';
import '../../app/routes/app_routes.dart';

/// The screen that belongs to a step of the ride.
String rideRoute(RideStage stage) => switch (stage) {
      RideStage.planning => AppRoutes.searchLocation,
      RideStage.searching => AppRoutes.searchingDriver,
      RideStage.captainFound ||
      RideStage.captainArrived =>
        AppRoutes.driverFound,
      RideStage.onTrip => AppRoutes.liveRideMap,
      RideStage.arrived => AppRoutes.tripSummary,
    };

void resumeRide() =>
    Get.toNamed(rideRoute(Get.find<BookingController>().stage.value));

/// Replaces the current ride step, keeping only Home underneath, so "back"
/// never returns to a step that is already over.
void nextRideStep(String route, {Object? arguments}) {
  Get.offNamedUntil(route, (r) => r.settings.name == AppRoutes.home,
      arguments: arguments);
}

/// Wraps a ride screen and moves on as soon as the ride does, for example when
/// the captain starts the trip on their phone.
class RideStep extends StatefulWidget {
  final String route;
  final Widget child;

  const RideStep({super.key, required this.route, required this.child});

  @override
  State<RideStep> createState() => _RideStepState();
}

class _RideStepState extends State<RideStep> {
  late final Worker _stage;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _stage = ever(Get.find<BookingController>().stage, _follow);
  }

  void _follow(RideStage stage) {
    if (!mounted || _left) return;
    // The summary opens the receipt itself after payment.
    if (stage == RideStage.planning && widget.route == AppRoutes.tripSummary) {
      return;
    }
    if (rideRoute(stage) == widget.route) return;
    _left = true;
    if (stage == RideStage.planning) {
      Get.until((r) => r.settings.name == AppRoutes.home);
    } else {
      nextRideStep(rideRoute(stage));
    }
  }

  @override
  void dispose() {
    _stage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
