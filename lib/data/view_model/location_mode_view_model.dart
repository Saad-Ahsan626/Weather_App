import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where the app gets the place it shows on startup.
///
/// This exists so the weather provider never has to guess: reading it must
/// never start a GPS lookup behind the user's back. A user who declines
/// location picks a city by hand instead, and that choice sticks.
sealed class LocationMode {
  const LocationMode();
}

/// Use the device's location — the default.
class AutoLocation extends LocationMode {
  const AutoLocation();
}

/// The user declined location and is choosing a city; none picked yet. The
/// weather provider stays idle in this state rather than touching GPS.
class ManualPending extends LocationMode {
  const ManualPending();
}

/// The city the user picked by hand, used in place of a device location.
class ManualCity extends LocationMode {
  final String query;

  const ManualCity(this.query);

  @override
  bool operator ==(Object other) => other is ManualCity && other.query == query;

  @override
  int get hashCode => query.hashCode;
}

/// Key under which a hand-picked city is remembered between launches.
const String manualCityPrefsKey = 'manual_city';

/// The mode restored from storage before the app starts (see `main.dart`).
///
/// It is injected rather than loaded here because loading it asynchronously
/// would race the first read of the weather provider — and losing that race is
/// exactly what fires an unwanted location prompt.
final initialLocationModeProvider = Provider<LocationMode>(
  (ref) => const AutoLocation(),
);

class LocationModeNotifier extends Notifier<LocationMode> {
  @override
  LocationMode build() => ref.read(initialLocationModeProvider);

  /// The user declined location: hold all GPS work until a city is chosen.
  void chooseManually() {
    state = const ManualPending();
    _persist(null);
  }

  /// Adopt a hand-picked city as the startup location.
  void useCity(String query) {
    state = ManualCity(query);
    _persist(query);
  }

  /// Location is available again — go back to the device's own position.
  void useDeviceLocation() {
    if (state is AutoLocation) return;
    state = const AutoLocation();
    _persist(null);
  }

  Future<void> _persist(String? city) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (city == null) {
        await prefs.remove(manualCityPrefsKey);
      } else {
        await prefs.setString(manualCityPrefsKey, city);
      }
    } catch (_) {
      // Non-fatal: the choice still holds for this session.
    }
  }
}

final locationModeProvider =
    NotifierProvider<LocationModeNotifier, LocationMode>(
      LocationModeNotifier.new,
    );
