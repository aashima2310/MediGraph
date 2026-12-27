import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Repeats only while motion is enabled and the subtree is on screen.
class MotionLoop extends StatefulWidget {
  const MotionLoop({super.key, required this.duration, required this.builder});
  final Duration duration;
  final Widget Function(BuildContext context, double progress) builder;

  @override
  State<MotionLoop> createState() => _MotionLoopState();
}

class _MotionLoopState extends State<MotionLoop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || !TickerMode.of(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant MotionLoop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
      if (_controller.isAnimating) _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => widget.builder(context, _controller.value),
  );
}

class SlideInCard extends StatelessWidget {
  const SlideInCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.entry,
    curve: Curves.easeOutCubic,
    child: child,
    builder: (context, value, child) => Transform.translate(
      offset: Offset(0, (1 - value) * 16),
      child: Opacity(opacity: value, child: child),
    ),
  );
}
