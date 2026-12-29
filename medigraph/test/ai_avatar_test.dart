import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/widgets/ai_avatar.dart';
import 'package:medigraph/widgets/ai_avatar_painter.dart';

void main() {
  testWidgets('AiAvatar renders articulated rig across all states', (
    tester,
  ) async {
    for (final state in AiAvatarState.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: AiAvatar(
                state: state,
                size: 120,
                showStatusPill: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 240));
      expect(find.byType(AiAvatar), findsOneWidget);
      final customPaints = tester.widgetList<CustomPaint>(
        find.byType(CustomPaint),
      );
      expect(
        customPaints.any((cp) => cp.painter is AiAvatarPainter),
        isTrue,
      );
    }
  });
}
