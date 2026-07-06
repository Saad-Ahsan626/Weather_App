import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_colors.dart';

class CustomBottomNav extends StatelessWidget {
  const CustomBottomNav({super.key});

  @override
  Widget build(BuildContext context) {
    final responsivescreen = MediaQuery.of(context).size;
    final double height = responsivescreen.height;

    return Container(
      height: height * 0.08,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.transparent,
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            icon: const Icon(
              CupertinoIcons.location_solid,
              color: AppColors.textWhite,
              size: 28,
            ),
            onPressed: () {},
          ),
          Container(
            height: 56,
            width: 56,
            decoration: BoxDecoration(
              color: AppColors.textWhite,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryPurple.withValues(alpha: 0.5),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: const Icon(
              CupertinoIcons.add,
              color: AppColors.primaryPurple,
              size: 32,
            ),
          ),
          IconButton(
            icon: const Icon(
              CupertinoIcons.list_bullet,
              color: AppColors.textWhite,
              size: 28,
            ),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}
