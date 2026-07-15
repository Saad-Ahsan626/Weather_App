import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/day_night.dart';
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
  // Decided from the phone's clock at launch, so the splash shows the sunny or
  // night scene without waiting on the weather/GPS fetch.
  final bool _isDay = isDaytime();

  late final AnimationController _animationController = AnimationController(
    vsync: this,
    duration: AppDurations.splash,
  );

  late final Animation<double> _fadeAnimation =
      Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
      );

  // Rises up from the lower half of the screen into its resting spot.
  late final Animation<Offset> _slideAnimation =
      Tween<Offset>(begin: const Offset(0.0, 1.1), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: Curves.easeOutCubic,
        ),
      );

  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _animationController.forward();
    // Kick off the GPS/network/weather work only after the first frame is on
    // screen, so it doesn't compete with the entrance animation's first frames.
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeApp());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    // Warm the image cache up front so decoding doesn't hitch the first frames
    // of the entrance animation.
    precacheImage(
      AssetImage(
        _isDay
            ? 'assets/home_screen/sunny.jpeg'
            : 'assets/home_screen/night.jpeg',
      ),
      context,
    );
    precacheImage(const AssetImage('assets/icons/splash_logo.png'), context);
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

    // Day → sunny scene with dark ink; night → night scene with white ink. A
    // soft shadow keeps the wordmark legible over either sky.
    final Color ink = _isDay ? const Color(0xFF20224A) : AppColors.textWhite;
    final Color accent = _isDay
        ? const Color(0xFF4A2E9E)
        : const Color(0xFFD6A5F7);
    final Color taglineColor = ink.withValues(alpha: _isDay ? 0.75 : 0.9);
    const List<Shadow> shadows = [
      Shadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 2)),
    ];

    return Scaffold(
      backgroundColor: AppColors.secondaryPurple,
      body: Stack(
        children: [
          // Scaled from the top edge so more sky shows up top and the house
          // settles near the bottom-centre (leaving room for the wordmark).
          // The day scene composes its house higher, so it zooms in more to
          // drop the roofline below the tagline. Zooming about a point just
          // left of centre keeps the sun (top-left of the image) on screen
          // instead of expanding it off the left edge, while the house stays
          // near-centred. RepaintBoundary caches the scaled full-screen image
          // as its own layer, so it is rasterized once, not every frame.
          Positioned.fill(
            child: RepaintBoundary(
              child: ClipRect(
                child: Transform.scale(
                  scale: _isDay ? 1.4 : 1.2,
                  alignment: _isDay
                      ? const Alignment(-0.3, -1.0)
                      : Alignment.topCenter,
                  child: Image.asset(
                    _isDay
                        ? 'assets/home_screen/sunny.jpeg'
                        : 'assets/home_screen/night.jpeg',
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorBuilder: (context, error, stackTrace) =>
                        const ColoredBox(color: AppColors.secondaryPurple),
                  ),
                ),
              ),
            ),
          ),

          // The day scene composes its house higher than the night one, so the
          // wordmark sits higher there — lifting the lower lines and tagline
          // clear up into the open sky instead of the house artwork. The offset
          // is measured from just below the status bar so the logo never tucks
          // under it on any device.
          Positioned(
            top: _isDay
                ? MediaQuery.paddingOf(context).top + AppSpacing.sm
                : height * 0.05,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                // Cache the wordmark (logo + shadowed text) so the fade/slide
                // transform a pre-rendered layer instead of re-rendering the
                // blurred shadows every frame. The block is capped at ~42% of
                // the screen and scales down on short screens, so the tagline
                // always clears the house artwork below.
                child: RepaintBoundary(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: height * 0.42),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // A smaller logo on the day scene keeps the whole
                            // wordmark compact so, sitting just under the status
                            // bar, the tagline still lifts clear of the higher
                            // day house into the open sky.
                            Image.asset(
                              'assets/icons/splash_logo.png',
                              width: _isDay ? 150 : 210,
                              height: _isDay ? 110 : 155,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  Icon(
                                    Icons.thermostat_auto_rounded,
                                    size: 120,
                                    color: ink,
                                  ),
                            ),

                            Text(
                              AppStrings.appNameLine1,
                              style: TextStyle(
                                color: ink,
                                fontSize: 48,
                                fontWeight: FontWeight.bold,
                                height: 1.0,
                                shadows: shadows,
                              ),
                            ),
                            Text(
                              AppStrings.appNameLine2,
                              style: TextStyle(
                                color: accent,
                                fontSize: 46,
                                fontWeight: FontWeight.bold,
                                height: 1.1,
                                shadows: shadows,
                              ),
                            ),
                            Text(
                              AppStrings.appNameLine3,
                              style: TextStyle(
                                color: ink,
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                height: 1.3,
                                shadows: shadows,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              AppStrings.appTagline,
                              style: TextStyle(
                                color: taglineColor,
                                fontSize: 18,
                                fontWeight: FontWeight.w300,
                                letterSpacing: 1.2,
                                shadows: shadows,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
