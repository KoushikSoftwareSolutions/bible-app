import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class ThemeController extends GetxController {
  final storage = GetStorage();

  // persisted keys
  final String _kThemeMode = 'theme_mode';
  final String _kTextScale = 'text_scale';
  final String _kHighContrast = 'high_contrast';
  final String _kReduceMotion = 'reduce_motion';
  final String _kFontFamily = 'font_family';

  // reactive values
  Rx<ThemeMode> themeMode = ThemeMode.system.obs;
  // allowed discrete text scale options used by the UI (dropdown)
  static const List<double> allowedTextScales = <double>[
    0.8,
    0.9,
    1.0,
    1.1,
    1.2,
    1.4,
    1.6
  ];

  RxDouble textScale = 1.0.obs; // 1.0 = normal; higher for larger text
  RxBool highContrast = false.obs;
  RxBool reduceMotion = false.obs;
  RxString fontFamily = ''.obs; // empty = system default

  @override
  void onInit() {
    super.onInit();
    // load saved state
    _loadFromStorage();
  }

  void _loadFromStorage() {
    // ThemeMode
    final tm = storage.read(_kThemeMode);
    if (tm != null) {
      themeMode.value = ThemeMode.values[tm as int];
    }

    final ts = storage.read(_kTextScale);
    if (ts != null) {
      // stored value might have slight floating point differences; snap to nearest allowed option
      final read = ts is int ? ts.toDouble() : ts as double;
      double nearest = allowedTextScales.first;
      double bestDiff = (nearest - read).abs();
      for (final s in allowedTextScales) {
        final d = (s - read).abs();
        if (d < bestDiff) {
          bestDiff = d;
          nearest = s;
        }
      }
      textScale.value = nearest;
    }

    final hc = storage.read(_kHighContrast);
    if (hc != null) highContrast.value = hc as bool;

    final rm = storage.read(_kReduceMotion);
    if (rm != null) reduceMotion.value = rm as bool;
    final ff = storage.read(_kFontFamily) as String?;
    if (ff != null) fontFamily.value = ff;
  }

  void _saveToStorage() {
    storage.write(_kThemeMode, themeMode.value.index);
    storage.write(_kTextScale, textScale.value);
    storage.write(_kHighContrast, highContrast.value);
    storage.write(_kReduceMotion, reduceMotion.value);
    storage.write(_kFontFamily, fontFamily.value);
  }

  // THEME and CONTRAST THEMES
  ThemeData get lightTheme {
    final base = ThemeData.light();
    if (highContrast.value) {
      return base.copyWith(
        colorScheme: ColorScheme.highContrastLight(),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
              elevation: 0, textStyle: TextStyle(fontSize: 16)),
        ),
        textTheme: _withFont(base.textTheme
            .apply(fontSizeFactor: 1.0)), // use MediaQuery text scale
      );
    }
    return base.copyWith(
      primaryColor: Colors.blue,
      appBarTheme: AppBarTheme(elevation: 1),
      textTheme: _withFont(base.textTheme),
    );
  }

  ThemeData get darkTheme {
    final base = ThemeData.dark();
    if (highContrast.value) {
      return base.copyWith(
        colorScheme: ColorScheme.highContrastDark(),
        textTheme: _withFont(base.textTheme.apply(fontSizeFactor: 1.0)),
      );
    }
    return base.copyWith(
      primaryColor: Colors.deepPurple,
      appBarTheme: AppBarTheme(elevation: 1),
      textTheme: _withFont(base.textTheme),
    );
  }

  TextTheme _withFont(TextTheme t) {
    if (fontFamily.value.isEmpty) return t;
    final f = fontFamily.value;
    return t.copyWith(
      displayLarge: t.displayLarge?.copyWith(fontFamily: f),
      displayMedium: t.displayMedium?.copyWith(fontFamily: f),
      displaySmall: t.displaySmall?.copyWith(fontFamily: f),
      headlineLarge: t.headlineLarge?.copyWith(fontFamily: f),
      headlineMedium: t.headlineMedium?.copyWith(fontFamily: f),
      headlineSmall: t.headlineSmall?.copyWith(fontFamily: f),
      titleLarge: t.titleLarge?.copyWith(fontFamily: f),
      titleMedium: t.titleMedium?.copyWith(fontFamily: f),
      titleSmall: t.titleSmall?.copyWith(fontFamily: f),
      bodyLarge: t.bodyLarge?.copyWith(fontFamily: f),
      bodyMedium: t.bodyMedium?.copyWith(fontFamily: f),
      bodySmall: t.bodySmall?.copyWith(fontFamily: f),
      labelLarge: t.labelLarge?.copyWith(fontFamily: f),
      labelMedium: t.labelMedium?.copyWith(fontFamily: f),
      labelSmall: t.labelSmall?.copyWith(fontFamily: f),
    );
  }

  // Actions
  void toggleThemeMode() {
    if (themeMode.value == ThemeMode.light)
      themeMode.value = ThemeMode.dark;
    else if (themeMode.value == ThemeMode.dark)
      themeMode.value = ThemeMode.system;
    else
      themeMode.value = ThemeMode.light;
    _saveToStorage();
  }

  void setThemeMode(ThemeMode mode) {
    themeMode.value = mode;
    _saveToStorage();
  }

  void setTextScale(double scale) {
    // clamp but also snap to the nearest allowed discrete option so
    // DropdownButton's value always matches one of the items exactly.
    final clamped = scale.clamp(0.8, 2.0);
    double nearest = allowedTextScales.first;
    double bestDiff = (nearest - clamped).abs();
    for (final s in allowedTextScales) {
      final d = (s - clamped).abs();
      if (d < bestDiff) {
        bestDiff = d;
        nearest = s;
      }
    }
    textScale.value = nearest;
    _saveToStorage();
  }

  void increaseTextScale() => setTextScale((textScale.value + 0.1));
  void decreaseTextScale() => setTextScale((textScale.value - 0.1));

  void toggleHighContrast() {
    highContrast.value = !highContrast.value;
    _saveToStorage();
  }

  void setReduceMotion(bool v) {
    reduceMotion.value = v;
    _saveToStorage();
  }

  void setFontFamily(String fam) {
    fontFamily.value = fam;
    _saveToStorage();
  }
}
