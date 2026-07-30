import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SavedCitiesViewModel extends Notifier<List<String>> {
  static const _key = 'saved_cities';

  // The initial disk load runs asynchronously while [build] returns the empty
  // list synchronously. Mutations wait for it (and for each other) before
  // touching storage — see [_enqueue].
  Future<void>? _initialLoad;

  // Mutations are chained onto this future so add/remove can never interleave
  // (which previously let one write clobber another, or a rollback restore a
  // stale snapshot). Each runs to completion before the next begins.
  Future<void> _queue = Future.value();

  @override
  List<String> build() {
    _initialLoad = _loadCities();
    return [];
  }

  Future<void> _loadCities() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = prefs.getStringList(_key) ?? [];
    } catch (_) {
      // A storage hiccup mustn't leave [_initialLoad] rejected — every mutation
      // awaits it (see [_enqueue]), so a rejection would wedge all future
      // add/remove/reorder for the session. Start empty instead.
      state = [];
    }
  }

  Future<void> addCity(String city) {
    return _enqueue(() async {
      final formatted = city.trim();
      if (formatted.isEmpty) return;
      if (state.any((c) => c.toLowerCase() == formatted.toLowerCase())) return;
      await _persist([...state, formatted]);
    });
  }

  /// Re-adds [city] at [index], used to undo a swipe-to-delete so the restored
  /// city lands back in its original slot rather than at the end of the list.
  Future<void> insertCity(String city, int index) {
    return _enqueue(() async {
      final formatted = city.trim();
      if (formatted.isEmpty) return;
      if (state.any((c) => c.toLowerCase() == formatted.toLowerCase())) return;
      final next = [...state];
      next.insert(index.clamp(0, next.length), formatted);
      await _persist(next);
    });
  }

  Future<void> removeCity(String city) {
    return _enqueue(() async {
      final next = state
          .where((c) => c.toLowerCase() != city.toLowerCase())
          .toList();
      if (next.length == state.length) return; // nothing matched
      await _persist(next);
    });
  }

  /// Moves the city at [oldIndex] to [newIndex] and persists the new order.
  /// Indices follow `ReorderableListView.onReorder` semantics, where [newIndex]
  /// is the slot *before* the moved item is removed.
  Future<void> reorder(int oldIndex, int newIndex) {
    return _enqueue(() async {
      final next = [...state];
      if (oldIndex < 0 || oldIndex >= next.length) return;
      var target = newIndex > oldIndex ? newIndex - 1 : newIndex;
      target = target.clamp(0, next.length - 1);
      if (target == oldIndex) return;
      final item = next.removeAt(oldIndex);
      next.insert(target, item);
      await _persist(next);
    });
  }

  /// Runs [action] after the initial load and any earlier mutation have
  /// finished, keeping the chain alive even if an action throws.
  Future<void> _enqueue(Future<void> Function() action) {
    final run = _queue.then((_) async {
      await _initialLoad;
      await action();
    });
    _queue = run.catchError((_) {});
    return run;
  }

  /// Writes [next] to disk, then reflects it in [state]. If the write fails,
  /// re-reads disk so in-memory state never diverges from what's persisted.
  Future<void> _persist(List<String> next) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, next);
      state = next;
    } catch (_) {
      try {
        final prefs = await SharedPreferences.getInstance();
        state = prefs.getStringList(_key) ?? state;
      } catch (_) {
        // Storage unreachable entirely — leave state as-is.
      }
    }
  }
}

final savedCitiesProvider =
    NotifierProvider<SavedCitiesViewModel, List<String>>(() {
      return SavedCitiesViewModel();
    });
