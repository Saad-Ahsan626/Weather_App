import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/data/view_model/room_temp_view_model.dart';

class RoomTempScreen extends ConsumerStatefulWidget {
  final double outdoorTemp;
  const RoomTempScreen({super.key, required this.outdoorTemp});

  @override
  ConsumerState<RoomTempScreen> createState() => _RoomTempScreenState();
}

class _RoomTempScreenState extends ConsumerState<RoomTempScreen> {
  String _roomSize = 'Medium';
  String _sunlight = 'Shaded';
  String _climateSystem = 'None';
  double _targetTemp = 24.0;
  double _runtime = 0.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          'Room Temperature Calculator',
          style: TextStyle(color: Colors.white),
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
                filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
                child: Container(color: Colors.black.withValues(alpha: 0.3)),
              ),
            ),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildGlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Room Size',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            dropdownColor: AppColors.secondaryPurple,
                            initialValue: _roomSize,
                            style: const TextStyle(color: Colors.white),
                            decoration: _inputDecoration(),
                            items: ['Small', 'Medium', 'Large']
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(e),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                setState(() => _roomSize = val!),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildGlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Sunlight Exposure',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            dropdownColor: AppColors.secondaryPurple,
                            initialValue: _sunlight,
                            style: const TextStyle(color: Colors.white),
                            decoration: _inputDecoration(),
                            items: ['Direct Sun', 'Shaded', 'Night']
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(e),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                setState(() => _sunlight = val!),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildGlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Heating/Cooling',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            dropdownColor: AppColors.secondaryPurple,
                            initialValue: _climateSystem,
                            style: const TextStyle(color: Colors.white),
                            decoration: _inputDecoration(),
                            items: ['Air Conditioner', 'Heater', 'None']
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(e),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              setState(() {
                                _climateSystem = val!;
                                if (_climateSystem == 'Air Conditioner') {
                                  _targetTemp = _targetTemp.clamp(16.0, 30.0);
                                } else if (_climateSystem == 'Heater') {
                                  _targetTemp = _targetTemp.clamp(10.0, 30.0);
                                }
                              });
                            },
                          ),
                        ],
                      ),
                    ),

                    if (_climateSystem != 'None') ...[
                      const SizedBox(height: 16),
                      _buildGlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Temperature: ${_targetTemp.round()}°C',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Slider(
                              value: _targetTemp,
                              min: _climateSystem == 'Air Conditioner'
                                  ? 16.0
                                  : 10.0,
                              max: 30.0,
                              divisions: _climateSystem == 'Air Conditioner'
                                  ? 14
                                  : 20,
                              activeColor: _climateSystem == 'Air Conditioner'
                                  ? Colors.blueAccent
                                  : Colors.orangeAccent,
                              onChanged: (val) =>
                                  setState(() => _targetTemp = val),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Runtime: ${_runtime.round()} mins',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Slider(
                              value: _runtime,
                              min: 0.0,
                              max: 120.0,
                              divisions: 24,
                              activeColor: Colors.white,
                              onChanged: (val) =>
                                  setState(() => _runtime = val),
                            ),
                          ],
                        ),
                      ),
                    ],

                    const SizedBox(height: 32),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accentPurple,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        ref
                            .read(roomTempViewModelProvider.notifier)
                            .calculateRoomTemp(
                              outdoorTemp: widget.outdoorTemp,
                              roomSize: _roomSize,
                              sunlight: _sunlight,
                              climateSystem: _climateSystem,
                              targetTemp: _targetTemp,
                              runtime: _runtime,
                            );
                        Navigator.pushReplacementNamed(context, '/home_screen');
                      },
                      child: const Text(
                        'Calculate Indoor Temp',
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

  Widget _buildGlassCard({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: child,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(12),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.white),
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    );
  }
}
