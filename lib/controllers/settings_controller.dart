import 'package:get/get.dart';

/// Minimal stub for SettingsController so any lingering imports compile.
/// Real settings control is intentionally removed; ThemeController and
/// global FABs provide the requested behavior (theme toggle, font increase).
class SettingsController extends GetxController {
  final RxBool isDirty = false.obs;
}
