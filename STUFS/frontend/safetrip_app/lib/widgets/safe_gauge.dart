// lib/widgets/safe_gauge.dart
import 'dart:math';
import 'package:flutter/material.dart';

class SafeGauge extends StatelessWidget {
  final double value; // 0.0 - 1.0
  final double size;

  const SafeGauge({super.key, required this.value, this.size = 120});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1 / 1.2,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final gaugeSize = min(constraints.maxWidth, size);
          final gaugeHeight = gaugeSize / 1.2;

          return SizedBox(
            width: gaugeSize,
            height: gaugeHeight,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size(gaugeSize, gaugeHeight),
                  painter: _GaugePainter(value: value),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        (value * 10).toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        value >= 0.7 ? 'Good' : (value >= 0.4 ? 'Moderate' : 'Unsafe'),
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.8),
                        ),
                      )
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double value;
  _GaugePainter({required this.value});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.width / 2;

    final backgroundPaint = Paint()
      ..color = Colors.white10
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    final progressPaint = Paint()
      ..shader = const SweepGradient(
        startAngle: -3.14,
        endAngle: 0,
        colors: [
          Color(0xFFE53935),
          Color(0xFFFFB020),
          Color(0xFF00C853),
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;

    const start = -3.14; // -180deg
    final sweep = 3.14 * value; // up to 180deg

    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), start, 3.14, false, backgroundPaint);
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), start, sweep, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
