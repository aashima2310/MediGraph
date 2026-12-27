import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'motion.dart';

class ScanLine extends StatelessWidget {
  const ScanLine({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      Positioned.fill(
        child: IgnorePointer(
          child: MotionLoop(
            duration: AppMotion.pulse,
            builder: (context, progress) => CustomPaint(
              painter: _ScanPainter(1 - (2 * progress - 1).abs()),
            ),
          ),
        ),
      ),
    ],
  );
}

class _ScanPainter extends CustomPainter {
  const _ScanPainter(this.position);
  final double position;
  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * position;
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = AppColors.teal.withValues(alpha: .75)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_ScanPainter oldDelegate) =>
      position != oldDelegate.position;
}

class VoiceWaveform extends StatelessWidget {
  const VoiceWaveform({super.key, this.active = true});
  final bool active;
  @override
  Widget build(BuildContext context) => MotionLoop(
    duration: AppMotion.waveform,
    builder: (context, progress) => CustomPaint(
      size: const Size(double.infinity, 48),
      painter: _WavePainter(active ? progress : 0, active),
    ),
  );
}

class _WavePainter extends CustomPainter {
  const _WavePainter(this.progress, this.active);
  final double progress;
  final bool active;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.pink
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final count = math.max(1, (size.width / 7).floor());
    for (var i = 0; i < count; i++) {
      final x = (i + .5) * size.width / count;
      final amplitude = active
          ? 5 + 16 * (math.sin(i * .8 + progress * 2 * math.pi).abs())
          : 3.0;
      canvas.drawLine(
        Offset(x, size.height / 2 - amplitude),
        Offset(x, size.height / 2 + amplitude),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) =>
      progress != oldDelegate.progress || active != oldDelegate.active;
}

/// Positions are relative to the canvas, with each coordinate in the range 0–1.
class GraphLinks extends StatelessWidget {
  const GraphLinks({super.key, required this.nodes, required this.links});
  final List<Offset> nodes;
  final List<(int, int)> links;
  @override
  Widget build(BuildContext context) => MotionLoop(
    duration: AppMotion.links,
    builder: (context, progress) => CustomPaint(
      painter: _GraphPainter(nodes, links, progress),
      child: const SizedBox.expand(),
    ),
  );
}

class _GraphPainter extends CustomPainter {
  const _GraphPainter(this.nodes, this.links, this.progress);
  final List<Offset> nodes;
  final List<(int, int)> links;
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    Offset point(int i) =>
        Offset(nodes[i].dx * size.width, nodes[i].dy * size.height);
    final paint = Paint()
      ..color = AppColors.violet
      ..strokeWidth = 2;
    for (final (a, b) in links) {
      if (a < 0 || b < 0 || a >= nodes.length || b >= nodes.length) continue;
      final start = point(a);
      final delta = point(b) - start;
      final length = delta.distance;
      if (length == 0) continue;
      final direction = delta / length;
      for (double d = -12 + progress * 12; d < length; d += 12) {
        canvas.drawLine(
          start + direction * math.max(0, d),
          start + direction * math.min(length, d + 6).clamp(0, length),
          paint,
        );
      }
    }
    for (var i = 0; i < nodes.length; i++) {
      canvas.drawCircle(point(i), 5, paint);
    }
  }

  @override
  bool shouldRepaint(_GraphPainter oldDelegate) =>
      nodes != oldDelegate.nodes ||
      links != oldDelegate.links ||
      progress != oldDelegate.progress;
}

class DrawingChart extends StatelessWidget {
  const DrawingChart({super.key, required this.values});
  final List<double> values;
  @override
  Widget build(BuildContext context) => _DrawAnimation(
    builder: (progress) => CustomPaint(
      painter: _ChartPainter(values, progress),
      child: const SizedBox.expand(),
    ),
  );
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter(this.values, this.progress);
  final List<double> values;
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || values.any((v) => !v.isFinite)) return;
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = high == low
          ? size.height / 2
          : size.height * (1 - (values[i] - low) / (high - low));
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final paint = Paint()
      ..color = AppColors.violet
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter oldDelegate) =>
      values != oldDelegate.values || progress != oldDelegate.progress;
}

class DrawingRing extends StatelessWidget {
  const DrawingRing({super.key, required this.value});
  final double value;
  @override
  Widget build(BuildContext context) => _DrawAnimation(
    builder: (progress) => CustomPaint(
      painter: _RingPainter(value.clamp(0.0, 1.0) * progress),
      child: const SizedBox.expand(),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.value);
  final double value;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: math.max(0, size.shortestSide / 2 - 5),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..color = AppColors.navActive;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint);
    paint.color = AppColors.violet;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, paint);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => value != oldDelegate.value;
}

class _DrawAnimation extends StatelessWidget {
  const _DrawAnimation({required this.builder});
  final Widget Function(double) builder;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.draw,
    curve: Curves.easeOutCubic,
    builder: (context, value, _) => builder(value),
  );
}
