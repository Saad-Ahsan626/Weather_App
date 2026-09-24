import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/error/app_exception.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/location_permission_prefs.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';
import 'package:weather_app/core/utils/scene_image.dart';
import 'package:weather_app/data/models/weather_model.dart';
import 'package:weather_app/data/view_model/location_mode_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/presentation/screens/city_search_screen.dart';
import 'package:weather_app/presentation/screens/room_temp_screen.dart';
import 'package:weather_app/presentation/widgets/glass_container.dart';
import 'package:weather_app/presentation/widgets/primary_button.dart';
import 'package:weather_app/presentation/widgets/weather_skeleton.dart';

/// Gate between the splash/onboarding and the room-temperature screen.
///
/// It resolves the user's location and weather before letting the flow
/// continue. There is deliberately no fallback temperature: if location
/// permission is denied the user is never stranded on a dead-end. Instead a
/// glassmorphic message appears in the centre explaining that access is
/// required, with a button that re-asks for permission (re-triggering the
/// system prompt, or pointing to Settings once the OS stops prompting). The
/// moment access is granted the fetch succeeds and hands a real
/// [OutdoorConditions] snapshot to the room-temperature screen.
///
/// Location can also be refused outright: the message offers a city search, and
/// the picked city's weather carries the flow onward exactly like a resolved
/// home location would. Nobody is forced to share their location to use the
/// app.
class LocationGateScreen extends ConsumerStatefulWidget {
  const LocationGateScreen({super.key});

  @override
  ConsumerState<LocationGateScreen> createState() => _LocationGateScreenState();
}

class _LocationGateScreenState extends ConsumerState<LocationGateScreen>
    with WidgetsBindingObserver {
  bool _busy = false;

  // When set, the glass permission message is shown instead of the skeleton.
  AppException? _failure;

  // How many times the user has turned down the system prompt, restored from
  // storage so the rule survives an app restart. Once it reaches
  // [LocationPermissionPrefs.maxPrompts] the app stops asking and the button
  // sends the user to the app's settings page instead — the OS won't show the
  // prompt again by then, so another "Grant Access" tap would do nothing.
  int _deniedCount = 0;

  // Guards against a double tap pushing two search screens.
  bool _openingSearch = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreDeniedCount();
    WidgetsBinding.instance.addPostFrameCallback((_) => _evaluate());
  }

  Future<void> _restoreDeniedCount() async {
    final count = await LocationPermissionPrefs.deniedCount();
    if (!mounted || count == _deniedCount) return;
    setState(() => _deniedCount = count);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Coming back to the gate (from the system permission dialog, or from
    // Settings) while the message is up — re-check and proceed the moment
    // access has been granted.
    if (state == AppLifecycleState.resumed && _failure != null && !_busy) {
      _evaluate();
    }
  }

  /// Checks location availability **without prompting**. If access is already
  /// granted it fetches the weather and continues to the room screen; otherwise
  /// it shows the glass permission message (the user grants from there).
  Future<void> _evaluate() async {
    if (_busy) return;
    _busy = true;
    if (_failure != null) setState(() => _failure = null); // show skeleton
    try {
      // A city picked by hand stands in for the device location, so there is
      // nothing to ask for — load it and carry on.
      if (ref.read(locationModeProvider) is! AutoLocation) {
        final weather = await ref.read(weatherViewModelProvider.future);
        if (!mounted) return;
        _continueWith(weather);
        return;
      }

      // Throws a typed exception when the service is off or access isn't
      // granted — no system prompt is triggered here.
      await ref.read(locationServiceProvider).checkAvailability();

      // Access is granted — possibly from the settings page — so clear the
      // denial count; if it is ever revoked the user gets a fresh set of
      // prompts rather than being sent straight back to settings.
      _deniedCount = 0;
      unawaited(LocationPermissionPrefs.reset());

      // Access is granted: fetch the weather (this won't prompt) and continue.
      if (ref.read(weatherViewModelProvider).hasError) {
        ref.invalidate(weatherViewModelProvider);
      }
      final weather = await ref.read(weatherViewModelProvider.future);
      if (!mounted) return;
      _continueWith(weather);
    } catch (e) {
      _busy = false;
      if (!mounted) return;
      setState(() => _failure = asAppException(e));
      return;
    }
    _busy = false;
  }

  /// Hands [weather] to the room screen — the one way out of the gate, whether
  /// the city came from GPS or from the search below.
  void _continueWith(WeatherModel weather) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => RoomTempScreen(
          cityName: weather.cityName,
          outdoor: OutdoorConditions(
            currentTemp: weather.temperature,
            highTemp: weather.highTemp,
            lowTemp: weather.lowTemp,
            uvIndex: weather.uvIndex,
            windSpeedKph: weather.windSpeed,
          ),
        ),
      ),
    );
  }

  /// Escape hatch for users who won't (or can't) share their location: pick a
  /// city by hand and carry on with its weather. The search screen loads and
  /// saves the city, then pops back here with it as the current weather.
  Future<void> _searchInstead() async {
    if (_openingSearch) return; // a double tap must not stack two screens
    _openingSearch = true;
    // Switch to manual mode *before* the search screen opens. Until a city is
    // picked the weather provider stays idle, so nothing here can trigger a
    // location prompt at a user who just declined one.
    ref.read(locationModeProvider.notifier).chooseManually();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CitySearchScreen(autofocus: true),
      ),
    );
    _openingSearch = false;
    if (!mounted) return;
    final weather = ref.read(weatherViewModelProvider).asData?.value;
    if (weather != null) {
      _continueWith(weather);
      return;
    }
    // Backed out without choosing: go back to asking for location.
    ref.read(locationModeProvider.notifier).useDeviceLocation();
  }

  /// Drives the glass message's button. A denied permission shows the system
  /// prompt (then re-evaluates); a blocked one or a disabled location service
  /// opens the relevant Settings page — returning to the app re-evaluates via
  /// [didChangeAppLifecycleState] and proceeds once access is granted.
  Future<void> _onGrant() async {
    final failure = _failure;
    if (failure == null) return;
    switch (_promptFor(failure).kind) {
      case _PromptKind.request:
        // Show the system permission dialog and act on its *result* — that's
        // the authoritative signal for the permanently-denied state (a follow-up
        // checkPermission() doesn't always report it).
        final permission = await ref
            .read(locationServiceProvider)
            .requestPermission();
        if (!mounted) return;
        switch (permission) {
          case LocationPermission.always:
          case LocationPermission.whileInUse:
            _deniedCount = 0;
            unawaited(LocationPermissionPrefs.reset());
            // Access granted: the device location takes over from any city the
            // user had picked by hand.
            ref.read(locationModeProvider.notifier).useDeviceLocation();
            _evaluate(); // granted → fetch weather + continue
          case LocationPermission.deniedForever:
          case LocationPermission.unableToDetermine:
            // The OS says it won't prompt again — go straight to Settings.
            _deniedCount = LocationPermissionPrefs.maxPrompts;
            unawaited(LocationPermissionPrefs.setDeniedCount(_deniedCount));
            setState(
              () => _failure =
                  const LocationPermissionPermanentlyDeniedException(),
            );
          case LocationPermission.denied:
            _deniedCount++;
            unawaited(LocationPermissionPrefs.setDeniedCount(_deniedCount));
            // Still under the limit → ask again next tap; at the limit the
            // message switches to "Open Settings" (see [_promptFor]).
            setState(
              () => _failure = const LocationPermissionDeniedException(),
            );
        }
      case _PromptKind.openAppSettings:
        await Geolocator.openAppSettings();
      case _PromptKind.openLocationSettings:
        await Geolocator.openLocationSettings();
      case _PromptKind.retry:
        _evaluate();
    }
  }

  _Prompt _promptFor(AppException failure) {
    switch (failure) {
      case LocationPermissionPermanentlyDeniedException():
        return const _Prompt(
          title: AppStrings.gateBlockedTitle,
          message: AppStrings.gateBlockedMessage,
          actionLabel: AppStrings.actionOpenSettings,
          kind: _PromptKind.openAppSettings,
        );
      case LocationServicesDisabledException():
        return const _Prompt(
          title: AppStrings.gateServicesTitle,
          message: AppStrings.gateServicesMessage,
          actionLabel: AppStrings.actionOpenLocationServices,
          kind: _PromptKind.openLocationSettings,
        );
      case LocationPermissionDeniedException():
        // Out of prompts: the OS won't show the dialog again, so the button
        // takes the user to the app's settings page instead of asking.
        if (_deniedCount >= LocationPermissionPrefs.maxPrompts) {
          return const _Prompt(
            title: AppStrings.gateBlockedTitle,
            message: AppStrings.gateBlockedMessage,
            actionLabel: AppStrings.actionOpenSettings,
            kind: _PromptKind.openAppSettings,
          );
        }
        return const _Prompt(
          title: AppStrings.gatePermissionTitle,
          message: AppStrings.gatePermissionMessage,
          actionLabel: AppStrings.actionGrantAccess,
          kind: _PromptKind.request,
        );
      case LocationUnavailableException():
        // A GPS fix failed rather than being refused — asking again is the
        // right recovery, so this never counts toward the prompt limit.
        return const _Prompt(
          title: AppStrings.gatePermissionTitle,
          message: AppStrings.gatePermissionMessage,
          actionLabel: AppStrings.actionGrantAccess,
          kind: _PromptKind.request,
        );
      default:
        // Network / server / config: keep the flow recoverable with a retry.
        return _Prompt(
          title: failure.title,
          message: failure.message,
          actionLabel: AppStrings.actionRetry,
          kind: _PromptKind.retry,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final failure = _failure;
    // The gate can't be dismissed with Back — the user must resolve location
    // (grant access) before the app continues.
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.backgroundDark,
        body: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/background.jpg',
                fit: BoxFit.cover,
                cacheWidth: backgroundCacheWidth(context),
                errorBuilder: (context, error, stackTrace) =>
                    const ColoredBox(color: AppColors.backgroundDark),
              ),
            ),
            SafeArea(
              child: failure == null
                  ? const _GateSkeleton()
                  : _PermissionMessage(
                      failure: failure,
                      prompt: _promptFor(failure),
                      onGrant: _onGrant,
                      onSearchInstead: _searchInstead,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How the gate should recover from a failure when the user taps the action.
/// [request] prompts for permission; [retry] just re-checks (network/other);
/// the settings kinds open the relevant OS page.
enum _PromptKind { request, retry, openAppSettings, openLocationSettings }

/// Copy + recovery action for the gate's permission message.
class _Prompt {
  final String title;
  final String message;
  final String actionLabel;
  final _PromptKind kind;

  const _Prompt({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.kind,
  });
}

/// Centered glassmorphic card telling the user location access is required,
/// with a single call-to-action that grants it (or opens Settings). Scrollable
/// so it never overflows on short screens or at large text scales.
class _PermissionMessage extends StatelessWidget {
  final AppException failure;
  final _Prompt prompt;
  final VoidCallback onGrant;
  final VoidCallback onSearchInstead;

  const _PermissionMessage({
    required this.failure,
    required this.prompt,
    required this.onGrant,
    required this.onSearchInstead,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: GlassContainer(
            borderRadius: AppRadii.xl,
            blur: AppBlur.strong,
            color: AppColors.secondaryPurple.withValues(alpha: 0.45),
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 72,
                  width: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.primaryPurple.withValues(alpha: 0.3),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Icon(failure.icon, color: Colors.white, size: 36),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  prompt.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  prompt.message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 15,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  label: prompt.actionLabel,
                  icon: Icons.location_on_rounded,
                  onPressed: onGrant,
                ),
                const SizedBox(height: AppSpacing.sm),
                // Without this the screen is a dead end for anyone who won't
                // share their location.
                TextButton.icon(
                  onPressed: onSearchInstead,
                  icon: const Icon(Icons.search_rounded, size: 18),
                  label: const Text(AppStrings.gateSearchInstead),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white.withValues(alpha: 0.85),
                    minimumSize: const Size(0, 44),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Loading placeholder shown while location + weather resolve. It mirrors the
/// **room-temperature screen** that comes next — an intro line, the outdoor
/// summary hero card, three choice sections, and the calculate button — so the
/// wait hints at the exact screen about to appear instead of a bare spinner.
class _GateSkeleton extends StatelessWidget {
  const _GateSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: SingleChildScrollView(
        // Not user-scrollable — this is a transient placeholder, not content.
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xxl,
          AppSpacing.lg,
          AppSpacing.xxl,
          AppSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title (stands in for the room-temp app-bar title).
            const Align(
              alignment: Alignment.centerLeft,
              child: SkeletonBox(width: 210, height: 22),
            ),
            const SizedBox(height: AppSpacing.xl),
            // Intro copy.
            const SkeletonBox(width: double.infinity, height: 12),
            const SizedBox(height: AppSpacing.sm),
            const SkeletonBox(width: 220, height: 12),
            const SizedBox(height: AppSpacing.xl),
            // Outdoor-summary hero card.
            const SkeletonBox(
              width: double.infinity,
              height: 104,
              radius: AppRadii.xl,
            ),
            const SizedBox(height: AppSpacing.xl),
            // Three choice sections (room size, sunlight, heating/cooling).
            _sectionCard(),
            const SizedBox(height: AppSpacing.lg),
            _sectionCard(),
            const SizedBox(height: AppSpacing.lg),
            _sectionCard(),
            const SizedBox(height: AppSpacing.xxxl),
            // Calculate button.
            const SkeletonBox(
              width: double.infinity,
              height: 54,
              radius: AppRadii.sm,
            ),
          ],
        ),
      ),
    );
  }

  /// A single choice-section card: an icon square + two title lines, then a row
  /// of pill placeholders — the same shape as the real `_ChoiceSection`.
  Widget _sectionCard() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkeletonBox(width: 38, height: 38, radius: AppRadii.sm),
              SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 120, height: 14),
                    SizedBox(height: 6),
                    SkeletonBox(width: 170, height: 11),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.lg),
          // Equal-width pills so the row never overflows a narrow card.
          Row(
            children: [
              Expanded(
                child: SkeletonBox(
                  width: double.infinity,
                  height: 40,
                  radius: AppRadii.pill,
                ),
              ),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SkeletonBox(
                  width: double.infinity,
                  height: 40,
                  radius: AppRadii.pill,
                ),
              ),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SkeletonBox(
                  width: double.infinity,
                  height: 40,
                  radius: AppRadii.pill,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
