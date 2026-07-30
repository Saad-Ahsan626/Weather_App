import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/core/utils/temperature.dart';

/// Holds the user's preferred temperature unit and persists it across launches.
class TempUnitViewModel extends Notifier<TempUnit> {
  static const _key = 'temp_unit';

  // Set once the user explicitly picks a unit, so a slow initial disk load
  // can't land afterwards and revert their choice.
  bool _userChanged = false;

  @override
  TempUnit build() {
    _load();
    return TempUnit.celsius;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // If the user toggled while this load was in flight, keep their choice.
      if (_userChanged) return;
      final stored = prefs.getString(_key);
      if (stored == TempUnit.fahrenheit.name) {
        state = TempUnit.fahrenheit;
      } else if (stored == TempUnit.celsius.name) {
        state = TempUnit.celsius;
      }
    } catch (_) {
      // Preference unreadable — keep the default (Celsius) rather than throwing
      // an unobserved async error from this fire-and-forget load.
    }
  }

  Future<void> setUnit(TempUnit unit) async {
    _userChanged = true;
    if (state == unit) return;
    state = unit;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, unit.name);
    } catch (_) {
      // Best-effort persistence; the in-memory choice still applies this session.
    }
  }

  Future<void> toggle() => setUnit(
    state == TempUnit.celsius ? TempUnit.fahrenheit : TempUnit.celsius,
  );
}

final tempUnitProvider = NotifierProvider<TempUnitViewModel, TempUnit>(
  TempUnitViewModel.new,
);
