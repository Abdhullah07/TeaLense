import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tealense/theme/app_colors.dart';

/// Switches the whole app between light and dark mode, and remembers the
/// choice so it is still there the next time the app is opened.
class ThemeController extends ChangeNotifier {
  ThemeController._();

  static final ThemeController instance = ThemeController._();

  static const _prefKey = 'dark_mode';

  bool get isDark => AppColors.dark;

  /// Reads the saved choice. Call once at startup, before the app is shown.
  /// If nothing was saved yet, the app starts in light mode.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      AppColors.dark = prefs.getBool(_prefKey) ?? false;
    } catch (e) {
      debugPrint('Could not read the saved theme: $e');
    }
  }

  void toggle() {
    AppColors.dark = !AppColors.dark;
    notifyListeners();
    _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, AppColors.dark);
    } catch (e) {
      debugPrint('Could not save the theme: $e');
    }
  }
}