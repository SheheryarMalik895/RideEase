import 'package:get/get.dart';
import 'package:flutter/material.dart';
import '../../app/routes/app_routes.dart';

class OnboardingController extends GetxController {
  final PageController pageController = PageController();
  var currentPage = 0.obs;

  void nextPage() {
    if (currentPage.value == 0) {
      pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    } else {
      Get.offNamed(AppRoutes.login);
    }
  }

  void onPageChanged(int index) {
    currentPage.value = index;
  }

  Future<bool> handleWillPop(BuildContext context) async {
    if (currentPage.value == 1) {
      pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
      return false;
    } else {
      // Go back to SplashScreen
      Get.offAllNamed(AppRoutes.splash);
      return false;
    }
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
