import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/app_flow.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';
import 'package:weather_app/core/utils/routes.dart';
import 'package:weather_app/core/utils/scene_image.dart';
import 'package:weather_app/core/utils/temperature.dart';
import 'package:weather_app/data/view_model/room_temp_view_model.dart';
import 'package:weather_app/data/view_model/scene_view_model.dart';
import 'package:weather_app/data/view_model/temp_unit_view_model.dart';
import 'package:weather_app/presentation/widgets/glass_container.dart';
import 'package:weather_app/presentation/widgets/primary_button.dart';
import 'package:sleek_circular_slider/sleek_circular_slider.dart';

// Target-temperature bounds, shared between the selection clamp and the slider
// so the two can't drift and push `_targetTemp` outside the slider's range
// (which trips SleekCircularSlider's min<=value<=max assertion).
const double _kAcMinTemp = 16.0;
const double _kHeaterMinTemp = 10.0;
const double _kMaxTemp = 30.0;

class RoomTempScreen extends ConsumerStatefulWidget {
  final OutdoorConditions outdoor;

  /// The city these outdoor conditions belong to. The resulting estimate is
  /// tagged with it so the home screen shows the indoor reading on that exact
  /// city's card.
  final String cityName;

  /// How to leave after calculating. On the initial launch (splash → gate →
  /// here) the room screen *replaces* itself with home. When reopened from the
  /// settings drawer, home is already underneath, so it just pops back to it.
  final bool returnToHome;

  const RoomTempScreen({
    super.key,
    required this.outdoor,
    this.cityName = '',
    this.returnToHome = false,
  });

  @override
  ConsumerState<RoomTempScreen> createState() => _RoomTempScreenState();
}

class _RoomTempScreenState extends ConsumerState<RoomTempScreen> {
  @override
  void initState() {
    super.initState();
    // First screen past the location gate: from here on, reopening the app from
    // the background restarts at the splash (see main.dart / AppFlow).
    AppFlow.inMainApp = true;
  }

  String _roomSize = 'Medium';
  String _sunlight = 'Shaded';
  String _climateSystem = 'None';
  double _targetTemp = 24.0;
  TimeOfDay? _startTime;

  // A glyph per choice so the chips are scannable at a glance.
  static const Map<String, IconData> _roomSizeIcons = {
    'Small': Icons.chair_outlined,
    'Medium': Icons.weekend_outlined,
    'Large': Icons.meeting_room_outlined,
  };
  static const Map<String, IconData> _sunlightIcons = {
    'Direct Sun': Icons.wb_sunny_outlined,
    'Shaded': Icons.wb_cloudy_outlined,
    'Night': Icons.nightlight_round,
  };
  static const Map<String, IconData> _climateIcons = {
    'Air Conditioner': Icons.ac_unit,
    'Heater': Icons.local_fire_department_outlined,
    'None': Icons.block_outlined,
  };

  void _onCalculate() {
    // Assume ~1 hour of runtime when no start time is given, so AC/Heater still
    // show a meaningful effect.
    double calculatedRuntime = 60.0;
    if (_startTime != null) {
      final now = TimeOfDay.now();
      final int currentMinutes = now.hour * 60 + now.minute;
      final int startMinutes = _startTime!.hour * 60 + _startTime!.minute;
      final int diff = currentMinutes - startMinutes;
      // A start time later than now means it was switched on yesterday evening
      // (an overnight run), not that it runs into the future.
      calculatedRuntime = (diff < 0 ? diff + 24 * 60 : diff).toDouble();
    }

    ref
        .read(roomTempViewModelProvider.notifier)
        .calculateRoomTemp(
          outdoor: widget.outdoor,
          forCity: widget.cityName,
          roomSize: _roomSize,
          sunlight: _sunlight,
          climateSystem: _climateSystem,
          targetTemp: _targetTemp,
          runtimeMinutes: calculatedRuntime,
        );

    // Reopened from settings: home is already on the stack, so pop back to it
    // (it watches the estimate and updates). On first launch, replace into home.
    if (widget.returnToHome) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, RoutesName.homeScreen);
    }
  }

  Future<void> _pickStartTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _startTime ?? TimeOfDay.now(),
    );
    if (time != null && mounted) setState(() => _startTime = time);
  }

  @override
  Widget build(BuildContext context) {
    // Dress the screen for the current weather at the resolved location. The
    // scene is memoized in a provider, so watching it here only rebuilds the
    // screen when the weather scene actually changes — not on every chip tap.
    final scene = ref.watch(roomSceneProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        systemOverlayStyle: scene.isLight
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        iconTheme: IconThemeData(color: scene.ink),
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            AppStrings.roomTempTitle,
            style: TextStyle(
              color: scene.ink,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          // Isolated into its own layer so the stacked glass BackdropFilters
          // above it don't force the full-screen image to repaint.
          Positioned.fill(
            child: RepaintBoundary(
              child: Image.asset(
                scene.background,
                fit: BoxFit.cover,
                cacheWidth: backgroundCacheWidth(context),
                errorBuilder: (context, error, stackTrace) =>
                    const ColoredBox(color: AppColors.backgroundDark),
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xxl,
                AppSpacing.sm,
                AppSpacing.xxl,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                    child: Text(
                      AppStrings.roomTempIntro,
                      style: TextStyle(
                        color: scene.inkMuted,
                        fontSize: 15,
                        height: 1.4,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  _OutdoorSummary(
                    outdoor: widget.outdoor,
                    cardColor: AppColors.secondaryPurple.withValues(
                      alpha: 0.55,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _ChoiceSection(
                    icon: Icons.aspect_ratio_rounded,
                    label: AppStrings.roomSizeLabel,
                    hint: AppStrings.roomSizeHint,
                    items: AppStrings.roomSizes,
                    itemIcons: _roomSizeIcons,
                    selected: _roomSize,
                    onChanged: (val) => setState(() => _roomSize = val),
                    ink: AppColors.textWhite,
                    inkMuted: AppColors.textWhite.withValues(alpha: 0.7),
                    cardColor: AppColors.secondaryPurple.withValues(
                      alpha: 0.55,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _ChoiceSection(
                    icon: Icons.wb_sunny_outlined,
                    label: AppStrings.sunlightLabel,
                    hint: AppStrings.sunlightHint,
                    items: AppStrings.sunlightOptions,
                    itemIcons: _sunlightIcons,
                    selected: _sunlight,
                    onChanged: (val) => setState(() => _sunlight = val),
                    ink: AppColors.textWhite,
                    inkMuted: AppColors.textWhite.withValues(alpha: 0.7),
                    cardColor: AppColors.secondaryPurple.withValues(
                      alpha: 0.55,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _ChoiceSection(
                    icon: Icons.hvac_outlined,
                    label: AppStrings.climateLabel,
                    hint: AppStrings.climateHint,
                    items: AppStrings.climateOptions,
                    itemIcons: _climateIcons,
                    selected: _climateSystem,
                    onChanged: (val) {
                      setState(() {
                        _climateSystem = val;
                        if (_climateSystem == 'Air Conditioner') {
                          _targetTemp = _targetTemp.clamp(
                            _kAcMinTemp,
                            _kMaxTemp,
                          );
                        } else if (_climateSystem == 'Heater') {
                          _targetTemp = _targetTemp.clamp(
                            _kHeaterMinTemp,
                            _kMaxTemp,
                          );
                        }
                      });
                    },
                    ink: AppColors.textWhite,
                    inkMuted: AppColors.textWhite.withValues(alpha: 0.7),
                    cardColor: AppColors.secondaryPurple.withValues(
                      alpha: 0.55,
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: AppDurations.medium,
                    switchInCurve: AppDurations.emphasizedIn,
                    switchOutCurve: AppDurations.emphasizedOut,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.0, 0.15),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: _climateSystem == 'None'
                        ? const SizedBox.shrink(key: ValueKey('None'))
                        : Padding(
                            key: ValueKey(_climateSystem),
                            padding: const EdgeInsets.only(top: AppSpacing.lg),
                            child: ThermostatMockup(
                              climateSystem: _climateSystem,
                              targetTemp: _targetTemp,
                              startTime: _startTime,
                              // No setState: the slider paints its own value
                              // label internally, and _targetTemp is only read
                              // on Calculate and when switching systems. Skipping
                              // the rebuild keeps every drag frame from
                              // re-rendering the background image and the stacked
                              // glass BackdropFilters.
                              onTempChanged: (val) => _targetTemp = val,
                              onSelectTime: _pickStartTime,
                              cardColor: AppColors.secondaryPurple.withValues(
                                alpha: 0.55,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  PrimaryButton(
                    label: AppStrings.calculateButton,
                    icon: Icons.thermostat_auto_rounded,
                    onPressed: _onCalculate,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A frosted hero card summarising the outdoor conditions the estimate is based
/// on: the big current temperature plus the day's range, UV, and wind.
class _OutdoorSummary extends ConsumerWidget {
  final OutdoorConditions outdoor;
  final Color cardColor;
  const _OutdoorSummary({required this.outdoor, required this.cardColor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Conditions arrive in Celsius; show them in the unit the user picked.
    final TempUnit unit = ref.watch(tempUnitProvider);
    final bool hasRange = outdoor.highTemp > outdoor.lowTemp;
    return GlassContainer(
      borderRadius: AppRadii.xl,
      blur: AppBlur.medium,
      color: cardColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.travel_explore_rounded,
                size: 16,
                color: AppColors.textWhite.withValues(alpha: 0.6),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  AppStrings.outdoorNowLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textWhite.withValues(alpha: 0.6),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // scaleDown so the big number shrinks on a narrow card instead of
              // squeezing the stats column to a negative width (which overflowed
              // the inline-stat rows).
              Flexible(
                flex: 3,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatTemp(outdoor.currentTemp, unit),
                    style: const TextStyle(
                      color: AppColors.textWhite,
                      fontSize: 52,
                      fontWeight: FontWeight.w300,
                      height: 1.0,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xl),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasRange)
                      _InlineStat(
                        icon: Icons.thermostat_rounded,
                        text:
                            'H:${formatTemp(outdoor.highTemp, unit)}   '
                            'L:${formatTemp(outdoor.lowTemp, unit)}',
                      ),
                    _InlineStat(
                      icon: Icons.wb_sunny_outlined,
                      text: 'UV ${outdoor.uvIndex.round()}',
                    ),
                    _InlineStat(
                      icon: Icons.air_rounded,
                      text: '${outdoor.windSpeedKph.round()} km/h',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A small icon + value row used inside the outdoor summary.
class _InlineStat extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InlineStat({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(
            icon,
            size: 15,
            color: AppColors.textWhite.withValues(alpha: 0.7),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                color: AppColors.textWhite.withValues(alpha: 0.85),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A titled glass card wrapping a wrap of selectable chips. A leading icon and
/// a one-line hint give each section a clear identity.
class _ChoiceSection extends StatelessWidget {
  final IconData icon;
  final String label;
  final String hint;
  final List<String> items;
  final Map<String, IconData> itemIcons;
  final String selected;
  final ValueChanged<String> onChanged;

  /// Adaptive colors for the current weather scene.
  final Color ink;
  final Color inkMuted;
  final Color cardColor;

  const _ChoiceSection({
    required this.icon,
    required this.label,
    required this.hint,
    required this.items,
    required this.itemIcons,
    required this.selected,
    required this.onChanged,
    required this.ink,
    required this.inkMuted,
    required this.cardColor,
  });

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: AppRadii.xl,
      blur: AppBlur.medium,
      color: cardColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: AppColors.primaryPurple.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Icon(icon, color: AppColors.textWhite, size: 20),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      hint,
                      style: TextStyle(color: inkMuted, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          // LayoutBuilder gives each chip a hard max width (the card's content
          // width) so a long label + icon can never exceed the row — the chip
          // shrinks its label instead of overflowing.
          LayoutBuilder(
            builder: (context, constraints) {
              return Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: items.map((item) {
                  return _ChoiceChip(
                    label: item,
                    icon: itemIcons[item],
                    selected: item == selected,
                    onTap: () => onChanged(item),
                    ink: ink,
                    maxWidth: constraints.maxWidth,
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// A pill chip with an optional icon. Selected chips get the app's purple
/// gradient and a soft glow; unselected ones stay as faint outlined glass.
class _ChoiceChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  /// Ink color of the surrounding scene, used for the unselected (outlined)
  /// state so the chip reads on both light and dark cards.
  final Color ink;

  /// Hard cap on the chip's width (the card's content width) so its label can
  /// never push the chip past the row edge.
  final double maxWidth;

  const _ChoiceChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.ink,
    required this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    // Selected chips keep the purple gradient + white; unselected chips take the
    // scene ink so they stay legible on a light or dark card.
    final Color contentColor = selected
        ? AppColors.textWhite
        : ink.withValues(alpha: 0.85);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: AppDurations.fast,
          curve: Curves.easeInOut,
          constraints: BoxConstraints(maxWidth: maxWidth, minHeight: 44),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: selected
                ? const LinearGradient(
                    colors: [AppColors.primaryPurple, AppColors.accentPurple],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: selected ? null : ink.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(
              color: selected
                  ? Colors.transparent
                  : ink.withValues(alpha: 0.28),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.primaryPurple.withValues(alpha: 0.45),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: contentColor),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: contentColor,
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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

/// The thermostat control shown when a heating/cooling system is selected: a
/// circular target-temperature dial plus a "turned on at" time picker, tinted
/// to the active system (cool blues for AC, warm oranges for a heater).
class ThermostatMockup extends ConsumerStatefulWidget {
  final String climateSystem;
  final double targetTemp;
  final TimeOfDay? startTime;
  final ValueChanged<double> onTempChanged;
  final VoidCallback onSelectTime;
  final Color cardColor;

  const ThermostatMockup({
    super.key,
    required this.climateSystem,
    required this.targetTemp,
    required this.startTime,
    required this.onTempChanged,
    required this.onSelectTime,
    required this.cardColor,
  });

  @override
  ConsumerState<ThermostatMockup> createState() => _ThermostatMockupState();
}

class _ThermostatMockupState extends ConsumerState<ThermostatMockup> {
  // Mirrors the dial while it is being dragged. The parent deliberately skips
  // setState on every frame, so this is what keeps the screen-reader value (and
  // nothing else) in step with the handle.
  late final ValueNotifier<double> _liveTemp = ValueNotifier<double>(
    widget.targetTemp,
  );

  @override
  void didUpdateWidget(covariant ThermostatMockup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetTemp != widget.targetTemp) {
      _liveTemp.value = widget.targetTemp;
    }
  }

  @override
  void dispose() {
    _liveTemp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final climateSystem = widget.climateSystem;
    if (climateSystem == 'None') return const SizedBox.shrink();

    // The dial works in Celsius (what the model expects) and is labelled in
    // whichever unit the user picked.
    final TempUnit unit = ref.watch(tempUnitProvider);
    final bool isAC = climateSystem == 'Air Conditioner';
    final List<Color> accent = isAC
        ? const [Colors.cyanAccent, Colors.blueAccent]
        : const [Colors.orangeAccent, Colors.deepOrange];
    final IconData icon = isAC ? Icons.ac_unit : Icons.local_fire_department;
    final double minTemp = isAC ? _kAcMinTemp : _kHeaterMinTemp;

    return GlassContainer(
      borderRadius: AppRadii.xl,
      blur: AppBlur.medium,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      // A translucent dark glass so the blurred scene shows through, while the
      // strong blur keeps the white dial/labels legible on bright backgrounds.
      color: widget.cardColor,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: accent.first, size: 24),
              const SizedBox(width: AppSpacing.sm),
              Text(
                climateSystem,
                style: const TextStyle(
                  color: AppColors.textWhite,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          // The circular slider is a custom pan control with no built-in
          // semantics; announce its label and current value to screen readers,
          // and keep that value live as the handle moves.
          ValueListenableBuilder<double>(
            valueListenable: _liveTemp,
            builder: (context, live, child) => Semantics(
              slider: true,
              label: '$climateSystem target temperature',
              value: formatTemp(live, unit),
              child: child,
            ),
            child: SleekCircularSlider(
              min: minTemp,
              max: _kMaxTemp,
              initialValue: widget.targetTemp,
              appearance: CircularSliderAppearance(
                size: 200,
                customWidths: CustomSliderWidths(
                  trackWidth: 10,
                  progressBarWidth: 15,
                  handlerSize: 12,
                ),
                customColors: CustomSliderColors(
                  trackColor: AppColors.textWhite.withValues(alpha: 0.1),
                  progressBarColors: accent,
                  hideShadow: true,
                  dotColor: AppColors.textWhite,
                ),
                infoProperties: InfoProperties(
                  mainLabelStyle: const TextStyle(
                    color: AppColors.textWhite,
                    fontSize: 48,
                    fontWeight: FontWeight.w200,
                  ),
                  modifier: (double value) => formatTemp(value, unit),
                ),
              ),
              onChange: (value) {
                _liveTemp.value = value;
                widget.onTempChanged(value);
              },
            ),
          ),
          Text(
            AppStrings.targetTempLabel,
            style: TextStyle(
              color: AppColors.textWhite.withValues(alpha: 0.6),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              AppStrings.turnedOnPrompt,
              style: TextStyle(
                color: AppColors.textWhite.withValues(alpha: 0.7),
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            onTap: widget.onSelectTime,
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg,
              ),
              decoration: BoxDecoration(
                color: AppColors.textWhite.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(
                  color: AppColors.textWhite.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.startTime != null
                        ? widget.startTime!.format(context)
                        : AppStrings.selectStartTime,
                    style: const TextStyle(
                      color: AppColors.textWhite,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Icon(Icons.access_time_rounded, color: accent.first),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
