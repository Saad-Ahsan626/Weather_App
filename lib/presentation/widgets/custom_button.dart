import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_colors.dart';

class CustomButton extends StatefulWidget {
  final VoidCallback onPressed;

  const CustomButton({super.key, required this.onPressed});

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton> {
  bool isPressed = false;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        shape: const CircleBorder(),
        foregroundColor: AppColors.primaryPurple,
      ),
      onPressed: () {
        setState(() {
          isPressed = !isPressed;
        });
        widget.onPressed();
      },
      child: const Icon(Icons.add, color: AppColors.primaryPurple, size: 20),
    );
  }
}
