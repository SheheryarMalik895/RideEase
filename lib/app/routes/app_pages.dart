import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../presentation/auth/forgot_password_screen.dart';
import '../../presentation/auth/login_screen.dart';
import '../../presentation/auth/signup_screen.dart';
import '../../presentation/captain/captain_screen.dart';
import '../../presentation/home/home_map.dart';
import '../../presentation/home/main_shell.dart';
import '../../presentation/home/ride_type_selection.dart';
import '../../presentation/home/search_location.dart';
import '../../presentation/onboarding/onboarding_screen.dart';
import '../../presentation/rides/driver_found.dart';
import '../../presentation/rides/fare_estimate.dart';
import '../../presentation/rides/live_ride_map.dart';
import '../../presentation/rides/payment_method_selection.dart';
import '../../presentation/rides/payment_success.dart';
import '../../presentation/rides/ride_navigation.dart';
import '../../presentation/rides/searching_driver.dart';
import '../../presentation/rides/trip_summary.dart';
import '../../presentation/splash/splash_screen.dart';
import '../../presentation/wallet/add_money.dart';
import '../../presentation/wallet/card_management.dart';
import '../../presentation/wallet/promo_code.dart';
import '../../presentation/wallet/transaction_history.dart';
import '../modules/auth/auth_controller.dart';
import '../modules/booking/booking_controller.dart';
import 'app_routes.dart';

/// Sends signed-out visitors to the login page.
class SignedInOnly extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) =>
      Get.find<AuthController>().isSignedIn
          ? null
          : const RouteSettings(name: AppRoutes.login);
}

/// Ride screens make no sense without a destination, for example after a
/// browser refresh.
class NeedsDestination extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) =>
      Get.find<BookingController>().dropoff.value != null
          ? null
          : const RouteSettings(name: AppRoutes.home);
}

class AppPages {
  AppPages._();

  static GetPage<dynamic> _private(String name, Widget Function() page) =>
      GetPage(name: name, page: page, middlewares: [SignedInOnly()]);

  static GetPage<dynamic> _ride(String name, Widget Function() page) => GetPage(
      name: name,
      page: page,
      middlewares: [SignedInOnly(), NeedsDestination()]);

  /// Screens of a running ride: they change by themselves with the ride.
  static GetPage<dynamic> _step(String name, Widget page) =>
      _ride(name, () => RideStep(route: name, child: page));

  static final List<GetPage<dynamic>> pages = [
    GetPage(name: AppRoutes.splash, page: () => const SplashScreen()),
    GetPage(name: AppRoutes.onboarding, page: () => const OnboardingScreen()),
    GetPage(name: AppRoutes.login, page: () => const LoginScreen()),
    GetPage(name: AppRoutes.signup, page: () => const SignupScreen()),
    GetPage(
        name: AppRoutes.forgotPassword,
        page: () => const ForgotPasswordScreen()),
    _private(AppRoutes.home, () => const MainShell()),
    _private(AppRoutes.nearbyMap, () => const NearbyMapScreen()),
    _private(AppRoutes.searchLocation, () => const SearchLocationScreen()),
    _ride(AppRoutes.rideTypeSelection, () => const RideTypeSelectionScreen()),
    _ride(AppRoutes.fareEstimate, () => const FareEstimateScreen()),
    _step(AppRoutes.searchingDriver, const SearchingDriverScreen()),
    _step(AppRoutes.driverFound, const DriverFoundScreen()),
    _step(AppRoutes.liveRideMap, const LiveRideMapScreen()),
    _step(AppRoutes.tripSummary, const TripSummaryScreen()),
    _private(AppRoutes.captain, () => const CaptainScreen()),
    _private(AppRoutes.paymentMethod, () => const PaymentMethodScreen()),
    _private(AppRoutes.paymentSuccess, () => const PaymentSuccessScreen()),
    _private(AppRoutes.addMoney, () => const AddMoneyScreen()),
    _private(
        AppRoutes.transactionHistory, () => const TransactionHistoryScreen()),
    _private(AppRoutes.promoCode, () => const PromoCodeScreen()),
    _private(AppRoutes.cardManagement, () => const CardManagementScreen()),
  ];
}
