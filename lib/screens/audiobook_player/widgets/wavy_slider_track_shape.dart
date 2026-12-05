import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Keeps the Material track and buffer geometry while replacing its played fill.
class WavySliderTrackShape extends GappedSliderTrackShape {
  const WavySliderTrackShape(this.phase);

  final double phase;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 2,
  }) {
    super.paint(
      context,
      offset,
      parentBox: parentBox,
      sliderTheme: sliderTheme.copyWith(
        activeTrackColor: Colors.transparent,
        disabledActiveTrackColor: Colors.transparent,
      ),
      enableAnimation: enableAnimation,
      textDirection: textDirection,
      thumbCenter: thumbCenter,
      secondaryOffset: secondaryOffset,
      isDiscrete: isDiscrete,
      isEnabled: isEnabled,
      additionalActiveTrackHeight: additionalActiveTrackHeight,
    );

    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final ltr = textDirection == TextDirection.ltr;
    final direction = ltr ? 1.0 : -1.0;
    final origin = ltr ? rect.left : rect.right;
    final gap = sliderTheme.trackGap ?? 0;
    final length =
        ((thumbCenter.dx - origin) * direction - gap).clamp(0.0, rect.width);
    if (length <= 0) return;

    final path = Path()..moveTo(origin, rect.center.dy);
    final steps = (length / 2).ceil();
    for (var i = 1; i <= steps; i++) {
      final distance = length * i / steps;
      // Taper both ends to meet the vertical handle and track edge cleanly.
      final taper = (math.min(distance, length - distance) / 8).clamp(0.0, 1.0);
      final wave = math.sin(2 * math.pi * (distance / 24 - phase));
      path.lineTo(
        origin + direction * distance,
        rect.center.dy + 3 * taper * wave,
      );
    }

    context.canvas.drawPath(
      path,
      Paint()
        ..color = sliderTheme.activeTrackColor!
        ..style = PaintingStyle.stroke
        ..strokeWidth = rect.height
        ..strokeCap = StrokeCap.round,
    );
  }
}
