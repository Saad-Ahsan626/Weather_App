import 'package:shared_preferences/shared_preferences.dart';

/// Persists how many times the user has turned down the system location prompt.
///
/// The OS only shows that prompt a couple of times and then silently stops, but
/// it doesn't reliably keep reporting the "permanently denied" state — and a
/// counter held only in widget state resets on every app restart. Storing it
/// makes the rule deterministic: after [maxPrompts] denials the app stops
/// asking and sends the user to its settings page instead, where access can
/// still be granted.
class LocationPermissionPrefs {
  LocationPermissionPrefs._();

  static const String _key = 'location_denied_count';

  /// How many times we ask before falling back to the settings page.
  static const int maxPrompts = 2;

  /// Reads the stored denial count, defaulting to 0 if storage is unavailable.
  static Future<int> deniedCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_key) ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> setDeniedCount(int count) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_key, count);
    } catch (_) {
      // Non-fatal: the in-memory count still drives the current session.
    }
  }

  /// Clears the count once access is granted, so a later revoke starts fresh.
  static Future<void> reset() => setDeniedCount(0);
}
