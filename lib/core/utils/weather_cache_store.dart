import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:weather_app/data/models/weather_model.dart';

/// Persists the last successful **home** weather snapshot so a cold start with
/// no network can still show real, last-known conditions instead of a dead-end
/// error. The snapshot is keyed by the home query (a stable, anchored
/// `"lat,lng"`), so a read only returns data that actually belongs to the
/// current home location.
///
/// This is a fallback, not a source of truth: a live fetch always wins and
/// overwrites the cache. There is deliberately no max-age gate — when the
/// network is down, day-old conditions beat no screen at all, and the app
/// refreshes the moment connectivity returns.
class WeatherCacheStore {
  WeatherCacheStore._();

  static const String _key = 'cached_home_weather';

  /// Stores [model] as the cached snapshot for [query]. Best-effort: a storage
  /// failure is swallowed (worst case there's simply no offline fallback).
  static Future<void> save(String query, WeatherModel model) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final envelope = json.encode({
        'query': query,
        'saved_at': DateTime.now().millisecondsSinceEpoch,
        'data': model.toJson(),
      });
      await prefs.setString(_key, envelope);
    } catch (_) {
      // Non-fatal.
    }
  }

  /// Returns the cached snapshot **only if** it was stored for [query];
  /// otherwise null (no cache, unreadable, or a different location).
  static Future<WeatherModel?> read(String query) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;

      final decoded = json.decode(raw);
      if (decoded is! Map) return null;
      if (decoded['query'] != query) return null;

      final data = decoded['data'];
      if (data is! Map) return null;
      final savedAt = decoded['saved_at'];
      return WeatherModel.fromJson(
        Map<String, dynamic>.from(data),
        // Marks the snapshot as cached so the UI can show its age.
        cachedAt: savedAt is int
            ? DateTime.fromMillisecondsSinceEpoch(savedAt)
            : null,
      );
    } catch (_) {
      return null;
    }
  }
}
