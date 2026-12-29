import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/theme.dart';
import 'ai_avatar_painter.dart';
import 'hover_info.dart';

enum AiAvatarState { idle, listening, thinking, speaking }

/// Live 60 FPS articulated 2D avatar for the MediGraph AI assistant.
///
/// Smoothly blends between [idle] (breathing + friendly wave), [listening]
/// (attentive tilt + ripples), [thinking] (hand-on-chin + spinning halo),
/// and [speaking] (lip-sync mouth + gesturing hands + voice aura).
class AiAvatar extends StatefulWidget {
  const AiAvatar({
    super.key,
    this.state = AiAvatarState.idle,
    this.size = 112,
    this.assetPath = 'assets/illustrations/medigraph_avatar.png',
    this.showStatusPill = false,
    this.statusLabel,
    this.showHoverInfo = true,
    this.hoverTitle,
    this.hoverSubtitle,
    this.onTap,
  });

  final AiAvatarState state;
  final double size;
  /// Kept for backwards compatibility; character is rendered as a live 2D rig.
  final String assetPath;
  final bool showStatusPill;
  final String? statusLabel;
  final bool showHoverInfo;
  final String? hoverTitle;
  final String? hoverSubtitle;
  final VoidCallback? onTap;

  @override
  State<AiAvatar> createState() => _AiAvatarState();
}

class _AiAvatarState extends State<AiAvatar>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  double _time = 0.0;
  double _wIdle = 1.0;
  double _wListen = 0.0;
  double _wThink = 0.0;
  double _wSpeak = 0.0;

  bool _reduceMotion = false;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _snapWeights();
    _ticker = createTicker(_onTick);
  }

  void _snapWeights() {
    _wIdle = widget.state == AiAvatarState.idle ? 1.0 : 0.0;
    _wListen = widget.state == AiAvatarState.listening ? 1.0 : 0.0;
    _wThink = widget.state == AiAvatarState.thinking ? 1.0 : 0.0;
    _wSpeak = widget.state == AiAvatarState.speaking ? 1.0 : 0.0;
  }

  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _lastElapsed).inMicroseconds / 1e6).clamp(
      0.0,
      0.05,
    );
    _lastElapsed = elapsed;
    final blend = (dt * 7.5).clamp(0.0, 1.0);
    setState(() {
      _time += dt;
      _wIdle += ((widget.state == AiAvatarState.idle ? 1.0 : 0.0) - _wIdle) * blend;
      _wListen += ((widget.state == AiAvatarState.listening ? 1.0 : 0.0) - _wListen) * blend;
      _wThink += ((widget.state == AiAvatarState.thinking ? 1.0 : 0.0) - _wThink) * blend;
      _wSpeak += ((widget.state == AiAvatarState.speaking ? 1.0 : 0.0) - _wSpeak) * blend;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      if (_ticker.isActive) _ticker.stop();
      _snapWeights();
    } else if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(covariant AiAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_reduceMotion && oldWidget.state != widget.state) {
      setState(_snapWeights);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  Color get _primaryColor => switch (widget.state) {
    AiAvatarState.speaking => AppColors.teal,
    AiAvatarState.listening => AppColors.pink,
    AiAvatarState.thinking => AppColors.violet,
    AiAvatarState.idle => AppColors.violet,
  };

  Color get _secondaryColor => switch (widget.state) {
    AiAvatarState.speaking => AppColors.violet,
    AiAvatarState.listening => AppColors.violet,
    AiAvatarState.thinking => AppColors.teal,
    AiAvatarState.idle => AppColors.mint,
  };

  String get _defaultStatusLabel => switch (widget.state) {
    AiAvatarState.speaking => 'Speaking…',
    AiAvatarState.listening => 'Listening…',
    AiAvatarState.thinking => 'Thinking…',
    AiAvatarState.idle => 'MediGraph AI',
  };

  @override
  Widget build(BuildContext context) {
    final outer = widget.size * 1.32;
    final active =
        widget.state == AiAvatarState.speaking ||
        widget.state == AiAvatarState.listening;
    final ripplePhase = (_time * (widget.state == AiAvatarState.speaking ? 1.1 : 0.85)) % 1.0;

    final avatar = SizedBox(
      width: outer,
      height: outer,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (active && !_reduceMotion) ...[
            _RippleRing(
              progress: ripplePhase,
              minSize: widget.size,
              maxSize: outer,
              color: _primaryColor,
            ),
            _RippleRing(
              progress: (ripplePhase + 0.5) % 1.0,
              minSize: widget.size,
              maxSize: outer,
              color: _secondaryColor,
            ),
          ],
          if (widget.state == AiAvatarState.thinking)
            Transform.rotate(
              angle: _time * 4.0,
              child: Container(
                width: widget.size + 10,
                height: widget.size + 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(
                    colors: [
                      AppColors.violet,
                      AppColors.teal,
                      AppColors.pink,
                      AppColors.violet.withValues(alpha: 0.15),
                      AppColors.violet,
                    ],
                  ),
                ),
              ),
            ),
          Container(
            width: widget.size + 6,
            height: widget.size + 6,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_primaryColor, _secondaryColor],
              ),
              boxShadow: [
                BoxShadow(
                  color: _primaryColor.withValues(
                    alpha: active ? 0.34 : 0.18,
                  ),
                  blurRadius: active ? 22 : 12,
                  spreadRadius: active ? 2 : 0,
                ),
              ],
            ),
            child: ClipOval(
              child: Semantics(
                label: 'MediGraph AI assistant avatar',
                child: CustomPaint(
                  size: Size.square(widget.size),
                  painter: AiAvatarPainter(
                    pose: AvatarPose(
                      time: _time,
                      speakWeight: _wSpeak,
                      listenWeight: _wListen,
                      thinkWeight: _wThink,
                      idleWeight: _wIdle,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (active)
            Positioned(
              bottom: (outer - widget.size) / 2 - 4,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: widget.size * 0.08,
                  vertical: widget.size * 0.03,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _primaryColor.withValues(alpha: 0.35),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.ink.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < 5; i++)
                      _EqualizerBar(
                        height:
                            (widget.size * 0.05) +
                            (widget.size * 0.08) *
                                (0.5 +
                                    0.5 *
                                        math.sin(
                                          _time * 12.0 + i * 1.15,
                                        )),
                        width: math.max(2.5, widget.size * 0.026),
                        color: i.isEven ? _primaryColor : _secondaryColor,
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );

    final interactive = MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 160),
        scale: _hovered && !_reduceMotion ? 1.05 : 1.0,
        child: widget.onTap == null
            ? avatar
            : InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.onTap,
                child: avatar,
              ),
      ),
    );

    final withHover = widget.showHoverInfo
        ? HoverInfo(
            content: HoverInfoPanel(
              title: widget.hoverTitle ?? 'MediGraph AI Assistant',
              subtitle:
                  widget.hoverSubtitle ??
                  switch (widget.state) {
                    AiAvatarState.speaking =>
                      'Speaking your answer aloud with Bulbul voice.',
                    AiAvatarState.listening =>
                      'Listening to your question in English or Hindi.',
                    AiAvatarState.thinking =>
                      'Checking your uploaded reports and citations.',
                    AiAvatarState.idle =>
                      'Ask by voice or text. Every patient value cites the exact report page.',
                  },
              badge: switch (widget.state) {
                AiAvatarState.speaking => 'speaking',
                AiAvatarState.listening => 'listening',
                AiAvatarState.thinking => 'thinking',
                AiAvatarState.idle => 'ready',
              },
              badgeColor: _primaryColor,
              icon: Icons.auto_awesome_rounded,
              footer: widget.onTap != null ? 'Tap to interact' : null,
            ),
            child: interactive,
          )
        : interactive;

    if (!widget.showStatusPill) return withHover;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        withHover,
        const SizedBox(height: 6),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: _primaryColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: _primaryColor.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _primaryColor,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                widget.statusLabel ?? _defaultStatusLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RippleRing extends StatelessWidget {
  const _RippleRing({
    required this.progress,
    required this.minSize,
    required this.maxSize,
    required this.color,
  });

  final double progress;
  final double minSize;
  final double maxSize;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final size = minSize + (maxSize - minSize) * progress;
    final opacity = (1.0 - progress).clamp(0.0, 1.0) * 0.48;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color.withValues(alpha: opacity), width: 2.5),
        color: color.withValues(alpha: opacity * 0.2),
      ),
    );
  }
}

class _EqualizerBar extends StatelessWidget {
  const _EqualizerBar({
    required this.height,
    required this.width,
    required this.color,
  });

  final double height;
  final double width;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    margin: const EdgeInsets.symmetric(horizontal: 1.5),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(999),
    ),
  );
}
