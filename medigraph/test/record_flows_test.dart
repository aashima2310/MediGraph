import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/core/router.dart';
import 'package:medigraph/data/providers.dart';
import 'package:medigraph/data/mock_medical_repository.dart';
import 'package:medigraph/data/models.dart';
import 'package:medigraph/data/workspace.dart';
import 'package:medigraph/main.dart';

Future<void> tick(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

class FixtureBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => throw UnimplementedError();
  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      jsonEncode({
        'profiles': [
          {'id': 'p1', 'name': 'Asha Mehta', 'relationship': 'Self'},
        ],
        'documents': [
          {'id': 'd1', 'title': 'Blood panel', 'date': '2026-11-12'},
        ],
        'facts': [
          {
            'profile_id': 'p1',
            'type': 'lab',
            'name': 'Hemoglobin',
            'value': '13.4',
            'unit': 'g/dL',
            'ref_range': '12–16',
            'date': '2026-11-12',
            'doc_id': 'd1',
            'page': 1,
            'box': [.1, .2, .8, .3],
            'confidence': .98,
            'status': 'confirmed',
          },
        ],
      });
}

class FixtureReminders extends ReminderStore {
  @override
  Future<List<Reminder>> build() async => [
    Reminder(
      id: 'r1',
      profileId: 'p1',
      title: 'Review report',
      date: DateTime(2027),
      confirmed: false,
    ),
  ];
}

ProviderContainer fixtureContainer() => ProviderContainer(
  overrides: [
    supabaseClientProvider.overrideWithValue(null),
    medicalRepositoryProvider.overrideWithValue(
      MockMedicalRepository(bundle: FixtureBundle()),
    ),
    reminderStoreProvider.overrideWith(FixtureReminders.new),
  ],
);

class ReviewFixtureRepository extends MockMedicalRepository {
  ReviewFixtureRepository({required super.bundle});

  @override
  Future<Json> job(String jobId) async => {
    'status': 'needs review',
    'facts': [
      MedicalFact(
        profileId: 'p1',
        type: 'lab',
        name: 'Hemoglobin',
        value: '13.4',
        unit: 'g/dL',
        refRange: '12–16',
        date: DateTime(2026, 11, 12),
        docId: jobId,
        page: 1,
        box: const [.1, .2, .8, .3],
        confidence: .7,
        status: 'needs review',
      ).toJson(),
    ],
  };
}

void main() {
  testWidgets('Redesigned pages fit a small phone and Ask accepts questions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final container = fixtureContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MediGraphApp(),
      ),
    );
    await tick(tester);
    final router = container.read(routerProvider);
    for (final path in ['/timeline', '/family', '/add-document', '/ask']) {
      router.go(path);
      await tick(tester);
      expect(tester.takeException(), isNull, reason: path);
    }
    expect(find.text('Ask MediGraph'), findsOneWidget);
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Can you diagnose me?');
    await tester.ensureVisible(find.byTooltip('Send'));
    await tester.tap(find.byTooltip('Send'));
    await tick(tester);
    expect(find.text('Can you diagnose me?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sample report requires approval and opens its source', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        supabaseClientProvider.overrideWithValue(null),
        medicalRepositoryProvider.overrideWithValue(
          ReviewFixtureRepository(bundle: FixtureBundle()),
        ),
        reminderStoreProvider.overrideWith(FixtureReminders.new),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MediGraphApp(),
      ),
    );
    await tick(tester);
    container.read(routerProvider).go('/add-document');
    await tick(tester);
    await tester.ensureVisible(find.text('Try sample report'));
    await tester.tap(find.text('Try sample report'));
    await tick(tester);
    expect(find.text('Confirm and save'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton).last);
    expect(button.onPressed, isNull);
    await tester.ensureVisible(find.text('I approve this value'));
    await tester.tap(find.text('I approve this value'));
    await tick(tester);
    await tester.ensureVisible(find.text('Confirm and save'));
    await tester.tap(find.text('Confirm and save'));
    await tick(tester);
    expect(find.text('Medical timeline'), findsOneWidget);
    await tester.ensureVisible(find.text('Hemoglobin').first);
    await tester.tap(find.text('Hemoglobin').first);
    await tick(tester);
    expect(find.text('Source proof'), findsOneWidget);
  });

  testWidgets('Compare picker opens a chart and reminder needs confirmation', (
    tester,
  ) async {
    final container = fixtureContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MediGraphApp(),
      ),
    );
    await tick(tester);
    container.read(routerProvider).go('/compare-picker');
    await tick(tester);
    await tick(tester);
    await tester.tap(find.text('Hemoglobin'));
    await tick(tester);
    expect(find.text('Compare chart'), findsOneWidget);
    container.read(routerProvider).go('/tasks');
    await tick(tester);
    await tester.ensureVisible(find.text('Review and confirm').first);
    await tester.tap(find.text('Review and confirm').first);
    await tick(tester);
    expect(find.text('Confirm reminder?'), findsOneWidget);
  });

  testWidgets('Family member can be added and a report deleted', (
    tester,
  ) async {
    final container = fixtureContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MediGraphApp(),
      ),
    );
    await tick(tester);
    final router = container.read(routerProvider);
    router.go('/family');
    await tick(tester);
    await tester.ensureVisible(find.text('Add member'));
    await tester.tap(find.text('Add member'));
    await tick(tester);
    await tester.enterText(find.byType(TextField), 'Ravi Mehta');
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tick(tester);
    await tick(tester);
    expect(find.text('Ravi Mehta'), findsOneWidget);
    router.go('/delete-report/d1');
    await tick(tester);
    await tester.ensureVisible(find.text('Delete report'));
    await tester.tap(find.text('Delete report'));
    await tick(tester);
    expect(
      await container.read(medicalRepositoryProvider).timeline('p1'),
      isEmpty,
    );
  });
}
