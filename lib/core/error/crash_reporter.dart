import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:weather_app/firebase_options.dart';

/// Sends uncaught errors to Firebase Crashlytics, so crashes in the wild are
/// visible instead of silently swallowed.
///
/// Reporting only turns on when Firebase is actually configured — that is, once
/// `android/app/google-services.json` (from the Firebase console, via
/// `flutterfire configure`) is in place — and only in release builds. Before
/// then, and while debugging, every call here is a no-op and the app behaves
/// exactly as it did without it.
class CrashReporter {
  CrashReporter._();

  static bool _enabled = false;

  /// Whether errors are actually being reported.
  static bool get isEnabled => _enabled;

  /// Connects to Firebase. Never throws: an unconfigured or unreachable
  /// Firebase just leaves reporting off.
  static Future<void> init() async {
    // Debug crashes are already visible in the console; sending them would mix
    // development noise into the release crash list.
    if (kDebugMode) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
      _enabled = true;
    } catch (_) {
      _enabled = false;
    }
  }

  /// Reports a framework (build/layout/paint) error.
  ///
  /// Reported as non-fatal on purpose: these are caught and the app keeps
  /// running, so counting them as crashes would understate the crash-free rate
  /// that Play and Android vitals judge the app on.
  static void recordFlutterError(FlutterErrorDetails details) {
    if (!_enabled) return;
    FirebaseCrashlytics.instance.recordFlutterError(details, fatal: false);
  }

  /// Reports an error caught outside the framework (async gaps, platform).
  static void recordError(Object error, StackTrace? stack) {
    if (!_enabled) return;
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: false);
  }
}
