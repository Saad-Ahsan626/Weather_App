import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/core/utils/temperature.dart';

/// Holds the user's preferred temperature unit and persists it across launches.
class TempUnitViewModel extends Notifier<TempUnit> {
  static const _key = 'temp_unit';

  @override
  TempUnit build() {
    _load();
    return TempUnit.celsius;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_key);
    if (stored == TempUnit.fahrenheit.name) {
      state = TempUnit.fahrenheit;
    } else if (stored == TempUnit.celsius.name) {
      state = TempUnit.celsius;
    }
  }

  Future<void> setUnit(TempUnit unit) async {
    if (state == unit) return;
    state = unit;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, unit.name);
  }

  Future<void> toggle() => setUnit(
    state == TempUnit.celsius ? TempUnit.fahrenheit : TempUnit.celsius,
  );
}

final tempUnitProvider = NotifierProvider<TempUnitViewModel, TempUnit>(
  TempUnitViewModel.new,
);
