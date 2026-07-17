import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_theme.dart';
import 'package:weather_app/core/utils/routes.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

      // Framework (build/layout/paint) errors: keep the normal presentation
      // (which logs them), then forward to a crash reporter in release.
      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        if (kReleaseMode) {
          // TODO: forward `details` to a crash reporter (Crashlytics/Sentry).
        }
      };

      // Uncaught async errors surfaced by the engine (e.g. from a Future with no
      // handler). Returning true marks them handled so one stray error can't
      // crash the whole app.
      WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
        debugPrint('Uncaught platform error: $error\n$stack');
        // TODO: forward (error, stack) to a crash reporter.
        return true;
      };

      // Draw behind the status and navigation bars so the app's full-bleed
      // backgrounds reach the very edges of the screen.
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

      try {
        await dotenv.load(fileName: ".env");
      } catch (_) {}

      runApp(const ProviderScope(child: MyApp()));
    },
    (Object error, StackTrace stack) {
      // Errors that escape to the zone (e.g. from third-party async code that
      // doesn't route through the platform dispatcher).
      debugPrint('Uncaught zone error: $error\n$stack');
      // TODO: forward (error, stack) to a crash reporter.
    },
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
