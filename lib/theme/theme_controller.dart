import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'app_theme.dart';

class ThemeController extends GetxController {
  final _box = GetStorage();
  final _key = 'isDarkMode';
  bool _hasSavedPreference = false;

  // Reactive variable
  RxBool isDarkMode = false.obs;

  ThemeMode get theme => _hasSavedPreference
      ? (isDarkMode.value ? ThemeMode.dark : ThemeMode.light)
      : ThemeMode.system;
  RxDouble textScale = 1.0.obs;
  RxBool highContrast = false.obs;
  RxBool reduceMotion = false.obs;
  RxString fontFamily = ''.obs;

  @override
  void onInit() {
    super.onInit();
    // If user previously selected a theme, use it; otherwise follow system
    final saved = _box.read(_key);
    if (saved == null) {
      // No explicit user preference: follow system
      _hasSavedPreference = false;
      final brightness =
          WidgetsBinding.instance.platformDispatcher.platformBrightness;
      isDarkMode.value = brightness == Brightness.dark;
    } else {
      _hasSavedPreference = true;
      isDarkMode.value = saved as bool;
      Get.changeThemeMode(isDarkMode.value ? ThemeMode.dark : ThemeMode.light);
    }
  }

  void _saveThemeToBox(bool isDark) => _box.write(_key, isDark);

  void toggleTheme() {
    isDarkMode.value = !isDarkMode.value;
    Get.changeThemeMode(isDarkMode.value ? ThemeMode.dark : ThemeMode.light);
    // Persist explicit user preference (toggle means user set choice)
    _saveThemeToBox(isDarkMode.value);
  }

  void updateTextScale(double scale) {
    textScale.value = scale;
  }

  ThemeData get lightTheme => AppTheme.lightTheme;
  ThemeData get darkTheme => AppTheme.darkTheme;
}
