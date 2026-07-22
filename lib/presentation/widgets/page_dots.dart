import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_colors.dart';
import 'package:weather_app/core/theme/app_dimens.dart';

/// Animated page indicator: the active page is a widened pill, the rest stay
/// small dots. Shared by the onboarding tour and the home screen's city pager,
/// with the colors passed in so it reads on any background.
class PageDots extends StatelessWidget {
  final int count;
  final int index;

  /// Color of the active (widened) dot.
  final Color activeColor;

  /// Color of the inactive dots. Defaults to a faded white.
  final Color? inactiveColor;

  const PageDots({
    super.key,
    required this.count,
    required this.index,
    required this.activeColor,
    this.inactiveColor,
  });

  @override
  Widget build(BuildContext context) {
    final Color inactive =
        inactiveColor ?? AppColors.textWhite.withValues(alpha: 0.3);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final bool active = i == index;
        return AnimatedContainer(
          duration: AppDurations.fast,
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 8,
          width: active ? 24 : 8,
          decoration: BoxDecoration(
            color: active ? activeColor : inactive,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}
