import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/core/utils/location_service.dart';
import 'package:weather_app/core/utils/weather_cache_store.dart';
import 'package:weather_app/data/models/city_suggestion.dart';
import 'package:weather_app/data/models/map_place.dart';
import 'package:weather_app/data/models/weather_model.dart';
import 'package:weather_app/data/repository/mapbox_geocoding_repository.dart';
import 'package:weather_app/data/repository/weather_repository.dart';

final weatherRepositoryProvider = Provider<WeatherRepository>((ref) {
  return WeatherRepository();
});

final mapboxGeocodingRepositoryProvider = Provider<MapboxGeocodingRepository>((
  ref,
) {
  return MapboxGeocodingRepository();
});

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

class WeatherViewModel extends AsyncNotifier<WeatherModel> {
  String? homeCity;

  // Stable, snapped "lat,lng" query for the user's home location. Resolved once
  // via GPS and anchored (see LocationService.resolveHomeQuery), so every fetch
  // for home hits the same coordinate and can't drift to a neighbouring place
  // name (e.g. "Kharak" flipping to "Kharakvasla" on the next GPS read).
  String? _homeQuery;

  // Full weather snapshot of the home location, so tapping Home can show it
  // instantly while a fresh copy loads in the background from [_homeQuery].
  WeatherModel? _homeWeather;

  /// The stable anchored query for the user's home location, or null until it
  /// has been resolved. The home screen's city pager uses it as page 0's key.
  String? get homeQuery => _homeQuery;

  /// Key of the city currently on screen (a city name, or a "lat,lng" query).
  /// Lets the home pager map the displayed weather back to a page index, so the
  /// pager stays in sync when the city is changed from elsewhere.
  String? currentQuery;

  // Monotonic token identifying the most recent fetch. A slow response only
  // applies if it's still the latest request, so rapid searches (e.g. "London"
  // then "Paris") can't have a late "London" overwrite "Paris".
  int _requestToken = 0;

  @override
  Future<WeatherModel> build() async {
    return _fetchInitialWeather();
  }

  Future<WeatherModel> _fetchInitialWeather() async {
    // Location and network errors propagate as typed AppExceptions so the UI can
    // show a specific, actionable state (e.g. enable location) instead of
    // silently falling back to a hard-coded city.
    final locationService = ref.read(locationServiceProvider);
    // A stable, jitter-tolerant home coordinate (anchored + snapped to ~1 km) so
    // the home location resolves to the same place name on every fetch instead
    // of flipping to a neighbour.
    final query = await locationService.resolveHomeQuery();
    try {
      final data = await _fetchWeather(query);
      _homeQuery = query;
      homeCity = data.cityName;
      _homeWeather = data;
      currentQuery = query;
      // Persist the fresh snapshot so a later offline cold start can fall back
      // to it (below) instead of showing an error.
      unawaited(WeatherCacheStore.save(query, data));
      return data;
    } catch (e) {
      // Offline or the service failed: fall back to the last cached snapshot for
      // this home location so the app still opens with real, last-known
      // conditions. Only when there's nothing cached does the error propagate.
      final cached = await WeatherCacheStore.read(query);
      if (cached != null) {
        _homeQuery = query;
        homeCity = cached.cityName;
        _homeWeather = cached;
        currentQuery = query;
        return cached;
      }
      rethrow;
    }
  }

  /// Adopts an already-loaded city as the current one, without re-fetching.
  /// The home pager keeps each page's weather cached (see
  /// [savedCityWeatherProvider]), so a swipe can switch the whole screen —
  /// background scene, forecast and details — with no extra network call.
  ///
  /// Bumps the request token so a fetch still in flight can't land afterwards
  /// and overwrite the city the user just swiped to.
  void showCity(String query, WeatherModel weather) {
    _requestToken++;
    currentQuery = query;
    if (query == _homeQuery) _homeWeather = weather;
    state = AsyncValue.data(weather);
  }

  Future<WeatherModel> _fetchWeather(String query) async {
    final repository = ref.read(weatherRepositoryProvider);
    return await repository.getWeatherForCity(query);
  }

  /// Loads weather for a searched city. On success the state updates to the new
  /// city and this returns `null`; on failure it returns the typed error
  /// **without** discarding the currently displayed weather (so a bad search
  /// doesn't blank out the home screen). The caller decides how to surface it.
  Future<AppException?> fetchWeatherForCity(String query) async {
    final token = ++_requestToken;
    try {
      final data = await _fetchWeather(query);
      // Drop the result if a newer request superseded this one mid-flight.
      if (token != _requestToken) return null;
      currentQuery = query;
      state = AsyncValue.data(data);
      return null;
    } catch (e) {
      // A superseded request's failure shouldn't surface to the user either.
      if (token != _requestToken) return null;
      return asAppException(e);
    }
  }

  /// Returns to the user's original location. The home coordinate is anchored
  /// and snapped (see [LocationService.resolveHomeQuery]) so it stays fixed to
  /// the same place even as GPS jitters — no drifting to a neighbouring name.
  ///
  /// If a cached snapshot exists it is shown instantly (no spinner), then quietly
  /// refreshed in the background from that stable coordinate. Only when the home
  /// location was never resolved (the initial load failed) does it fetch
  /// synchronously, preserving the weather already on screen on failure and
  /// returning the typed error for the caller to surface.
  Future<AppException?> fetchWeatherForCurrentLocation() async {
    // Fast path: show the cached home snapshot immediately, then silently refresh
    // it from the stable anchored coordinate. Bump the token so any in-flight
    // search can't overwrite the home data a moment later.
    if (_homeWeather != null && _homeQuery != null) {
      final token = ++_requestToken;
      currentQuery = _homeQuery;
      state = AsyncValue.data(_homeWeather!);
      unawaited(_refreshHome(token));
      return null;
    }

    // No cached home yet (the initial GPS/weather load failed): take a token so a
    // newer request (e.g. a city search started while this is in flight)
    // supersedes this one instead of clobbering it on return.
    final token = ++_requestToken;
    final previous = state;
    state = const AsyncValue.loading();
    try {
      final data = await _fetchInitialWeather();
      if (token != _requestToken) return null;
      state = AsyncValue.data(data);
      return null;
    } catch (e) {
      if (token != _requestToken) return null;
      final failure = asAppException(e);
      if (previous is AsyncData<WeatherModel>) {
        state = previous; // keep the weather that was already displayed
      } else {
        state = AsyncValue.error(failure, StackTrace.current);
      }
      return failure;
    }
  }

  /// Silently refreshes the cached home weather from the stable anchored
  /// coordinate. A failure (e.g. offline) is swallowed so the already-shown
  /// cached snapshot stays put; the update only applies if it's still the latest
  /// request.
  Future<void> _refreshHome(int token) async {
    try {
      final data = await _fetchWeather(_homeQuery!);
      if (token != _requestToken) return;
      _homeWeather = data;
      homeCity = data.cityName;
      currentQuery = _homeQuery;
      unawaited(WeatherCacheStore.save(_homeQuery!, data));
      state = AsyncValue.data(data);
    } catch (_) {
      // Non-fatal: keep showing the cached home snapshot.
    }
  }

  /// Pull-to-refresh for whatever city is currently displayed, re-fetched with
  /// the same query that loaded it ([currentQuery]) — never by its display
  /// name, which could resolve to a different place with the same name (and
  /// would no longer match the city's saved key). The home city refreshes via
  /// its stable anchored coordinate.
  Future<AppException?> refreshCurrent() async {
    final String? query = currentQuery ?? state.asData?.value.cityName;
    if (query == null || query.isEmpty) return null;

    if (query == _homeQuery) {
      final token = ++_requestToken;
      try {
        final data = await _fetchWeather(query);
        if (token != _requestToken) return null;
        _homeWeather = data;
        homeCity = data.cityName;
        currentQuery = query;
        unawaited(WeatherCacheStore.save(query, data));
        state = AsyncValue.data(data);
        return null;
      } catch (e) {
        if (token != _requestToken) return null;
        return asAppException(e);
      }
    }

    return fetchWeatherForCity(query);
  }
}

final weatherViewModelProvider =
    AsyncNotifierProvider<WeatherViewModel, WeatherModel>(() {
      return WeatherViewModel();
    });

/// Live weather for one saved city (keyed by its stored name), fetched
/// independently of the main weather state so the saved-cities cards can show
/// per-city temperatures without touching what the home screen displays.
///
/// A successful result is kept cached for a short window, so re-opening the
/// saved-cities list (or swiping back to a city in the home pager) is instant
/// instead of re-fetching. The cache self-expires, so it still refreshes later;
/// a failed fetch is not cached, so a retry re-runs immediately.
final savedCityWeatherProvider = FutureProvider.autoDispose
    .family<WeatherModel, String>((ref, city) async {
      final weather = await ref
          .read(weatherRepositoryProvider)
          .getWeatherForCity(city);
      final link = ref.keepAlive();
      final timer = Timer(const Duration(minutes: 10), link.close);
      ref.onDispose(timer.cancel);
      return weather;
    });

/// Autocomplete suggestions for a partial search [query]. autoDispose so each
/// settled query's results are dropped once the field moves on.
final citySearchProvider = FutureProvider.autoDispose
    .family<List<CitySuggestion>, String>((ref, query) {
      return ref.watch(weatherRepositoryProvider).searchCities(query);
    });

/// Forward-geocoding results for the map picker's "search an area" field.
/// autoDispose so each settled query's results are dropped as the field moves
/// on, mirroring [citySearchProvider].
final mapSearchProvider = FutureProvider.autoDispose
    .family<List<MapPlace>, String>((ref, query) {
      return ref.watch(mapboxGeocodingRepositoryProvider).search(query);
    });
