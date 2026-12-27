import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/theme.dart';
import 'motion.dart';

/// The supplied Welcome artwork, kept in its original layer order.
class HeroIllustration extends StatelessWidget {
  const HeroIllustration({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: 346 / 190,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: SvgPicture.asset('assets/illustrations/hero_back.svg'),
          ),
          Positioned.fill(
            child: MotionLoop(
              duration: AppMotion.float * 2,
              builder: (context, progress) {
                final phase = 1 - (2 * progress - 1).abs();
                final offset = MediaQuery.disableAnimationsOf(context)
                    ? 0.0
                    : -5 + 10 * Curves.easeInOut.transform(phase);
                return Transform.translate(
                  offset: Offset(0, offset),
                  child: SvgPicture.asset(
                    'assets/illustrations/hero_report.svg',
                  ),
                );
              },
            ),
          ),
          Positioned.fill(
            child: SvgPicture.asset('assets/illustrations/hero_people.svg'),
          ),
        ],
      ),
    ),
  );
}
