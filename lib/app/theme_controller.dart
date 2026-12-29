import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers light / dark / system and whether onboarding was seen.
class ThemeController extends GetxController {
  ThemeController(this._prefs);

  static const _themeKey = 'theme_mode';
  static const _onboardedKey = 'onboarding_done';

  final SharedPreferences _prefs;
  final mode = ThemeMode.system.obs;

  @override
  void onInit() {
    super.onInit();
    mode.value = ThemeMode.values.firstWhere(
      (m) => m.name == _prefs.getString(_themeKey),
      orElse: () => ThemeMode.system,
    );
  }

  void setMode(ThemeMode value) {
    mode.value = value;
    _prefs.setString(_themeKey, value.name);
  }

  bool get onboardingDone => _prefs.getBool(_onboardedKey) ?? false;
  void finishOnboarding() => _prefs.setBool(_onboardedKey, true);
}
