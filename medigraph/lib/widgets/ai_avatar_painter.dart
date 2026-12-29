import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Smoothly blended animation pose values for the MediGraph 2D character rig.
class AvatarPose {
  const AvatarPose({
    required this.time,
    required this.speakWeight,
    required this.listenWeight,
    required this.thinkWeight,
    required this.idleWeight,
  });

  final double time;
  final double speakWeight;
  final double listenWeight;
  final double thinkWeight;
  final double idleWeight;
}

/// Draws an expressive, articulated 2D MediGraph AI assistant character with:
/// - Breathing shoulders & torso
/// - Swaying ponytail & head tilt/nod
/// - Natural periodic blinking & eye gaze
/// - Multi-shape animated mouth (lip-sync when speaking)
/// - Articulated left & right arms + open/waving/thinking hands
class AiAvatarPainter extends CustomPainter {
  const AiAvatarPainter({required this.pose});

  final AvatarPose pose;

  static const _skinLight = Color(0xFFF3C3A3);
  static const _skinMid = Color(0xFFE6AC86);
  static const _skinShadow = Color(0xFFD28F6B);
  static const _hairDark = Color(0xFF1F162B);
  static const _hairHighlight = Color(0xFF473663);
  static const _shirtLight = Color(0xFF7B63F6);
  static const _shirtMid = Color(0xFF5B3DF5);
  static const _shirtDark = Color(0xFF4228C4);
  static const _blush = Color(0xFFFF7C9A);
  static const _lip = Color(0xFFC96A6E);

  double _blinkFactor(double t) {
    final cycle = t % 3.6;
    if (cycle < 3.35) return 0.0;
    final p = (cycle - 3.35) / 0.25;
    return math.sin(p * math.pi).clamp(0.0, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    // Normalize coordinate space to 200 x 200 centered at (100, 100).
    canvas.scale(s / 200.0, s / 200.0);

    final t = pose.time;
    final speak = pose.speakWeight;
    final listen = pose.listenWeight;
    final think = pose.thinkWeight;
    final idle = pose.idleWeight;

    // Background soft lavender-to-white circular backdrop.
    final bgPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.3),
        radius: 1.05,
        colors: [Color(0xFFFFFFFF), Color(0xFFEDE9FE), Color(0xFFE0D7FF)],
      ).createShader(const Rect.fromLTWH(0, 0, 200, 200));
    canvas.drawRect(const Rect.fromLTWH(0, 0, 200, 200), bgPaint);

    // Subtle floating glow accents behind character.
    final glowColor = Color.lerp(
      AppColors.violet,
      AppColors.teal,
      speak.clamp(0.0, 1.0),
    )!;
    canvas.drawCircle(
      Offset(42 + math.sin(t * 1.1) * 4, 52 + math.cos(t * 0.9) * 4),
      20,
      Paint()..color = glowColor.withValues(alpha: 0.12),
    );
    canvas.drawCircle(
      Offset(158 + math.cos(t * 0.8) * 5, 62 + math.sin(t * 1.2) * 4),
      16,
      Paint()..color = AppColors.pink.withValues(alpha: 0.11 + listen * 0.08),
    );

    // Motion parameters blended across states.
    final breath = math.sin(t * 2.1) * (1.8 + speak * 1.2);
    final headTilt =
        math.sin(t * 1.3) * 0.03 * idle +
        0.095 * listen +
        math.sin(t * 3.1) * 0.025 * listen +
        -0.065 * think +
        math.sin(t * 4.2) * 0.055 * speak;
    final headBob =
        math.sin(t * 2.1) * 1.4 * idle +
        math.sin(t * 6.5) * 2.4 * speak +
        math.sin(t * 3.0) * 1.2 * listen;

    final blink = _blinkFactor(t);
    final eyeGazeX = think * 2.6 + math.sin(t * 1.4) * 1.0 * speak;
    final eyeGazeY = -think * 2.4 + math.sin(t * 2.0) * 0.4 * listen;

    // 1. Torso & Shoulders
    _drawTorso(canvas, breath, speak, think);

    // 2. Back hair / ponytail (sways slightly opposite to head tilt)
    canvas.save();
    canvas.translate(100, 114 + headBob);
    canvas.rotate(headTilt * 0.7);
    _drawPonytail(canvas, t, headTilt);
    canvas.restore();

    // 3. Neck & Head group
    canvas.save();
    canvas.translate(100, 114 + headBob);
    canvas.rotate(headTilt);
    _drawNeckAndHead(
      canvas,
      t: t,
      blink: blink,
      eyeGazeX: eyeGazeX,
      eyeGazeY: eyeGazeY,
      speak: speak,
      listen: listen,
      think: think,
    );
    canvas.restore();

    // 4. Articulated Left & Right Arms + Hands (drawn in front of torso)
    _drawRightArm(
      canvas,
      t: t,
      breath: breath,
      speak: speak,
      listen: listen,
      think: think,
      idle: idle,
    );
    _drawLeftArm(
      canvas,
      t: t,
      breath: breath,
      speak: speak,
      listen: listen,
      think: think,
      idle: idle,
    );

    canvas.restore();
  }

  void _drawTorso(Canvas canvas, double breath, double speak, double think) {
    final shoulderY = 144 + breath * 0.5;
    final torsoPath = Path()
      ..moveTo(42, 206)
      ..quadraticBezierTo(44, shoulderY + 6, 70, shoulderY)
      ..lineTo(130, shoulderY)
      ..quadraticBezierTo(156, shoulderY + 6, 158, 206)
      ..close();

    final shirtPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [_shirtLight, _shirtMid, _shirtDark],
      ).createShader(Rect.fromLTWH(40, shoulderY, 120, 68));
    canvas.drawPath(torsoPath, shirtPaint);

    // Mandarin collar + soft V opening.
    final collarPath = Path()
      ..moveTo(81, shoulderY - 2)
      ..quadraticBezierTo(100, shoulderY + 26, 119, shoulderY - 2)
      ..lineTo(123, shoulderY + 8)
      ..quadraticBezierTo(100, shoulderY + 34, 77, shoulderY + 8)
      ..close();
    canvas.drawPath(collarPath, Paint()..color = _shirtDark);

    // Skin V neckline triangle.
    final vNeck = Path()
      ..moveTo(86, shoulderY - 2)
      ..lineTo(114, shoulderY - 2)
      ..lineTo(100, shoulderY + 24)
      ..close();
    canvas.drawPath(vNeck, Paint()..color = _skinMid);

    // Center placket seam.
    canvas.drawLine(
      Offset(100, shoulderY + 24),
      const Offset(100, 206),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.2)
        ..strokeWidth = 1.6,
    );

    // Subtle glowing teal MediGraph pin on left chest (pulses when active).
    final pinGlow = 0.25 + 0.35 * (speak + think).clamp(0.0, 1.0);
    canvas.drawCircle(
      Offset(122, shoulderY + 22),
      6.5,
      Paint()..color = AppColors.teal.withValues(alpha: pinGlow),
    );
    canvas.drawCircle(
      Offset(122, shoulderY + 22),
      4.2,
      Paint()..color = AppColors.teal,
    );
    canvas.drawCircle(
      Offset(121, shoulderY + 21),
      1.3,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  void _drawPonytail(Canvas canvas, double t, double headTilt) {
    final sway = math.sin(t * 2.2) * 3.0 - headTilt * 28;
    final tail = Path()
      ..moveTo(14, -22)
      ..quadraticBezierTo(44, -12, 48 + sway * 0.6, 18)
      ..quadraticBezierTo(52 + sway, 42, 34 + sway, 52)
      ..quadraticBezierTo(30 + sway * 0.4, 24, 10, 4)
      ..close();
    canvas.drawPath(tail, Paint()..color = _hairDark);

    // Hair tie accent matching shirt.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(20, -14), width: 10, height: 14),
      Paint()..color = AppColors.teal,
    );
  }

  void _drawNeckAndHead(
    Canvas canvas, {
    required double t,
    required double blink,
    required double eyeGazeX,
    required double eyeGazeY,
    required double speak,
    required double listen,
    required double think,
  }) {
    // Neck.
    final neckRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-12, 10, 24, 30),
      const Radius.circular(10),
    );
    canvas.drawRRect(neckRect, Paint()..color = _skinShadow);

    // Back hair halo behind head.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -34), width: 92, height: 92),
      Paint()..color = _hairDark,
    );

    // Ears.
    for (final side in const [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(side * 38, -22),
          width: 14,
          height: 20,
        ),
        Paint()..color = _skinMid,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(side * 37.5, -22),
          width: 6,
          height: 10,
        ),
        Paint()..color = _skinShadow.withValues(alpha: 0.5),
      );
      // Tiny subtle pearl ear studs.
      canvas.drawCircle(
        Offset(side * 38, -14),
        2.1,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }

    // Face shape with warm lighting gradient.
    final faceRect = Rect.fromCenter(
      center: const Offset(0, -24),
      width: 76,
      height: 86,
    );
    final facePaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.25, -0.35),
        radius: 0.9,
        colors: [_skinLight, _skinMid, _skinShadow],
      ).createShader(faceRect);
    canvas.drawOval(faceRect, facePaint);

    // Rosy cheeks.
    for (final side in const [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(side * 22, -13),
          width: 16,
          height: 9,
        ),
        Paint()..color = _blush.withValues(alpha: 0.22 + speak * 0.08),
      );
    }

    // Eyes.
    for (final side in const [-1.0, 1.0]) {
      _drawEye(
        canvas,
        center: Offset(side * 15, -28),
        blink: blink,
        gazeX: eyeGazeX,
        gazeY: eyeGazeY,
        speak: speak,
      );
    }

    // Expressive eyebrows.
    final leftBrowLift = -2.2 * listen - 1.0 * think - math.sin(t * 5.2) * 1.4 * speak;
    final rightBrowLift = -2.2 * listen - 4.0 * think - math.sin(t * 5.2) * 1.4 * speak;
    _drawBrow(canvas, -15, -43 + leftBrowLift, -1, think * 0.08);
    _drawBrow(canvas, 15, -43 + rightBrowLift, 1, -think * 0.14);

    // Soft nose.
    final nosePath = Path()
      ..moveTo(-1, -24)
      ..quadraticBezierTo(3.5, -17, 0, -14)
      ..quadraticBezierTo(-3, -13.5, -3.5, -15);
    canvas.drawPath(
      nosePath,
      Paint()
        ..color = _skinShadow.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // Animated Mouth (smooth lip-sync!).
    _drawMouth(canvas, t: t, speak: speak, listen: listen, think: think);

    // Front hair crown & soft swept bangs.
    final bangs = Path()
      ..moveTo(-42, -30)
      ..quadraticBezierTo(-44, -80, 0, -82)
      ..quadraticBezierTo(44, -80, 42, -30)
      ..quadraticBezierTo(36, -54, 16, -60)
      ..quadraticBezierTo(6, -45, -16, -48)
      ..quadraticBezierTo(-34, -46, -42, -30)
      ..close();
    canvas.drawPath(bangs, Paint()..color = _hairDark);

    // Soft hair sheen arc.
    final sheen = Path()
      ..moveTo(-24, -66)
      ..quadraticBezierTo(0, -76, 22, -64);
    canvas.drawPath(
      sheen,
      Paint()
        ..color = _hairHighlight.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );

    // Loose hair strands framing cheeks.
    for (final side in const [-1.0, 1.0]) {
      final strand = Path()
        ..moveTo(side * 37, -34)
        ..quadraticBezierTo(
          side * (41 + math.sin(t * 2 + side) * 1.4),
          -14,
          side * 33,
          -2,
        );
      canvas.drawPath(
        strand,
        Paint()
          ..color = _hairDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _drawEye(
    Canvas canvas, {
    required Offset center,
    required double blink,
    required double gazeX,
    required double gazeY,
    required double speak,
  }) {
    final openHeight = (15.5 * (1.0 - blink)).clamp(1.5, 16.0);
    if (blink > 0.72) {
      // Closed happy lash arc.
      final lash = Path()
        ..moveTo(center.dx - 8.5, center.dy)
        ..quadraticBezierTo(center.dx, center.dy + 4.5, center.dx + 8.5, center.dy);
      canvas.drawPath(
        lash,
        Paint()
          ..color = _hairDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round,
      );
      return;
    }

    final eyeRect = Rect.fromCenter(
      center: center,
      width: 17.5,
      height: openHeight,
    );
    canvas.drawOval(eyeRect, Paint()..color = Colors.white);

    canvas.save();
    canvas.clipPath(Path()..addOval(eyeRect));
    final pupilCenter = center + Offset(gazeX, gazeY);
    // Rich dark brown iris.
    canvas.drawCircle(
      pupilCenter,
      6.4,
      Paint()..color = const Color(0xFF42281D),
    );
    // Pupil core.
    canvas.drawCircle(
      pupilCenter,
      3.5,
      Paint()..color = const Color(0xFF1A101E),
    );
    // Catchlights.
    canvas.drawCircle(
      pupilCenter + const Offset(-2.2, -2.4),
      1.9,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      pupilCenter + const Offset(2.0, 2.0),
      0.95 + speak * 0.15,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.restore();

    // Soft upper eyelid liner.
    final upper = Path()
      ..moveTo(center.dx - 9.2, center.dy - 1)
      ..quadraticBezierTo(
        center.dx,
        center.dy - openHeight * 0.62,
        center.dx + 9.2,
        center.dy - 1,
      );
    canvas.drawPath(
      upper,
      Paint()
        ..color = _hairDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawBrow(
    Canvas canvas,
    double cx,
    double cy,
    double side,
    double tilt,
  ) {
    final brow = Path()
      ..moveTo(cx - 8, cy + side * tilt * 10)
      ..quadraticBezierTo(cx, cy - 3.5, cx + 8, cy - side * tilt * 10);
    canvas.drawPath(
      brow,
      Paint()
        ..color = _hairDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawMouth(
    Canvas canvas, {
    required double t,
    required double speak,
    required double listen,
    required double think,
  }) {
    const center = Offset(0, -1.5);
    if (speak > 0.15) {
      // Multi-frequency vowel modulation so mouth looks naturally conversational.
      final syllable =
          (0.5 + 0.5 * math.sin(t * 14.0)) *
          (0.65 + 0.35 * math.sin(t * 6.3 + 0.8));
      final openness = (2.0 + syllable * 10.0) * speak;
      final width = 14.0 + (1.0 - syllable) * 6.5;

      final mouthRect = Rect.fromCenter(
        center: center,
        width: width,
        height: math.max(3.0, openness),
      );
      final mouthRRect = RRect.fromRectAndRadius(
        mouthRect,
        Radius.circular(math.min(width, openness) * 0.55),
      );
      canvas.drawRRect(mouthRRect, Paint()..color = const Color(0xFF7D2E3B));

      // Subtle upper teeth hint & tongue when open.
      if (openness > 5.0) {
        canvas.save();
        canvas.clipRRect(mouthRRect);
        canvas.drawRect(
          Rect.fromLTWH(mouthRect.left, mouthRect.top, mouthRect.width, 3.0),
          Paint()..color = Colors.white.withValues(alpha: 0.9),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(0, mouthRect.bottom - 1),
            width: width * 0.68,
            height: 5.5,
          ),
          Paint()..color = const Color(0xFFE07587),
        );
        canvas.restore();
      }
      canvas.drawRRect(
        mouthRRect,
        Paint()
          ..color = _lip
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
      return;
    }

    // Gentle closed smile (slightly narrower/offset when thinking).
    final smileWidth = 11.5 + listen * 1.5 - think * 2.5;
    final curveDepth = 6.2 + listen * 1.2 - think * 3.8;
    final shiftX = think * 2.2;
    final smile = Path()
      ..moveTo(center.dx - smileWidth + shiftX, center.dy)
      ..quadraticBezierTo(
        center.dx + shiftX,
        center.dy + curveDepth,
        center.dx + smileWidth + shiftX,
        center.dy - think * 1.2,
      );
    canvas.drawPath(
      smile,
      Paint()
        ..color = _lip
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  /// Character's right arm (viewer's LEFT side).
  /// - idle: gentle occasional friendly wave
  /// - listening: relaxed near chest
  /// - thinking: smoothly lifts hand to chin!
  /// - speaking: active explaining gesture
  void _drawRightArm(
    Canvas canvas, {
    required double t,
    required double breath,
    required double speak,
    required double listen,
    required double think,
    required double idle,
  }) {
    final shoulder = Offset(58, 158 + breath * 0.5);

    // Periodic friendly wave during idle.
    final waveWindow = t % 6.0;
    final idleWave = (waveWindow > 3.6 && waveWindow < 5.4)
        ? math.sin(((waveWindow - 3.6) / 1.8) * math.pi)
        : 0.0;

    final elbowIdle = Offset(
      42 - idleWave * 10,
      188 - idleWave * 14,
    );
    final handIdle = Offset(
      48 - idleWave * 20 + math.sin(t * 10.5) * 9 * idleWave,
      198 - idleWave * 68,
    );

    final elbowListen = const Offset(44, 186);
    final handListen = Offset(62, 166 + math.sin(t * 2.4) * 3);

    final elbowThink = const Offset(56, 174);
    final handThink = Offset(82, 121 + math.sin(t * 2.2) * 2.2);

    final elbowSpeak = Offset(
      36 + math.sin(t * 3.4) * 6,
      174 + math.cos(t * 2.6) * 5,
    );
    final handSpeak = Offset(
      42 + math.sin(t * 4.2) * 14,
      142 + math.cos(t * 3.8) * 11,
    );

    final elbow = _blendOffsets(
      idle: elbowIdle,
      listen: elbowListen,
      think: elbowThink,
      speak: elbowSpeak,
      wIdle: idle,
      wListen: listen,
      wThink: think,
      wSpeak: speak,
    );
    final hand = _blendOffsets(
      idle: handIdle,
      listen: handListen,
      think: handThink,
      speak: handSpeak,
      wIdle: idle,
      wListen: listen,
      wThink: think,
      wSpeak: speak,
    );

    final handAngle =
        (-0.35 + math.sin(t * 10.5) * 0.28) * idleWave * idle +
        (-0.2 + math.sin(t * 4.2) * 0.22) * speak +
        0.55 * think +
        0.2 * listen;

    _drawArmAndHand(
      canvas,
      shoulder: shoulder,
      elbow: elbow,
      hand: hand,
      handAngle: handAngle,
      mirror: false,
      waveSpread: (idleWave * idle + speak * 0.7).clamp(0.0, 1.0),
    );
  }

  /// Character's left arm (viewer's RIGHT side).
  /// - speaking: active explaining counter-gesture
  /// - listening: warm attentive gesture
  /// - thinking / idle: rests comfortably
  void _drawLeftArm(
    Canvas canvas, {
    required double t,
    required double breath,
    required double speak,
    required double listen,
    required double think,
    required double idle,
  }) {
    final shoulder = Offset(142, 158 + breath * 0.5);

    final elbowIdle = Offset(158, 188 + math.sin(t * 1.9) * 2);
    final handIdle = Offset(152, 198 + math.sin(t * 1.9) * 2.5);

    final elbowListen = const Offset(156, 186);
    final handListen = Offset(138, 170 + math.cos(t * 2.2) * 3);

    final elbowThink = const Offset(156, 190);
    final handThink = const Offset(146, 196);

    final elbowSpeak = Offset(
      164 + math.cos(t * 3.1) * 6,
      174 + math.sin(t * 2.9) * 5,
    );
    final handSpeak = Offset(
      158 + math.cos(t * 3.9 + 1.0) * 14,
      144 + math.sin(t * 3.5 + 0.6) * 12,
    );

    final elbow = _blendOffsets(
      idle: elbowIdle,
      listen: elbowListen,
      think: elbowThink,
      speak: elbowSpeak,
      wIdle: idle,
      wListen: listen,
      wThink: think,
      wSpeak: speak,
    );
    final hand = _blendOffsets(
      idle: handIdle,
      listen: handListen,
      think: handThink,
      speak: handSpeak,
      wIdle: idle,
      wListen: listen,
      wThink: think,
      wSpeak: speak,
    );

    final handAngle =
        (0.2 + math.cos(t * 3.9) * 0.22) * speak - 0.18 * listen;

    _drawArmAndHand(
      canvas,
      shoulder: shoulder,
      elbow: elbow,
      hand: hand,
      handAngle: handAngle,
      mirror: true,
      waveSpread: (speak * 0.75).clamp(0.0, 1.0),
    );
  }

  Offset _blendOffsets({
    required Offset idle,
    required Offset listen,
    required Offset think,
    required Offset speak,
    required double wIdle,
    required double wListen,
    required double wThink,
    required double wSpeak,
  }) {
    final sum = wIdle + wListen + wThink + wSpeak;
    final norm = sum > 0 ? sum : 1.0;
    return Offset(
      (idle.dx * wIdle +
              listen.dx * wListen +
              think.dx * wThink +
              speak.dx * wSpeak) /
          norm,
      (idle.dy * wIdle +
              listen.dy * wListen +
              think.dy * wThink +
              speak.dy * wSpeak) /
          norm,
    );
  }

  void _drawArmAndHand(
    Canvas canvas, {
    required Offset shoulder,
    required Offset elbow,
    required Offset hand,
    required double handAngle,
    required bool mirror,
    required double waveSpread,
  }) {
    // Upper sleeve (violet top).
    canvas.drawLine(
      shoulder,
      elbow,
      Paint()
        ..color = _shirtMid
        ..strokeWidth = 19
        ..strokeCap = StrokeCap.round,
    );
    // Forearm skin.
    canvas.drawLine(
      elbow,
      hand,
      Paint()
        ..color = _skinMid
        ..strokeWidth = 13.5
        ..strokeCap = StrokeCap.round,
    );
    // Cuff highlight at elbow.
    canvas.drawCircle(elbow, 9.8, Paint()..color = _shirtLight);

    // Expressive palm + fingers.
    canvas.save();
    canvas.translate(hand.dx, hand.dy);
    canvas.rotate(handAngle);
    if (mirror) {
      canvas.scale(-1, 1);
    }

    // Palm.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -1), width: 15.5, height: 17),
      Paint()..color = _skinLight,
    );
    // Fingers fanning subtly when waving / explaining.
    final fan = 0.08 + waveSpread * 0.16;
    for (var i = 0; i < 4; i++) {
      final offsetAngle = (i - 1.5) * fan;
      final fx = (i - 1.5) * 3.3;
      canvas.save();
      canvas.translate(fx, -7.5);
      canvas.rotate(offsetAngle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-1.8, -8.5, 3.6, 9.5),
          const Radius.circular(2),
        ),
        Paint()..color = _skinLight,
      );
      canvas.restore();
    }
    // Thumb.
    canvas.save();
    canvas.translate(7.5, -1);
    canvas.rotate(0.55 + fan);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-1.9, -7.2, 3.8, 8.5),
        const Radius.circular(2),
      ),
      Paint()..color = _skinMid,
    );
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant AiAvatarPainter oldDelegate) =>
      oldDelegate.pose.time != pose.time ||
      oldDelegate.pose.speakWeight != pose.speakWeight ||
      oldDelegate.pose.listenWeight != pose.listenWeight ||
      oldDelegate.pose.thinkWeight != pose.thinkWeight ||
      oldDelegate.pose.idleWeight != pose.idleWeight;
}
