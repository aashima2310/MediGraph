import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/data/providers.dart';
import 'package:medigraph/features/onboarding/onboarding.dart';
import 'package:medigraph/widgets/header_art.dart';
import 'package:medigraph/widgets/hero_illustration.dart';
import 'package:medigraph/widgets/motion.dart';
import 'package:medigraph/widgets/screen.dart';

void main() {
  testWidgets('Welcome displays all three SVG layers on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [supabaseClientProvider.overrideWithValue(null)],
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(size: Size(360, 640), disableAnimations: true),
            child: WelcomeScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(HeroIllustration), findsOneWidget);
    expect(find.byType(SvgPicture), findsNWidgets(3));
    expect(
      tester.getSize(find.byType(HeroIllustration)).aspectRatio,
      closeTo(346 / 190, .01),
    );
    await tester.ensureVisible(find.text('Get started'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Welcome offers language selection', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [supabaseClientProvider.overrideWithValue(null)],
        child: const MaterialApp(home: WelcomeScreen()),
      ),
    );
    await tester.ensureVisible(find.text('English'));
    await tester.tap(find.text('English'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('हिन्दी'), findsOneWidget);
    await tester.tap(find.text('हिन्दी'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('हिन्दी'), findsOneWidget);
  });

  testWidgets('Header art fits a small phone with motion disabled', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    for (final art in HeaderArt.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              disableAnimations: true,
            ),
            child: ScreenFrame(
              title: art.name,
              subtitle: 'Record details',
              art: art,
              children: const [],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(HeaderArtwork), findsOneWidget);
      expect(tester.takeException(), isNull, reason: art.name);
    }
  });

  testWidgets('Repeating artwork can be pumped and disposed', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HeroIllustration())),
    );
    expect(find.byType(MotionLoop), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
