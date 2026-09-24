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
/// overwrites the cache.
///
/// A snapshot is only served for [maxAge]. WeatherAPI's free plan allows
/// current conditions to be cached for at most 60 minutes (forecast data for
/// 24 hours), and the snapshot leads with current conditions — so it expires
/// on the shorter limit. Past that the app fetches fresh data, or shows its
/// offline error if there is no network.
class WeatherCacheStore {
  WeatherCacheStore._();

  static const String _key = 'cached_home_weather';

  /// How long a saved snapshot may still be shown (WeatherAPI free-plan
  /// caching limit for current conditions).
  static const Duration maxAge = Duration(minutes: 60);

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

  /// Returns the cached snapshot **only if** it was stored for [query] and is
  /// younger than [maxAge]; otherwise null (no cache, unreadable, a different
  /// location, or expired — an expired entry is dropped on the way out).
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
      // Undated entries predate the timestamp and can't be aged — drop them.
      if (savedAt is! int) {
        await prefs.remove(_key);
        return null;
      }
      final cachedAt = DateTime.fromMillisecondsSinceEpoch(savedAt);
      if (DateTime.now().difference(cachedAt) > maxAge) {
        await prefs.remove(_key);
        return null;
      }

      return WeatherModel.fromJson(
        Map<String, dynamic>.from(data),
        // Marks the snapshot as cached so the UI can show its age.
        cachedAt: cachedAt,
      );
    } catch (_) {
      return null;
    }
  }
}
