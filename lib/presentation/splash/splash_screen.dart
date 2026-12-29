import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/modules/auth/auth_controller.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme_controller.dart';
import '../../core/widgets/brand_logo.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1200), _next);
  }

  void _next() {
    if (Get.find<AuthController>().isSignedIn) {
      Get.offAllNamed(AppRoutes.home);
    } else if (Get.find<ThemeController>().onboardingDone) {
      Get.offAllNamed(AppRoutes.login);
    } else {
      Get.offAllNamed(AppRoutes.onboarding);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (_, t, child) => Opacity(
              opacity: t,
              child: Transform.scale(scale: 0.9 + 0.1 * t, child: child)),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BrandLogo(size: 108),
              SizedBox(height: 20),
              Text('RideEase',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}
