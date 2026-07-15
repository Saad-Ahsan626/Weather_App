import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_colors.dart';

/// Propagates the current weather scene's accent color down to the forecast and
/// detail cards, so the whole sheet tints to match the weather without threading
/// a color through every intermediate widget.
///
/// Cards read it with [SceneTheme.accentOf]; it falls back to the app's default
/// accent when no [SceneTheme] is present (e.g. in isolation tests).
class SceneTheme extends InheritedWidget {
  final Color accent;

  const SceneTheme({super.key, required this.accent, required super.child});

  static Color accentOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SceneTheme>()?.accent ??
      AppColors.accentPurple;

  @override
  bool updateShouldNotify(SceneTheme oldWidget) => oldWidget.accent != accent;
}
