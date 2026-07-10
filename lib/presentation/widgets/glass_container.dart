import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_dimens.dart';

/// A frosted-glass surface: rounded, blurred backdrop with a translucent fill
/// and a subtle border. This replaces the `ClipRRect + BackdropFilter +
/// Container` block that was previously copy-pasted across most screens.
class GlassContainer extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double blur;
  final EdgeInsetsGeometry padding;

  /// Fill color of the glass. Defaults to a faint white tint; screens that need
  /// a purple-tinted card can pass their own.
  final Color? color;

  /// When null, a default translucent-white border is drawn. Pass
  /// [showBorder] = false to omit it entirely.
  final bool showBorder;

  const GlassContainer({
    super.key,
    required this.child,
    this.borderRadius = AppRadii.lg,
    this.blur = AppBlur.soft,
    this.padding = const EdgeInsets.all(AppSpacing.xl),
    this.color,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color:
                color ??
                Colors.white.withValues(alpha: AppOpacities.glassFill),
            borderRadius: radius,
            border: showBorder
                ? Border.all(
                    color: Colors.white.withValues(
                      alpha: AppOpacities.glassBorder,
                    ),
                  )
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}
