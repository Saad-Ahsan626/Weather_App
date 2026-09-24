import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:weather_app/core/theme/app_colors.dart';

/// Fraction of daytime elapsed between [sunrise] and [sunset] (formatted like
/// "05:28 AM" / "07:25 PM"). Falls back to a mid-morning default when the times
/// can't be parsed. Clamped to [0, 1].
double sunProgress(String sunrise, String sunset) {
  final rise = _parseMinutes(sunrise);
  final set = _parseMinutes(sunset);
  if (rise == null || set == null || set <= rise) return 0.35;
  final now = TimeOfDay.now();
  final nowMin = now.hour * 60 + now.minute;
  return ((nowMin - rise) / (set - rise)).clamp(0.0, 1.0);
}

/// The 8-point compass label for a meteorological wind direction in degrees
/// (0 = N, 90 = E). Used for the wind card's screen-reader value.
String cardinalFromDegrees(int deg) {
  const dirs = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
  final normalized = ((deg % 360) + 360) % 360;
  return dirs[(normalized / 45).round() % 8];
}

int? _parseMinutes(String time) {
  final parts = time.trim().split(' ');
  if (parts.length != 2) return null;
  final hm = parts[0].split(':');
  if (hm.length != 2) return null;
  final h = int.tryParse(hm[0]);
  final m = int.tryParse(hm[1]);
  if (h == null || m == null) return null;
  final isPm = parts[1].toUpperCase() == 'PM';
  var hour = h % 12;
  if (isPm) hour += 12;
  return hour * 60 + m;
}

/// Compass dial with a needle pointing in the wind's direction and the speed in
/// the centre. [degree] is the meteorological wind direction (0 = N, 90 = E).
class WindCompass extends StatelessWidget {
  final String speedLabel;
  final int degree;

  const WindCompass({
    super.key,
    required this.speedLabel,
    required this.degree,
  });

  @override
  Widget build(BuildContext context) {
    // The dial is painted on a raw canvas, so expose the speed + direction to
    // screen readers (which can't read a CustomPaint) as a single spoken value.
    return Semantics(
      container: true,
      label: 'Wind',
      value:
          '${speedLabel.replaceAll('\n', ' ')}, '
          'direction ${cardinalFromDegrees(degree)}',
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: CustomPaint(
            painter: _WindCompassPainter(
              // Canvas text ignores text scaling unless it is passed in;
              // clamped because these labels sit in a fixed-size dial.
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.3),
              degree: degree,
              speedLabel: speedLabel,
            ),
          ),
        ),
      ),
    );
  }
}

class _WindCompassPainter extends CustomPainter {
  final int degree;
  final String speedLabel;
  final TextScaler textScaler;

  _WindCompassPainter({
    required this.degree,
    required this.speedLabel,
    required this.textScaler,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 10;

    // Outer ring.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.25),
    );

    // Cardinal labels.
    const labels = {0: 'N', 90: 'E', 180: 'S', 270: 'W'};
    labels.forEach((deg, text) {
      final angle = deg * math.pi / 180;
      final pos =
          center + Offset(math.sin(angle), -math.cos(angle)) * (radius - 9);
      _drawText(
        canvas,
        text,
        pos,
        color: Colors.white.withValues(alpha: 0.5),
        fontSize: 9,
        bold: true,
      );
    });

    // Needle: a two-tone compass pointer aligned to the wind direction.
    final angle = degree * math.pi / 180;
    final dir = Offset(math.sin(angle), -math.cos(angle));
    final perp = Offset(-dir.dy, dir.dx);
    final tip = center + dir * (radius - 6);
    final tail = center - dir * (radius - 6);
    final baseHalf = perp * 5;

    final accent = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo((center + baseHalf).dx, (center + baseHalf).dy)
      ..lineTo((center - baseHalf).dx, (center - baseHalf).dy)
      ..close();
    canvas.drawPath(accent, Paint()..color = AppColors.rainBlue);

    final back = Path()
      ..moveTo(tail.dx, tail.dy)
      ..lineTo((center + baseHalf).dx, (center + baseHalf).dy)
      ..lineTo((center - baseHalf).dx, (center - baseHalf).dy)
      ..close();
    canvas.drawPath(
      back,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );

    // Centre puck + speed label on top of the needle.
    canvas.drawCircle(
      center,
      radius * 0.42,
      Paint()..color = AppColors.secondaryPurple.withValues(alpha: 0.9),
    );
    _drawText(
      canvas,
      speedLabel,
      center,
      color: Colors.white,
      fontSize: 12,
      bold: true,
      multiline: true,
    );
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    required double fontSize,
    bool bold = false,
    bool multiline = false,
  }) {
    final tp = TextPainter(
      // Canvas text doesn't inherit text scaling; clamped because these labels
      // sit inside fixed-size dials.
      textScaler: textScaler,
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
          height: 1.1,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_WindCompassPainter old) =>
      old.textScaler != textScaler ||
      old.degree != degree ||
      old.speedLabel != speedLabel;
}

/// Radial tick gauge marking the current barometric pressure on a
/// 950–1050 hPa scale, with the value in the centre.
class PressureGauge extends StatelessWidget {
  final int pressure;
  const PressureGauge({super.key, required this.pressure});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Barometric pressure',
      value: '$pressure hectopascals',
      child: Center(
        child: AspectRatio(
          aspectRatio: 1,
          child: CustomPaint(
            painter: _PressureGaugePainter(
              pressure: pressure,
              textScaler: MediaQuery.textScalerOf(
                context,
              ).clamp(maxScaleFactor: 1.3),
            ),
          ),
        ),
      ),
    );
  }
}

class _PressureGaugePainter extends CustomPainter {
  final int pressure;
  final TextScaler textScaler;
  _PressureGaugePainter({required this.pressure, required this.textScaler});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 4;
    const ticks = 44;
    final fraction = ((pressure - 950) / 100).clamp(0.0, 1.0);
    final activeTick = (fraction * ticks).round();

    for (var i = 0; i < ticks; i++) {
      final angle = -math.pi / 2 + (i / ticks) * 2 * math.pi;
      final dir = Offset(math.cos(angle), math.sin(angle));
      final outer = center + dir * radius;
      final inner = center + dir * (radius - 8);
      final isActive = i == activeTick;
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..strokeWidth = isActive ? 3 : 1.4
          ..strokeCap = StrokeCap.round
          ..color = isActive
              ? AppColors.rainBlue
              : Colors.white.withValues(alpha: 0.22),
      );
    }

    final tp = TextPainter(
      text: TextSpan(
        children: [
          TextSpan(
            text: '$pressure\n',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              height: 1.1,
            ),
          ),
          TextSpan(
            text: 'hPa',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 10,
            ),
          ),
        ],
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_PressureGaugePainter old) =>
      old.pressure != pressure || old.textScaler != textScaler;
}

/// Sun-path arc with a marker showing how far through the day it is between
/// [sunrise] and [sunset]. [progress] is 0 at sunrise, 1 at sunset.
class SunriseArc extends StatelessWidget {
  final double progress;
  const SunriseArc({super.key, required this.progress});

  @override
  Widget build(BuildContext context) {
    final double clamped = progress.clamp(0.0, 1.0);
    return Semantics(
      container: true,
      label: 'Sun path',
      value: '${(clamped * 100).round()} percent of daylight elapsed',
      child: CustomPaint(
        painter: _SunriseArcPainter(progress: clamped),
        size: const Size(double.infinity, 44),
      ),
    );
  }
}

class _SunriseArcPainter extends CustomPainter {
  final double progress;
  _SunriseArcPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final horizonY = size.height - 6;
    final start = Offset(4, horizonY);
    final end = Offset(size.width - 4, horizonY);
    final control = Offset(size.width / 2, -size.height * 0.4);

    // Horizon line.
    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.2)
        ..strokeWidth = 1,
    );

    // Sun path (quadratic bezier).
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.rainBlue.withValues(alpha: 0.7),
    );

    // Sun position along the curve.
    final t = progress;
    final mt = 1 - t;
    final sun = Offset(
      mt * mt * start.dx + 2 * mt * t * control.dx + t * t * end.dx,
      mt * mt * start.dy + 2 * mt * t * control.dy + t * t * end.dy,
    );
    canvas.drawCircle(
      sun,
      7,
      Paint()..color = AppColors.rainBlue.withValues(alpha: 0.3),
    );
    canvas.drawCircle(sun, 4, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_SunriseArcPainter old) => old.progress != progress;
}
