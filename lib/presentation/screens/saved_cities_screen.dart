import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/models/weather_model.dart';
import 'package:weather_app/data/view_model/saved_cities_view_model.dart';
import 'package:weather_app/data/view_model/temp_unit_view_model.dart';
import 'package:weather_app/data/view_model/weather_view_model.dart';
import 'package:weather_app/presentation/widgets/weather_asset_icon.dart';

// Card gradient matching the reference design's purple beam cards.
const List<Color> _cardGradient = [Color(0xFF7A5FD0), Color(0xFF46329B)];

/// Saved-cities list matching the reference design: one gradient card per city
/// showing its live temperature, day range, "City, Country" label, and a big
/// condition icon. View-only — adding cities happens on the search screen
/// (via the "+" button), and swiping a card away deletes it.
class SavedCitiesScreen extends ConsumerStatefulWidget {
  const SavedCitiesScreen({super.key});

  @override
  ConsumerState<SavedCitiesScreen> createState() => _SavedCitiesScreenState();
}

class _SavedCitiesScreenState extends ConsumerState<SavedCitiesScreen> {
  // Guards double-taps: one city load at a time, with a blocking overlay.
  bool _opening = false;

  Future<void> _openCity(String city) async {
    if (_opening) return;
    setState(() => _opening = true);
    final error = await ref
        .read(weatherViewModelProvider.notifier)
        .fetchWeatherForCity(city);
    if (!mounted) return;
    setState(() => _opening = false);
    if (error == null) {
      Navigator.pop(context); // back to home, now showing this city
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final savedCities = ref.watch(savedCitiesProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          AppStrings.savedCitiesTitle,
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/background.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const ColoredBox(color: AppColors.backgroundDark),
            ),
          ),
          SafeArea(
            child: savedCities.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Text(
                        AppStrings.noSavedCities,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                    ),
                  )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    // Reordering is driven by the explicit drag handle on each
                    // card, so the whole tile stays tappable (open) and
                    // swipeable (delete) without gesture conflicts.
                    buildDefaultDragHandles: false,
                    itemCount: savedCities.length,
                    onReorder: (oldIndex, newIndex) => ref
                        .read(savedCitiesProvider.notifier)
                        .reorder(oldIndex, newIndex),
                    itemBuilder: (_, index) => Padding(
                      key: ValueKey(savedCities[index]),
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: _SavedCityCard(
                        city: savedCities[index],
                        index: index,
                        onOpen: _openCity,
                      ),
                    ),
                  ),
          ),
          // While a tapped city loads, block further input and show progress.
          if (_opening)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black.withValues(alpha: 0.35),
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One saved-city card: big temperature + day range + "City, Country" on the
/// left, the condition icon and label on the right, over a purple gradient.
class _SavedCityCard extends ConsumerWidget {
  final String city;
  final int index;
  final ValueChanged<String> onOpen;

  const _SavedCityCard({
    required this.city,
    required this.index,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weatherAsync = ref.watch(savedCityWeatherProvider(city));
    final unit = ref.watch(tempUnitProvider);

    return Dismissible(
      key: ValueKey('dismiss-$city'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.xl),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(AppRadii.xl),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) =>
          ref.read(savedCitiesProvider.notifier).removeCity(city),
      child: Semantics(
        button: true,
        label: 'Open $city',
        // Swipe-to-delete isn't reachable by a screen reader; expose it as a
        // semantic action too.
        onDismiss: () =>
            ref.read(savedCitiesProvider.notifier).removeCity(city),
        child: Container(
          height: 128,
          padding: const EdgeInsets.only(
            left: AppSpacing.xl,
            right: AppSpacing.md,
            top: AppSpacing.lg,
            bottom: AppSpacing.lg,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _cardGradient,
            ),
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // A failed card retries its own fetch on tap instead of opening.
                  onTap: weatherAsync.hasError
                      ? () => ref.invalidate(savedCityWeatherProvider(city))
                      : () => onOpen(city),
                  child: weatherAsync.when(
                    loading: () => const Center(
                      child: SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                    error: (_, _) => _ErrorContent(city: city),
                    data: (weather) =>
                        _CardContent(weather: weather, unit: unit),
                  ),
                ),
              ),
              // Drag handle: press and drag to reorder the list.
              ReorderableDragStartListener(
                index: index,
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sm),
                  child: Icon(
                    Icons.drag_indicator,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardContent extends StatelessWidget {
  final WeatherModel weather;
  final TempUnit unit;

  const _CardContent({required this.weather, required this.unit});

  @override
  Widget build(BuildContext context) {
    final String place = [
      weather.cityName,
      weather.country,
    ].where((s) => s.isNotEmpty).join(', ');

    return Row(
      children: [
        // FittedBox scales the whole text block down if a long place name or a
        // large accessibility text scale would otherwise overflow the card.
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatTemp(weather.temperature, unit),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.w300,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'H:${formatTemp(weather.highTemp, unit)}  '
                  'L:${formatTemp(weather.lowTemp, unit)}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  place,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        SizedBox(
          width: 96,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: WeatherAssetIcon(path: weather.iconPath),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  weather.weatherCondition,
                  maxLines: 1,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.75),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ErrorContent extends StatelessWidget {
  final String city;
  const _ErrorContent({required this.city});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                city,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppStrings.savedCityLoadFailed,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
        Icon(
          Icons.refresh_rounded,
          color: Colors.white.withValues(alpha: 0.8),
        ),
      ],
    );
  }
}
