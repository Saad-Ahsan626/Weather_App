import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/constants/app_strings.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';
import 'package:weather_app/core/utils/room_thermal_model.dart';
import 'package:weather_app/core/utils/routes.dart';
import 'package:weather_app/data/view_model/room_temp_view_model.dart';
import 'package:weather_app/presentation/widgets/glass_container.dart';
import 'package:sleek_circular_slider/sleek_circular_slider.dart';

class RoomTempScreen extends ConsumerStatefulWidget {
  final OutdoorConditions outdoor;
  const RoomTempScreen({super.key, required this.outdoor});

  @override
  ConsumerState<RoomTempScreen> createState() => _RoomTempScreenState();
}

class _RoomTempScreenState extends ConsumerState<RoomTempScreen> {
  String _roomSize = 'Medium';
  String _sunlight = 'Shaded';
  String _climateSystem = 'None';
  double _targetTemp = 24.0;
  TimeOfDay? _startTime;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            AppStrings.roomTempTitle,
            style: TextStyle(color: Colors.white),
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SizedBox(
        width: double.infinity,
        height: MediaQuery.sizeOf(context).height,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/background.png',
                fit: BoxFit.cover,
              ),
            ),
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(color: Colors.black.withValues(alpha: 0.25)),
              ),
            ),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildChoiceSection(
                      label: AppStrings.roomSizeLabel,
                      items: AppStrings.roomSizes,
                      selectedValue: _roomSize,
                      onChanged: (val) => setState(() => _roomSize = val),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _buildChoiceSection(
                      label: AppStrings.sunlightLabel,
                      items: AppStrings.sunlightOptions,
                      selectedValue: _sunlight,
                      onChanged: (val) => setState(() => _sunlight = val),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    _buildChoiceSection(
                      label: AppStrings.climateLabel,
                      items: AppStrings.climateOptions,
                      selectedValue: _climateSystem,
                      onChanged: (val) {
                        setState(() {
                          _climateSystem = val;
                          if (_climateSystem == 'Air Conditioner') {
                            _targetTemp = _targetTemp.clamp(16.0, 30.0);
                          } else if (_climateSystem == 'Heater') {
                            _targetTemp = _targetTemp.clamp(10.0, 30.0);
                          }
                        });
                      },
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
                              begin: const Offset(0.0, 0.2),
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
                              padding: const EdgeInsets.only(top: 16.0),
                              child: ThermostatMockup(
                                climateSystem: _climateSystem,
                                targetTemp: _targetTemp,
                                startTime: _startTime,
                                onTempChanged: (val) =>
                                    setState(() => _targetTemp = val),
                                onSelectTime: () async {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime: _startTime ?? TimeOfDay.now(),
                                  );
                                  if (time != null) {
                                    setState(() => _startTime = time);
                                  }
                                },
                              ),
                            ),
                    ),
                    const SizedBox(height: AppSpacing.xxxl),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentPurple,
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.lg,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                      ),
                      onPressed: () {
                        // Assume the system has been running ~1 hour when the
                        // user hasn't specified a start time, so AC/Heater still
                        // show a meaningful (and distinct) effect.
                        double calculatedRuntime = 60.0;
                        if (_startTime != null) {
                          final now = TimeOfDay.now();
                          final int currentMinutes =
                              now.hour * 60 + now.minute;
                          final int startMinutes =
                              _startTime!.hour * 60 + _startTime!.minute;
                          final int diff = currentMinutes - startMinutes;
                          // A start time later than "now" means a future (or
                          // mistaken) pick. Treat it as just switched on rather
                          // than wrapping to ~24h, which would falsely report
                          // the room at full HVAC steady state.
                          calculatedRuntime = diff < 0 ? 0.0 : diff.toDouble();
                        }

                        ref
                            .read(roomTempViewModelProvider.notifier)
                            .calculateRoomTemp(
                              outdoor: widget.outdoor,
                              roomSize: _roomSize,
                              sunlight: _sunlight,
                              climateSystem: _climateSystem,
                              targetTemp: _targetTemp,
                              runtimeMinutes: calculatedRuntime,
                            );
                        Navigator.pushReplacementNamed(
                          context,
                          RoutesName.homeScreen,
                        );
                      },
                      child: const Text(
                        AppStrings.calculateButton,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A labeled glass card wrapping a row of selectable chips. Replaces three
  /// near-identical inline blocks for room size, sunlight, and climate system.
  Widget _buildChoiceSection({
    required String label,
    required List<String> items,
    required String selectedValue,
    required ValueChanged<String> onChanged,
  }) {
    return GlassContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          AnimatedChoiceRow(
            items: items,
            selectedValue: selectedValue,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class AnimatedChoiceRow extends StatelessWidget {
  final List<String> items;
  final String selectedValue;
  final ValueChanged<String> onChanged;

  const AnimatedChoiceRow({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: items.map((item) {
        final isSelected = item == selectedValue;
        return GestureDetector(
          onTap: () => onChanged(item),
          child: AnimatedContainer(
            duration: AppDurations.fast,
            curve: Curves.easeInOut,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primaryPurple
                  : Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(
                color: isSelected
                    ? Colors.transparent
                    : Colors.white.withValues(alpha: 0.3),
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.primaryPurple.withValues(alpha: 0.5),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : [],
            ),
            child: Text(
              item,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white70,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class ThermostatMockup extends StatelessWidget {
  final String climateSystem;
  final double targetTemp;
  final TimeOfDay? startTime;
  final ValueChanged<double> onTempChanged;
  final VoidCallback onSelectTime;

  const ThermostatMockup({
    super.key,
    required this.climateSystem,
    required this.targetTemp,
    required this.startTime,
    required this.onTempChanged,
    required this.onSelectTime,
  });

  @override
  Widget build(BuildContext context) {
    if (climateSystem == 'None') return const SizedBox.shrink();

    final isAC = climateSystem == 'Air Conditioner';
    final colors = isAC
        ? [Colors.cyanAccent, Colors.blueAccent]
        : [Colors.orangeAccent, Colors.deepOrange];

    final icon = isAC ? Icons.ac_unit : Icons.local_fire_department;
    final minTemp = isAC ? 16.0 : 10.0;

    return GlassContainer(
      borderRadius: AppRadii.xl,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: colors.first, size: 28),
                  const SizedBox(width: 8),
                  Text(
                    climateSystem,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              SleekCircularSlider(
                min: minTemp,
                max: 30.0,
                initialValue: targetTemp,
                appearance: CircularSliderAppearance(
                  size: 200,
                  customWidths: CustomSliderWidths(
                    trackWidth: 10,
                    progressBarWidth: 15,
                    handlerSize: 12,
                  ),
                  customColors: CustomSliderColors(
                    trackColor: Colors.white.withValues(alpha: 0.1),
                    progressBarColors: colors,
                    hideShadow: true,
                    dotColor: Colors.white,
                  ),
                  infoProperties: InfoProperties(
                    mainLabelStyle: const TextStyle(
                      color: Colors.white,
                      fontSize: 48,
                      fontWeight: FontWeight.w200,
                    ),
                    modifier: (double value) {
                      return '${value.round()}°';
                    },
                  ),
                ),
                onChange: onTempChanged,
              ),
              const SizedBox(height: 32),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    AppStrings.turnedOnPrompt,
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  InkWell(
                    onTap: onSelectTime,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            startTime != null
                                ? startTime!.format(context)
                                : AppStrings.selectStartTime,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Icon(Icons.access_time, color: colors.first),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
  }
}
