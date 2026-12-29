import 'package:get/get.dart';
import 'promo_code_controller.dart';
import 'wallet_controller.dart';

class PromoCodeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<WalletController>(() => WalletController());
    Get.lazyPut<PromoCodeController>(() => PromoCodeController());
  }
}
