import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers whether the first-time tutorial has been seen on this phone.
class OnboardingStore {
  OnboardingStore._();

  static const _key = 'onboarding_done';

  /// True once the tutorial was finished or skipped.
  static bool done = false;

  /// Reads the saved value. Call once at startup.
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      done = prefs.getBool(_key) ?? false;
    } catch (e) {
      debugPrint('Could not read the tutorial setting: $e');
    }
  }

  static Future<void> markDone() async {
    done = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, true);
    } catch (e) {
      debugPrint('Could not save the tutorial setting: $e');
    }
  }
}