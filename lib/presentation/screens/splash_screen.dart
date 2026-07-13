import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/onboarding_prefs.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/presentation/screens/onboarding_screen.dart';
import 'package:weather_app/presentation/screens/room_temp_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController = AnimationController(
    vsync: this,
    duration: AppDurations.splash,
  );

  late final Animation<double> _fadeAnimation =
      Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
      );

  late final Animation<Offset> _slideAnimation =
      Tween<Offset>(begin: const Offset(0.0, 0.1), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: Curves.easeOutCubic,
        ),
      );

  @override
  void initState() {
    super.initState();
    _animationController.forward();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    final minDelay = Future.delayed(const Duration(seconds: 3));
    // Fetch location and weather by waiting for the provider to initialize.
    // Cap the wait so a hung network/GPS request can't strand the user on the
    // splash forever — we fall through to the OutdoorConditions fallback below.
    try {
      await ref
          .read(weatherViewModelProvider.future)
          .timeout(const Duration(seconds: 10));
    } catch (_) {
      // Timeout or fetch error — handled by the AsyncValue state / fallback.
    }

    await minDelay;

    if (!mounted) return;

    final weatherState = ref.read(weatherViewModelProvider);
    // Sensible fallback if the weather fetch failed; the model treats a missing
    // high/low (0) as "no daily range known" and leans on the current temp.
    var outdoor = const OutdoorConditions(currentTemp: 24.0);

    weatherState.whenData((weather) {
      outdoor = OutdoorConditions(
        currentTemp: weather.temperature,
        highTemp: weather.highTemp,
        lowTemp: weather.lowTemp,
        uvIndex: weather.uvIndex,
        windSpeedKph: weather.windSpeed,
      );
    });

    // Show the feature tour on first launch only, then hand the resolved
    // outdoor snapshot straight to the room-temperature screen.
    final bool seenOnboarding = await OnboardingPrefs.hasSeen();
    if (!mounted) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => seenOnboarding
            ? RoomTempScreen(outdoor: outdoor)
            : OnboardingScreen(outdoor: outdoor),
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;

    return Scaffold(
      backgroundColor: AppColors.secondaryPurple,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/splash_screen.jpeg',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const ColoredBox(color: AppColors.secondaryPurple),
            ),
          ),

          Positioned(
            top: height * 0.08,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/icons/splash_logo.png',
                      width: 260,
                      height: 200,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.thermostat_auto_rounded,
                        size: 120,
                        color: AppColors.textWhite,
                      ),
                    ),

                    const Text(
                      AppStrings.appNameLine1,
                      style: TextStyle(
                        color: AppColors.textWhite,
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        height: 1.0,
                      ),
                    ),
                    const Text(
                      AppStrings.appNameLine2,
                      style: TextStyle(
                        color: Color(0xFFD6A5F7),
                        fontSize: 46,
                        fontWeight: FontWeight.bold,
                        height: 1.1,
                      ),
                    ),
                    const Text(
                      AppStrings.appNameLine3,
                      style: TextStyle(
                        color: AppColors.textWhite,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      AppStrings.appTagline,
                      style: TextStyle(
                        color: AppColors.textWhite.withValues(alpha: 0.9),
                        fontSize: 18,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
