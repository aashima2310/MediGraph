import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/core/router.dart';
import 'package:medigraph/data/claim_checklist.dart';
import 'package:medigraph/data/models.dart';
import 'package:medigraph/data/providers.dart';
import 'package:medigraph/data/record_insights.dart';
import 'package:medigraph/data/upload_previews.dart';
import 'package:medigraph/main.dart';
import 'package:medigraph/widgets/original_image_preview.dart';

void main() {
  final fact = MedicalFact(
    profileId: 'p1',
    type: 'lab',
    name: 'Hemoglobin',
    value: '13',
    unit: 'g/dL',
    refRange: '12–16',
    date: DateTime(2026, 12, 18),
    docId: 'd1',
    page: 1,
    box: const [.1, .2, .8, .3],
    confidence: .9,
    status: 'confirmed',
  );

  test('Duplicate review groups only matching tests and dates', () {
    final groups = reviewGroups([
      fact,
      fact.copyWith(value: '14'),
      fact.copyWith(date: DateTime(2026, 12, 19)),
      MedicalFact.fromJson({...fact.toJson(), 'profile_id': 'p2'}),
    ]);
    expect(groups, hasLength(1));
    expect(groups.single, hasLength(2));
  });

  testWidgets('Original image preview decodes and displays an image', (
    tester,
  ) async {
    final bytes = await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawColor(Colors.white, BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(2, 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      picture.dispose();
      return data!.buffer.asUint8List();
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OriginalImagePreview(bytes: bytes!, facts: [fact]),
        ),
      ),
    );
    for (var i = 0; i < 20 && find.byType(Image).evaluate().isEmpty; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
    }
    expect(find.byType(Image), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Session checklists and image previews are scoped to profiles', () {
    final container = ProviderContainer(
      overrides: [supabaseClientProvider.overrideWithValue(null)],
    );
    addTearDown(container.dispose);
    final claims = container.read(claimChecklistsProvider.notifier);
    claims.toggle('p1', '0');
    claims.add('p1', 'Receipt');
    expect(claims.items('p1').first.checked, isTrue);
    expect(claims.items('p2').first.checked, isFalse);
    final previews = container.read(uploadPreviewsProvider.notifier);
    previews.stage('job1', 'report.png', Uint8List.fromList([1, 2]));
    previews.link('job1', [fact]);
    expect(container.read(uploadPreviewsProvider).containsKey('p1:d1'), isTrue);
    expect(
      container.read(uploadPreviewsProvider).containsKey('p2:d1'),
      isFalse,
    );
  });

  testWidgets('Search, graph and claim checklist are reachable', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [supabaseClientProvider.overrideWithValue(null)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MediGraphApp(),
      ),
    );
    final router = container.read(routerProvider);
    router.go('/documents');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byType(EditableText).first, 'Hemoglobin');
    await tester.pump();
    expect(find.text('Blood report'), findsOneWidget);
    expect(find.text('Prescription'), findsNothing);
    router.go('/record-graph');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Medical knowledge graph'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    router.go('/insurance');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.text('Policy document'));
    await tester.tap(find.text('Policy document'));
    await tester.pump();
    expect(
      container
          .read(claimChecklistsProvider.notifier)
          .items('p1')
          .first
          .checked,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });
}
