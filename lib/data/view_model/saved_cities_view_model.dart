import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedCitiesViewModel extends Notifier<List<String>> {
  static const _key = 'saved_cities';

  // The initial disk load runs asynchronously while [build] returns the empty
  // list synchronously. Mutations await this before touching [state] so a
  // late-resolving load can never clobber a city the user added in the gap
  // (which previously wiped the persisted list — a lost-update data loss).
  Future<void>? _initialLoad;

  @override
  List<String> build() {
    _initialLoad = _loadCities();
    return [];
  }

  Future<void> _loadCities() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getStringList(_key) ?? [];
  }

  Future<void> addCity(String city) async {
    final formattedCity = city.trim();
    if (formattedCity.isEmpty) return;

    // Ensure the persisted list has finished loading into [state] first.
    await _initialLoad;

    if (state.any((c) => c.toLowerCase() == formattedCity.toLowerCase())) {
      return;
    }

    final previous = state;
    final newState = [...state, formattedCity];
    state = newState;
    await _persist(newState, rollbackTo: previous);
  }

  Future<void> removeCity(String city) async {
    await _initialLoad;

    final previous = state;
    final newState = state.where((c) => c != city).toList();
    if (newState.length == previous.length) return;

    state = newState;
    await _persist(newState, rollbackTo: previous);
  }

  // Persists the list, reverting the in-memory state if the write fails so the
  // UI never diverges from disk.
  Future<void> _persist(
    List<String> cities, {
    required List<String> rollbackTo,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, cities);
    } catch (_) {
      state = rollbackTo;
    }
  }
}

final savedCitiesProvider =
    NotifierProvider<SavedCitiesViewModel, List<String>>(() {
      return SavedCitiesViewModel();
    });
