import 'package:shared_preferences/shared_preferences.dart';

/// Persists whether the first-run onboarding has been completed, so it is shown
/// exactly once. Reads default to `false` (not seen) if storage is unavailable.
class OnboardingPrefs {
  OnboardingPrefs._();

  static const String _key = 'onboarding_seen';

  static Future<bool> hasSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_key) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> markSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, true);
    } catch (_) {
      // Non-fatal: the worst case is onboarding shows again next launch.
    }
  }
}
