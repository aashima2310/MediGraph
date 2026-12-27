import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/language.dart';
import 'header_art.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.bottomNavigationBar,
    this.pageStyle = false,
  });
  final Widget body;
  final Widget? bottomNavigationBar;
  final bool pageStyle;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: pageStyle
                ? const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          AppColors.background,
                          Color(0xFFE0F5F3),
                          AppColors.background,
                        ],
                        stops: [0, .58, 1],
                      ),
                    ),
                  )
                : const CustomPaint(painter: _BackgroundPainter()),
          ),
        ),
        SafeArea(child: body),
      ],
    ),
    bottomNavigationBar: bottomNavigationBar,
  );
}

class _BackgroundPainter extends CustomPainter {
  const _BackgroundPainter();
  @override
  void paint(Canvas canvas, Size size) {
    void glow(Offset center, double radius, Color color) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    glow(
      Offset(size.width, size.height * .38),
      160,
      AppColors.lilac.withValues(alpha: .23),
    );
    glow(
      Offset(0, size.height * .83),
      140,
      AppColors.mint.withValues(alpha: .12),
    );
  }

  @override
  bool shouldRepaint(covariant _BackgroundPainter oldDelegate) => false;
}

class HeroHeader extends StatelessWidget {
  const HeroHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.hub_outlined,
    this.art = HeaderArt.icon,
    this.trailing,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  final HeaderArt art;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: const BorderRadius.vertical(
      bottom: Radius.circular(AppRadii.header),
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.headerGradient),
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _HeaderCircles())),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(context, title),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              height: 1.15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              tr(context, subtitle),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .88),
                                fontSize: 14,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    ?trailing,
                  ],
                ),
                const SizedBox(height: 10),
                Center(
                  child: HeaderArtwork(art: art, icon: icon),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _HeaderCircles extends CustomPainter {
  const _HeaderCircles();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: .08);
    canvas.drawCircle(Offset(size.width * .91, size.height * .10), 66, paint);
    canvas.drawCircle(Offset(size.width * .82, size.height * .75), 33, paint);
  }

  @override
  bool shouldRepaint(covariant _HeaderCircles oldDelegate) => false;
}
