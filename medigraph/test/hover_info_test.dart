import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/data/models.dart';
import 'package:medigraph/widgets/hover_info.dart';

void main() {
  testWidgets('HoverInfo reveals and dismisses details on pointer hover', (
    tester,
  ) async {
    final fact = MedicalFact(
      id: 'f1',
      profileId: 'p1',
      type: 'lab',
      name: 'Hemoglobin',
      value: '13.4',
      unit: 'g/dL',
      refRange: '12.0-15.5',
      date: DateTime(2026, 12, 1),
      docId: 'd1',
      page: 2,
      box: const [],
      confidence: 0.94,
      status: 'confirmed',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: HoverInfo(
              delay: Duration.zero,
              content: FactHoverDetails(fact: fact),
              child: const SizedBox(
                width: 120,
                height: 40,
                child: Text('Hover me'),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('13.4 g/dL'), findsNothing);
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await tester.pump();

    await gesture.moveTo(tester.getCenter(find.text('Hover me')));
    await tester.pumpAndSettle();
    expect(find.text('13.4 g/dL'), findsOneWidget);
    expect(find.text('94%'), findsOneWidget);

    await gesture.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(find.text('13.4 g/dL'), findsNothing);
  });
}
