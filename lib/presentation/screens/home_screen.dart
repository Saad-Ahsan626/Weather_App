import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/data_age.dart';
import 'package:weather_app/core/utils/home_scene.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';
import 'package:weather_app/core/utils/scene_image.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/models/weather_model.dart';
import 'package:weather_app/data/view_model/room_temp_view_model.dart';
import 'package:weather_app/data/view_model/saved_cities_view_model.dart';
import 'package:weather_app/data/view_model/scene_view_model.dart';
import 'package:weather_app/presentation/screens/city_search_screen.dart';
import 'package:weather_app/presentation/widgets/city_data_card.dart';
import 'package:weather_app/presentation/widgets/error_state_view.dart';
import 'package:weather_app/presentation/widgets/forecast_section.dart';
import 'package:weather_app/presentation/widgets/page_dots.dart';
import 'package:weather_app/presentation/widgets/scene_theme.dart';
import 'package:weather_app/presentation/widgets/weather_credit.dart';
import 'package:weather_app/presentation/widgets/weather_details.dart';
import 'package:weather_app/presentation/widgets/weather_skeleton.dart';
import 'package:weather_app/data/view_model/temp_unit_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';

// Forecast-sheet geometry. At rest the sheet shows the grab handle, the full
// forecast strip and just the title of the Air Quality card — it stops where
// the card's reading begins — with the floating add button over that card.
const double _kSheetTopPadding = 22;
// Space between the forecast strip and the first detail card.
const double _kDetailsGap = 20;
// Bottom space after the last detail card so it can scroll clear of the
// floating add button.
const double _kFabClearance = 88;
// Sheet content height down to the top of the Air Quality reading, used until
// the real height has been measured.
const double _kPeekEstimate = 368;

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  // Lets the sheet's explicit refresh button drive the same pull-to-refresh
  // spinner as an actual pull gesture.
  final GlobalKey<RefreshIndicatorState> _refreshKey = GlobalKey();

  // The sheet's scroll content and the Air Quality reading inside it. Where the
  // reading starts sizes the sheet's resting height (it varies with screen
  // width and text scale).
  final GlobalKey _contentKey = GlobalKey();
  final GlobalKey _airQualityValueKey = GlobalKey();
  double? _peekHeight;

  DateTime? _lastPressedAt;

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
    // Coming back after a while: re-fetch if what's on screen has aged out, so
    // yesterday's conditions are never left sitting there as if they were now.
    // (A long absence restarts the app from the splash; this covers the rest.)
    if (state == AppLifecycleState.resumed) {
      ref.read(weatherViewModelProvider.notifier).refreshIfStale();
    }
  }

  void _measurePeek() {
    if (!mounted) return;
    final content =
        _contentKey.currentContext?.findRenderObject() as RenderBox?;
    final value =
        _airQualityValueKey.currentContext?.findRenderObject() as RenderBox?;
    if (content == null || value == null) return;
    if (!content.hasSize || !value.hasSize) return;
    final double height = value
        .localToGlobal(Offset.zero, ancestor: content)
        .dy;
    if (_peekHeight != null && (height - _peekHeight!).abs() < 0.5) return;
    setState(() => _peekHeight = height);
  }

  @override
  Widget build(BuildContext context) {
    // Fresh weather means the indoor estimate beside it must be worked out
    // again — otherwise a refreshed outdoor reading sits next to an indoor one
    // derived from conditions that are gone.
    ref.listen(weatherViewModelProvider, (previous, next) {
      final weather = next.asData?.value;
      if (weather == null) return;
      ref
          .read(roomTempViewModelProvider.notifier)
          .refreshFor(
            city: weather.cityName,
            outdoor: OutdoorConditions(
              currentTemp: weather.temperature,
              highTemp: weather.highTemp,
              lowTemp: weather.lowTemp,
              uvIndex: weather.uvIndex,
              windSpeedKph: weather.windSpeed,
            ),
          );
    });

    final double screenHeight = MediaQuery.sizeOf(context).height;
    // The sheet reaches behind the system navigation bar (edge-to-edge) but its
    // content stops above it, so the resting height includes that inset.
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final double peekPx =
        _kSheetTopPadding + (_peekHeight ?? _kPeekEstimate) + bottomInset;
    final double sheetSize = (peekPx / screenHeight).clamp(0.2, 0.9);
    final double topInset = MediaQuery.paddingOf(context).top;
    final double maxSheetSize = ((screenHeight - topInset) / screenHeight)
        .clamp(sheetSize, 1.0);
    // Landscape / tablet: Android 16 ignores the app's portrait preference on
    // large screens, so the header has to hold up on a short, wide canvas too.
    final bool isWide = MediaQuery.sizeOf(context).width > screenHeight;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        final now = DateTime.now();
        if (_lastPressedAt == null ||
            now.difference(_lastPressedAt!) > const Duration(seconds: 2)) {
          _lastPressedAt = now;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Press back again to exit'),
              duration: Duration(seconds: 2),
            ),
          );
          return;
        }

        SystemNavigator.pop();
      },
      child: Scaffold(
        floatingActionButton: FloatingActionButton(
          tooltip: AppStrings.tooltipAddCity,
          backgroundColor: AppColors.textWhite,
          foregroundColor: AppColors.primaryPurple,
          shape: const CircleBorder(),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const CitySearchScreen(autofocus: true),
            ),
          ),
          child: const Icon(CupertinoIcons.add, size: 30),
        ),
        body: Stack(
          children: [
            // Full-scene background chosen from the current weather — of the home
            // city or whichever saved city is being viewed. Cross-fades on change,
            // so switching to a rainy saved city slides into the rainy scene.
            // RepaintBoundary isolates the full-screen scene into its own raster
            // layer so the sheet's BackdropFilter (which samples what's behind it)
            // doesn't force the big image to repaint on every drag frame.
            Positioned.fill(
              child: RepaintBoundary(
                child: Consumer(
                  builder: (context, ref, child) {
                    final scene = ref.watch(homeSceneProvider);
                    return AnimatedSwitcher(
                      duration: AppDurations.medium,
                      // Default AnimatedSwitcher uses a *loose* Stack, which lets
                      // the image size to its own aspect (letterboxed). Expand so
                      // BoxFit.cover fills the whole screen.
                      layoutBuilder: (currentChild, previousChildren) => Stack(
                        fit: StackFit.expand,
                        children: [...previousChildren, ?currentChild],
                      ),
                      // Some scenes bake the house low in the frame; a per-scene
                      // zoom anchored at the bottom lifts it above the forecast
                      // sheet (the hidden foreground stays behind the sheet).
                      child: Transform.scale(
                        key: ValueKey(scene.background),
                        scale: scene.backgroundZoom,
                        alignment: Alignment.bottomCenter,
                        child: Image.asset(
                          scene.background,
                          fit: BoxFit.cover,
                          cacheWidth: backgroundCacheWidth(context),
                          errorBuilder: (context, error, stackTrace) =>
                              const ColoredBox(color: AppColors.backgroundDark),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // The whole block — city, temperature, condition and the page dots —
            // is bottom-anchored to a per-scene line (scene.contentAnchor) so it
            // always rests just above that scene's baked-in house: higher in the
            // sunny/cloudy art, lower in the night/snow art. Bottom-aligned so
            // larger text grows upward rather than down onto the house, and
            // animated so it glides into place when swiping to a city with a
            // different scene.
            Consumer(
              builder: (context, ref, _) {
                final scene = ref.watch(homeSceneProvider);
                // Pin the block's BOTTOM to the anchor line and let it grow upward
                // (its height isn't constrained), so the readings always rest just
                // above the house and larger accessibility text can never overflow
                // or spill onto the artwork. On a short screen (a tablet in
                // landscape) that line can fall behind the sheet, so it is also
                // held above it.
                final double anchorFromBottom = math.max(
                  screenHeight * (1 - scene.contentAnchor),
                  peekPx + AppSpacing.md,
                );
                // What's left between the status bar and that line: the readings
                // shrink into it instead of running off the top of the screen.
                final double headerMaxHeight =
                    screenHeight -
                    anchorFromBottom -
                    MediaQuery.paddingOf(context).top -
                    AppSpacing.sm;
                return AnimatedPositioned(
                  duration: AppDurations.medium,
                  curve: Curves.easeOut,
                  left: 0,
                  right: 0,
                  bottom: anchorFromBottom,
                  child: isWide
                      // Wide screens crop the scene to a close-up, so the
                      // readings can land on the artwork instead of open sky. A
                      // soft band in the opposite tone keeps them legible.
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                _headerScrim(scene).withValues(alpha: 0),
                                _headerScrim(scene).withValues(alpha: 0.5),
                                _headerScrim(scene).withValues(alpha: 0),
                              ],
                            ),
                          ),
                          child: _CityPager(maxHeight: headerMaxHeight),
                        )
                      : _CityPager(maxHeight: headerMaxHeight),
                );
              },
            ),

            DraggableScrollableSheet(
              initialChildSize: sheetSize,
              minChildSize: sheetSize,
              // Stops just below the status bar: fully open, the sheet used to
              // run underneath it, putting the grab handle and refresh button
              // under a notch and behind the floating settings button.
              maxChildSize: maxSheetSize,
              builder: (context, scrollController) {
                return Consumer(
                  builder: (context, ref, _) {
                    // Cached scene lookup — no recompute/allocation per drag frame.
                    final scene = ref.watch(homeSceneProvider);
                    return ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(40),
                      ),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: Container(
                          decoration: BoxDecoration(
                            // Glass fill tinted to the current weather.
                            color: scene.sheetColor,
                            border: Border(
                              top: BorderSide(
                                color: Colors.white.withValues(alpha: 0.2),
                                width: 1,
                              ),
                            ),
                          ),
                          // Breathing room at the top of the sheet: the scroll
                          // viewport starts below this padding, so the forecast /
                          // detail content can never rise to the sheet's top edge —
                          // there's always this gap, then the content. At the
                          // bottom the viewport stops above the navigation bar,
                          // so nothing scrolls behind it.
                          padding: EdgeInsets.only(
                            top: _kSheetTopPadding,
                            bottom: bottomInset,
                          ),
                          // Pushes the accent down to the forecast + detail cards.
                          child: SceneTheme(
                            accent: scene.cardColor,
                            child: Consumer(
                              builder: (context, ref, child) {
                                final weatherState = ref.watch(
                                  weatherViewModelProvider,
                                );
                                final unit = ref.watch(tempUnitProvider);

                                return weatherState.when(
                                  loading: () => const SingleChildScrollView(
                                    physics: NeverScrollableScrollPhysics(),
                                    child: SheetSkeleton(),
                                  ),
                                  error: (err, stack) => ErrorStateView(
                                    error: err,
                                    onRetry: () => ref
                                        .read(weatherViewModelProvider.notifier)
                                        .fetchWeatherForCurrentLocation(),
                                  ),
                                  data: (weather) {
                                    // Re-measure once laid out; the
                                    // content's height tracks width and
                                    // text scale.
                                    WidgetsBinding.instance
                                        .addPostFrameCallback(
                                          (_) => _measurePeek(),
                                        );
                                    return RefreshIndicator(
                                      key: _refreshKey,
                                      color: Colors.white,
                                      backgroundColor: AppColors.primaryPurple,
                                      onRefresh: () async {
                                        // Reload whatever city is currently shown.
                                        // For the home city this refreshes via the
                                        // stable anchored coordinate so its name
                                        // can't drift to a neighbour.
                                        final error = await ref
                                            .read(
                                              weatherViewModelProvider.notifier,
                                            )
                                            .refreshCurrent();
                                        if (error != null && context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(error.message),
                                              backgroundColor: Colors.redAccent,
                                              duration: const Duration(
                                                seconds: 2,
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                      child: SingleChildScrollView(
                                        controller: scrollController,
                                        physics:
                                            const AlwaysScrollableScrollPhysics(),
                                        child: Column(
                                          key: _contentKey,
                                          children: [
                                            // Grab handle (centered) with an
                                            // explicit refresh button — pulling
                                            // to refresh fights the sheet drag,
                                            // so a tap gives a reliable way to
                                            // reload the current city.
                                            SizedBox(
                                              height: 44,
                                              child: Stack(
                                                alignment: Alignment.center,
                                                children: [
                                                  if (weather.cachedAt != null)
                                                    _CachedDataLabel(
                                                      cachedAt:
                                                          weather.cachedAt!,
                                                    ),
                                                  Container(
                                                    height: 5,
                                                    width: 50,
                                                    decoration: BoxDecoration(
                                                      color: Colors.black
                                                          .withValues(
                                                            alpha: 0.3,
                                                          ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            10,
                                                          ),
                                                    ),
                                                  ),
                                                  Align(
                                                    alignment:
                                                        Alignment.centerRight,
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                            right: 8,
                                                          ),
                                                      child: IconButton(
                                                        tooltip: AppStrings
                                                            .actionRefresh,
                                                        visualDensity:
                                                            VisualDensity
                                                                .compact,
                                                        icon: Icon(
                                                          Icons.refresh_rounded,
                                                          size: 22,
                                                          color: Colors.white
                                                              .withValues(
                                                                alpha: 0.85,
                                                              ),
                                                        ),
                                                        onPressed: () {
                                                          HapticFeedback.selectionClick();
                                                          _refreshKey
                                                              .currentState
                                                              ?.show();
                                                        },
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            ForecastSection(
                                              weather: weather,
                                              unit: unit,
                                            ),

                                            const SizedBox(
                                              height: _kDetailsGap,
                                            ),

                                            WeatherDetails(
                                              airQualityValueKey:
                                                  _airQualityValueKey,
                                              airQuality: weather.airQuality,
                                              uvIndex: weather.uvIndex
                                                  .round()
                                                  .toString(),
                                              sunrise: weather.sunrise,
                                              sunset: weather.sunset,
                                              windSpeed:
                                                  '${weather.windSpeed} km/h',
                                              windDegree: weather.windDegree,
                                              rainFall:
                                                  '${weather.rainFall} mm',
                                              feelsLike: formatTemp(
                                                weather.feelsLike,
                                                unit,
                                                degreeSymbol: false,
                                              ),
                                              humidity: '${weather.humidity}',
                                              visibility:
                                                  '${weather.visibility} km',
                                              pressureHpa: weather.pressure,
                                            ),
                                            // Required credit for the weather
                                            // source (WeatherAPI's terms).
                                            const Padding(
                                              padding: EdgeInsets.only(
                                                top: AppSpacing.md,
                                              ),
                                              child: WeatherCredit(),
                                            ),
                                            const SizedBox(
                                              height: _kFabClearance,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            // Settings button at the top right
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.xs,
                    right: AppSpacing.md,
                  ),
                  child: IconButton(
                    tooltip: AppStrings.tooltipSettings,
                    icon: const Icon(
                      Icons.settings_outlined,
                      color: Colors.white,
                      size: 28,
                    ),
                    onPressed: () =>
                        Navigator.pushNamed(context, '/settings_screen'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Swipeable header: one page per city — the user's current location first,
/// then each saved city — with a dot indicator underneath.
///
/// Swiping switches the *whole* screen, not just this header: settling on a
/// page adopts that city into [weatherViewModelProvider] via `showCity`, which
/// the background scene, forecast sheet and detail grid all derive from. Each
/// page keeps its own cached weather ([savedCityWeatherProvider]) so a swipe
/// costs no extra fetch, and the page already on screen reads the global state
/// directly so it never re-loads what has just been fetched.
class _CityPager extends ConsumerStatefulWidget {
  /// Room available above the anchor line. The readings shrink to fit rather
  /// than growing off the top of the screen, which is what happened on a short
  /// screen at a large accessibility text size.
  final double maxHeight;

  const _CityPager({required this.maxHeight});

  @override
  ConsumerState<_CityPager> createState() => _CityPagerState();
}

class _CityPagerState extends ConsumerState<_CityPager> {
  final PageController _controller = PageController();
  int _index = 0;

  // Page keys for the current build, kept so the post-frame sync below can see
  // them without recomputing.
  List<String> _keys = const [];

  // The last city we re-pointed the pager at. Only a *change* of the displayed
  // city moves the pager, so a swipe onto a page whose weather is still loading
  // isn't yanked back to the old page before it can be adopted.
  String? _syncedQuery;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Re-points the pager at whatever city is currently displayed. Covers the
  /// city being changed from outside this widget (the bottom bar's location
  /// button, opening one from the saved-cities screen, adding one via search)
  /// and the page list shifting underneath us (a city added, deleted or
  /// reordered) — the index is always re-derived from the city *key*.
  void _syncToCurrent() {
    if (!mounted || _keys.isEmpty) return;
    final current = ref.read(weatherViewModelProvider.notifier).currentQuery;
    if (current == null) return;
    // Unchanged since we last reacted — the user is driving the pager, leave it
    // alone (their swipe may still be waiting on that city's weather).
    if (current == _syncedQuery) return;
    final target = _keys.indexWhere(
      (k) => k.toLowerCase() == current.toLowerCase(),
    );
    // The current city isn't in the page list yet — e.g. a city just added via
    // search whose async save to storage hasn't landed. Don't mark it synced,
    // so the next rebuild (once the saved list includes it) retries and moves
    // the pager onto it. Marking it here would strand the pager on the old city.
    if (target < 0) return;
    _syncedQuery = current;
    if (target == _index) return;
    setState(() => _index = target);
    if (_controller.hasClients) {
      _controller.animateToPage(
        target,
        duration: AppDurations.fast,
        curve: Curves.easeInOut,
      );
    }
  }

  void _onPageChanged(int index) {
    HapticFeedback.selectionClick();
    setState(() => _index = index);
    if (index >= _keys.length) return;
    final key = _keys[index];
    // Adopt the page's already-loaded weather so the rest of the screen follows
    // instantly. If it hasn't loaded yet, the listener in [build] adopts it the
    // moment it resolves.
    final cached = ref.read(savedCityWeatherProvider(key)).asData?.value;
    if (cached != null) {
      ref.read(weatherViewModelProvider.notifier).showCity(key, cached);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watched purely so this rebuilds when the displayed city changes; the
    // per-page data comes from each page's own provider.
    ref.watch(weatherViewModelProvider);
    final notifier = ref.read(weatherViewModelProvider.notifier);
    final String? homeQuery = notifier.homeQuery;
    final String? currentQuery = notifier.currentQuery;
    final saved = ref.watch(savedCitiesProvider);
    final scene = ref.watch(homeSceneProvider);

    // Current location first, then the saved cities — minus any saved entry
    // that is the home location, so it never appears twice. A saved entry can
    // be a display name ("London") where home is a coordinate, so the home
    // city's name is matched too.
    final String? homeName = notifier.homeCity;
    bool isHomeEntry(String saved) {
      final entry = saved.toLowerCase();
      return (homeQuery != null && entry == homeQuery.toLowerCase()) ||
          (homeName != null &&
              homeName.isNotEmpty &&
              entry == homeName.toLowerCase());
    }

    _keys = [?homeQuery, ...saved.where((c) => !isHomeEntry(c))];

    // Nothing resolved yet (no location, no saved cities): fall back to a plain
    // header driven by the global state.
    if (_keys.isEmpty) {
      return SizedBox(
        height: _headerHeight(context),
        child: _CityPage(cityKey: '', useGlobalState: true, scene: scene),
      );
    }

    if (_index >= _keys.length) _index = _keys.length - 1;

    // Keep the pager pointed at the current city as the list or the selection
    // changes. Guarded to a no-op when already in sync, so it settles.
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncToCurrent());

    // Keep the global state — which drives the background scene AND the forecast
    // sheet — in step with the page the pager rests on. Without this, deleting
    // the displayed city updates the header to a neighbour but leaves the scene
    // and sheet stuck on the removed city.
    final String activeKey = _keys[_index];
    final bool activeIsCurrent =
        currentQuery != null &&
        activeKey.toLowerCase() == currentQuery.toLowerCase();
    if (!activeIsCurrent) {
      final bool currentStillListed =
          currentQuery != null &&
          _keys.any((k) => k.toLowerCase() == currentQuery.toLowerCase());
      // The displayed city was removed, so the pager now rests on a different —
      // already loaded — city. A bare `ref.listen` wouldn't fire for that
      // unchanged cached value, so adopt it right away; a swipe onto a
      // still-loading page falls through to the listener below.
      if (!currentStillListed) {
        final cached = ref
            .read(savedCityWeatherProvider(activeKey))
            .asData
            ?.value;
        if (cached != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              ref
                  .read(weatherViewModelProvider.notifier)
                  .showCity(activeKey, cached);
            }
          });
        }
      }
      // Adopt the active page's weather as soon as it resolves (covers a swipe
      // onto a page whose weather was still loading when it settled).
      ref.listen(savedCityWeatherProvider(activeKey), (previous, next) {
        final weather = next.asData?.value;
        if (weather != null && mounted) {
          ref
              .read(weatherViewModelProvider.notifier)
              .showCity(activeKey, weather);
        }
      });
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: _headerHeight(context),
          child: PageView.builder(
            controller: _controller,
            itemCount: _keys.length,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, i) {
              final key = _keys[i];
              final bool isCurrent =
                  currentQuery != null &&
                  key.toLowerCase() == currentQuery.toLowerCase();
              return _CityPage(
                cityKey: key,
                // The city on screen is already loaded in the global state —
                // read it from there instead of firing a second fetch.
                useGlobalState: isCurrent,
                scene: scene,
              );
            },
          ),
        ),
        if (_keys.length > 1) ...[
          const SizedBox(height: AppSpacing.sm),
          PageDots(
            count: _keys.length,
            index: _index,
            activeColor: scene.foreground,
            inactiveColor: scene.foreground.withValues(alpha: 0.3),
          ),
        ],
      ],
    );
  }

  /// Header height. Sized close to the card's natural height so the dots sit
  /// just under the readings rather than a gap below them, and grows with the
  /// user's text scale so a large accessibility setting can't clip anything.
  double _headerHeight(BuildContext context) {
    final double scale = MediaQuery.textScalerOf(
      context,
    ).scale(1.0).clamp(1.0, 1.6);
    // Never taller than the space above the anchor line (minus room for the
    // page dots), so the city name can't be clipped off the top.
    final double dots = _keys.length > 1 ? 24 : 0;
    return math.min(172 * scale, math.max(96, widget.maxHeight - dots));
  }
}

/// One page of the city pager: the weather header for a single city.
class _CityPage extends ConsumerWidget {
  final String cityKey;

  /// Read from [weatherViewModelProvider] rather than this city's own provider.
  /// True for the city currently on screen (already loaded) and for the
  /// no-cities fallback.
  final bool useGlobalState;

  final HomeScene scene;

  const _CityPage({
    required this.cityKey,
    required this.useGlobalState,
    required this.scene,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The header's slot shrinks on short screens and at large text sizes, so
    // whatever it holds scales down to fit rather than overflowing or being
    // clipped off the top.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width),
        child: _content(context, ref),
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref) {
    final AsyncValue<WeatherModel> async = useGlobalState
        ? ref.watch(weatherViewModelProvider)
        : ref.watch(savedCityWeatherProvider(cityKey));

    return async.when(
      loading: () => const Center(child: HeaderSkeleton()),
      error: (err, stack) {
        // The global state failed: the full explanation lives in the sheet
        // below, but if the user already computed an indoor estimate, keep that
        // number visible rather than blanking the header.
        if (useGlobalState) {
          final estimate = ref.watch(roomTempViewModelProvider);
          if (estimate == null) {
            // No weather and no indoor estimate: show a calm placeholder rather
            // than blank space. The full error + retry lives in the sheet below.
            return Center(
              child: _UnavailableHeader(
                foreground: scene.foreground,
                foregroundMuted: scene.foregroundMuted,
              ),
            );
          }
          return _IndoorEstimateHeader(
            indoorC: estimate.indoorTemp,
            unit: ref.watch(tempUnitProvider),
            foreground: scene.foreground,
            foregroundMuted: scene.foregroundMuted,
          );
        }
        // A single city failed to load — offer a retry without disturbing the
        // rest of the screen.
        return Center(
          child: TextButton.icon(
            onPressed: () => ref.invalidate(savedCityWeatherProvider(cityKey)),
            icon: Icon(Icons.refresh_rounded, color: scene.foreground),
            label: Text(
              AppStrings.actionRetry,
              style: TextStyle(color: scene.foreground, fontSize: 16),
            ),
          ),
        );
      },
      data: (weather) => Center(
        child: CityDataCard(
          cityName: weather.cityName,
          temperatureC: weather.temperature,
          weatherCondition: weather.weatherCondition,
          highTempC: weather.highTemp,
          lowTempC: weather.lowTemp,
          foreground: scene.foreground,
          foregroundMuted: scene.foregroundMuted,
        ),
      ),
    );
  }
}

/// Tone for the wide-screen legibility band behind the readings: the opposite
/// of the scene's ink, so dark text gets a light band and vice versa.
Color _headerScrim(HomeScene scene) =>
    scene.foreground.computeLuminance() < 0.5 ? Colors.white : Colors.black;

/// Small "Updated 3h ago" label at the sheet's top-left, shown while the
/// weather on screen is the offline cache so old conditions never pass for
/// live ones. A successful refresh replaces the data and the label goes away.
class _CachedDataLabel extends StatelessWidget {
  final DateTime cachedAt;

  const _CachedDataLabel({required this.cachedAt});

  @override
  Widget build(BuildContext context) {
    final Color ink = Colors.white.withValues(alpha: 0.75);
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.xl),
        child: ConstrainedBox(
          // Stops short of the centred grab handle on narrow screens.
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width / 2 - 53,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off_rounded, size: 14, color: ink),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  AppStrings.updatedAgo(formatDataAge(cachedAt)),
                  style: TextStyle(
                    color: ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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

/// Header shown when the weather fetch failed but the user has already computed
/// an indoor estimate — so their calculated number is still visible.
class _IndoorEstimateHeader extends StatelessWidget {
  final double indoorC;
  final TempUnit unit;
  final Color foreground;
  final Color foregroundMuted;

  const _IndoorEstimateHeader({
    required this.indoorC,
    required this.unit,
    required this.foreground,
    required this.foregroundMuted,
  });

  @override
  Widget build(BuildContext context) {
    // Sized to its content (not a fixed 200px, which overflowed the pager's
    // header slot) and centred within whatever height the slot provides.
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            AppStrings.indoorEstimateLabel,
            style: TextStyle(
              color: foregroundMuted,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            formatTemp(indoorC, unit),
            style: TextStyle(
              color: foreground,
              fontSize: 64,
              fontWeight: FontWeight.w300,
            ),
          ),
        ],
      ),
    );
  }
}

/// Calm placeholder shown in the header when the weather fetch failed and there
/// is no indoor estimate to fall back on. The actionable error + retry live in
/// the forecast sheet below; this just keeps the header from going blank.
class _UnavailableHeader extends StatelessWidget {
  final Color foreground;
  final Color foregroundMuted;

  const _UnavailableHeader({
    required this.foreground,
    required this.foregroundMuted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.cloud_off_rounded, size: 40, color: foregroundMuted),
        const SizedBox(height: AppSpacing.md),
        Text(
          '—°',
          style: TextStyle(
            color: foreground,
            fontSize: 56,
            fontWeight: FontWeight.w300,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          AppStrings.weatherUnavailable,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: foregroundMuted,
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}
