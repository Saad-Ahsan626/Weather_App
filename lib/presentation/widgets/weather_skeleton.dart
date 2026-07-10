import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_dimens.dart';

/// Wraps its child in a horizontally sweeping highlight to signal loading.
/// Used instead of a bare spinner so the placeholder hints at the shape of the
/// content that is about to appear.
class Shimmer extends StatefulWidget {
  final Widget child;
  const Shimmer({super.key, required this.child});

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final double slide = _controller.value * 2 - 1; // -1 -> 1
            return LinearGradient(
              begin: Alignment(slide - 1, 0),
              end: Alignment(slide + 1, 0),
              colors: const [
                Colors.white24,
                Colors.white,
                Colors.white24,
              ],
              stops: const [0.35, 0.5, 0.65],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// A single rounded placeholder block.
class SkeletonBox extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const SkeletonBox({
    super.key,
    required this.width,
    required this.height,
    this.radius = AppRadii.sm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// Placeholder for the current-conditions header (city, temperature, summary).
class HeaderSkeleton extends StatelessWidget {
  const HeaderSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Shimmer(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SkeletonBox(width: 160, height: 24),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(width: 110, height: 52),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(width: 140, height: 18),
        ],
      ),
    );
  }
}

/// Placeholder for the detail sheet (forecast strip + a grid of detail cards).
class SheetSkeleton extends StatelessWidget {
  const SheetSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Shimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SkeletonBox(width: 180, height: 18),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              height: 90,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: 6,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.md),
                itemBuilder: (_, _) => const SkeletonBox(width: 60, height: 90),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const Row(
              children: [
                Expanded(
                  child: SkeletonBox(width: double.infinity, height: 120),
                ),
                SizedBox(width: AppSpacing.md),
                Expanded(
                  child: SkeletonBox(width: double.infinity, height: 120),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
