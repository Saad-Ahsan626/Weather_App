import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedCitiesViewModel extends Notifier<List<String>> {
  static const _key = 'saved_cities';

  @override
  List<String> build() {
    _loadCities();
    return [];
  }

  Future<void> _loadCities() async {
    final prefs = await SharedPreferences.getInstance();
    final cities = prefs.getStringList(_key) ?? [];
    state = cities;
  }

  Future<void> addCity(String city) async {
    final formattedCity = city.trim();
    if (formattedCity.isEmpty) return;

    if (state.any((c) => c.toLowerCase() == formattedCity.toLowerCase())) {
      return;
    }

    final newState = [...state, formattedCity];
    state = newState;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, newState);
  }

  Future<void> removeCity(String city) async {
    final newState = state.where((c) => c != city).toList();
    state = newState;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, newState);
  }
}

final savedCitiesProvider =
    NotifierProvider<SavedCitiesViewModel, List<String>>(() {
      return SavedCitiesViewModel();
    });
