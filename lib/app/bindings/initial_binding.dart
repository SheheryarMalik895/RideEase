import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../presentation/home/controllers/home_controller.dart';
import '../../presentation/wallet/controllers/card_controller.dart';
import '../../presentation/wallet/controllers/wallet_controller.dart';
import '../modules/auth/auth_controller.dart';
import '../modules/booking/booking_controller.dart';
import '../modules/captain/captain_controller.dart';
import '../modules/profile/profile_controller.dart';
import '../../core/services/maps_api.dart';
import '../location_controller.dart';
import '../theme_controller.dart';

/// App-wide controllers. They live as long as the app, so an ongoing ride or
/// the wallet stream survives moving between screens.
void registerControllers(SharedPreferences prefs) {
  Get.put(ThemeController(prefs), permanent: true);
  Get.put(MapsApi(), permanent: true);
  Get.put(LocationController(), permanent: true);
  Get.put(AuthController(), permanent: true);
  Get.put(HomeController(), permanent: true);
  Get.put(WalletController(), permanent: true);
  Get.put(ProfileController(), permanent: true);
  Get.put(CardController(), permanent: true);
  Get.put(BookingController(), permanent: true);
  Get.put(CaptainController(), permanent: true);
}
