import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/error/crash_reporter.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_theme.dart';
import 'package:weather_app/core/utils/app_flow.dart';
import 'package:weather_app/core/utils/map_tile_cache.dart';
import 'package:weather_app/core/utils/routes.dart';
import 'package:weather_app/data/view_model/location_mode_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  // Replace the framework's default red/grey error box with a calm, on-brand
  // fallback so a stray build error never shows a raw crash screen to a user in
  // release (debug keeps the informative default so bugs stay visible).
  ErrorWidget.builder = (FlutterErrorDetails details) =>
      _AppErrorWidget(details: details);

  // Run the whole app inside a guarded zone so an uncaught async error is
  // logged and swallowed instead of taking the app down.
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // Crash reporting, when Firebase is configured (see CrashReporter).
      await CrashReporter.init();

      // Map tiles may only be cached on a device for 30 days (Mapbox's terms).
      unawaited(MapTileCache.enforceRetention());

      // Framework (build/layout/paint) errors: keep the normal presentation
      // (which logs them), then forward to the crash reporter in release.
      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        CrashReporter.recordFlutterError(details);
      };

      // Uncaught async errors surfaced by the engine (e.g. from a Future with no
      // handler). Returning true marks them handled so one stray error can't
      // crash the whole app.
      WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
        debugPrint('Uncaught platform error: $error\n$stack');
        CrashReporter.recordError(error, stack);
        return true;
      };

      // Draw behind the status and navigation bars so the app's full-bleed
      // backgrounds reach the very edges of the screen.
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

      // The screens are designed portrait-first, so phones stay portrait.
      // Android 16 ignores this on large screens (tablets, foldables), which is
      // why those sizes — landscape included — are covered by the layout tests.
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);

      try {
        await dotenv.load(fileName: ".env");
      } catch (_) {}

      // Restored here, not inside the provider: loading it asynchronously would
      // race the first read of the weather provider, and losing that race is
      // what fires a location prompt at someone who declined location.
      final LocationMode startupMode = await _restoreLocationMode();

      runApp(
        ProviderScope(
          overrides: [
            initialLocationModeProvider.overrideWithValue(startupMode),
          ],
          retry: noProviderRetry,
          child: const MyApp(),
        ),
      );
    },
    (Object error, StackTrace stack) {
      // Errors that escape to the zone (e.g. from third-party async code that
      // doesn't route through the platform dispatcher).
      debugPrint('Uncaught zone error: $error\n$stack');
      CrashReporter.recordError(error, stack);
    },
  );
}

/// Riverpod 3 retries a failed provider build about ten times with backoff, and
/// reports "loading" throughout — which turns every error (offline, declined
/// location) into a minute of blank skeleton instead of a message. Returning
/// null disables that: failures surface immediately and the UI offers a retry.
/// Shared with the tests so they exercise the app's real policy.
Duration? noProviderRetry(int retryCount, Object error) => null;

/// Reads back the city the user picked by hand instead of sharing location.
/// Falls back to the device location on any storage problem.
Future<LocationMode> _restoreLocationMode() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final city = prefs.getString(manualCityPrefsKey);
    if (city != null && city.isNotEmpty) return ManualCity(city);
  } catch (_) {
    // Non-fatal: fall through to the device location.
  }
  return const AutoLocation();
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  // Restart from the splash only after the app has been in the background for
  // at least this long. A shorter switch (quickly checking another app, the
  // notification shade, etc.) resumes exactly where the user left off.
  static const Duration _restartAfter = Duration(minutes: 1);

  // When the app was last sent to the background (home / app switcher). Null
  // while the app is in the foreground.
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // `paused` fires only when the app is no longer visible. `inactive` alone
    // (permission dialogs, the notification shade, an incoming call banner)
    // must NOT count, or granting a permission would bounce back to splash.
    if (state == AppLifecycleState.paused) {
      _backgroundedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final since = _backgroundedAt;
      _backgroundedAt = null;
      if (since == null) return;

      // Only restart once the user is actually in the main app. During the
      // splash → onboarding → location-gate setup, the permission dialog and
      // Settings round-trips also pause/resume the app; restarting then would
      // interrupt the location prompt before the user can act on it.
      if (!AppFlow.inMainApp) return;

      // A brief switch away resumes in place; only a longer absence restarts.
      if (DateTime.now().difference(since) < _restartAfter) return;

      AppFlow.inMainApp = false;
      // Reopening after a while relaunches the flow from the splash with a
      // fresh weather fetch, exactly like a cold start.
      ref.invalidate(weatherViewModelProvider);
      _navigatorKey.currentState?.pushNamedAndRemoveUntil(
        RoutesName.initial,
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Also the task label Android shows in the recent-apps switcher.
      title: AppStrings.appName,
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      initialRoute: RoutesName.initial,
      onGenerateRoute: Routes.generateRoute,
    );
  }
}

/// Fallback shown in place of the framework's default error box. In debug it
/// keeps the informative red error so developers still see what broke; in
/// release it shows a calm, on-brand message instead of a grey/red box.
///
/// It provides its own [Directionality] so it renders even when the error
/// happened above the app's [MaterialApp] (which normally supplies one).
class _AppErrorWidget extends StatelessWidget {
  final FlutterErrorDetails details;
  const _AppErrorWidget({required this.details});

  @override
  Widget build(BuildContext context) {
    // In debug, keep the informative red error box so bugs stay visible.
    if (kDebugMode) return ErrorWidget(details.exception);
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: AppColors.backgroundDark,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  color: Colors.white70,
                  size: 48,
                ),
                SizedBox(height: 12),
                Text(
                  'Something went wrong',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Please restart the app and try again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
