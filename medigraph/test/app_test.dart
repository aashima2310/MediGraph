import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/data/models.dart';
import 'package:medigraph/data/providers.dart';
import 'package:medigraph/data/workspace.dart';
import 'package:medigraph/main.dart';
import 'package:medigraph/widgets/controls.dart';
import 'package:medigraph/widgets/visuals.dart';

class HomeTestReminders extends ReminderStore {
  @override
  Future<List<Reminder>> build() async => [
    Reminder(
      id: 'r1',
      profileId: 'p1',
      title: 'Follow-up',
      description: 'Repeat CBC',
      date: DateTime(2027, 1, 12),
      confirmed: false,
    ),
  ];
}

Future<void> openDemo(WidgetTester tester) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        supabaseClientProvider.overrideWithValue(null),
        profilesProvider.overrideWith(
          (ref) async => const [
            FamilyProfile(id: 'p1', name: 'Riya', relationship: 'Self'),
            FamilyProfile(id: 'p2', name: 'Maa', relationship: 'Mother'),
            FamilyProfile(id: 'p3', name: 'Papa', relationship: 'Father'),
          ],
        ),
        documentsProvider.overrideWith(
          (ref, id) async => id == 'p1'
              ? [
                  MedicalDocument(
                    id: 'd1',
                    title: 'Blood report',
                    date: DateTime(2026, 12, 18),
                  ),
                  MedicalDocument(
                    id: 'd2',
                    title: 'Prescription',
                    date: DateTime(2026, 11, 2),
                  ),
                  MedicalDocument(
                    id: 'd3',
                    title: 'Routine blood panel',
                    date: DateTime(2026, 6, 18),
                    status: 'needs review',
                  ),
                ]
              : [],
        ),
        timelineProvider.overrideWith((ref, id) async => []),
        reminderStoreProvider.overrideWith(HomeTestReminders.new),
      ],
      child: const MediGraphApp(),
    ),
  );
  await tester.pump();
  await tester.ensureVisible(find.text('Get started'));
  await tester.tap(find.text('Get started'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.ensureVisible(find.text('Explore demo'));
  await tester.tap(find.text('Explore demo'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
}

void main() {
  testWidgets('Home loads fictional profiles and navigation preserves tabs', (
    tester,
  ) async {
    await openDemo(tester);
    expect(find.text("Riya's records"), findsOneWidget);
    expect(find.text('3 documents, 1 to check'), findsOneWidget);
    expect(find.text('Riya'), findsOneWidget);
    expect(find.text('Maa'), findsOneWidget);
    expect(find.text('Papa'), findsOneWidget);
    await tester.tap(find.text('Maa'));
    await tester.pump();
    expect(find.text("Maa's records"), findsOneWidget);
    await tester.tap(find.text('Papa'));
    await tester.pump();
    expect(find.text("Papa's records"), findsOneWidget);
    await tester.tap(find.text('Riya'));
    await tester.pump();
    await tester.ensureVisible(find.text('Timeline').first);
    await tester.tap(find.text('Timeline').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Medical timeline'), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text("Riya's records"), findsOneWidget);
    expect(find.text('Blood report'), findsOneWidget);
    expect(find.text('Prescription'), findsOneWidget);
    expect(find.text('Follow-up 12 Jan, Repeat CBC'), findsOneWidget);
    await tester.ensureVisible(find.text('Confirm'));
    await tester.tap(find.text('Confirm'));
    await tester.pump();
    expect(find.text('Confirmed'), findsOneWidget);
  });

  testWidgets(
    'Home scrolls without overflow on a small phone with large text',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await openDemo(tester);
      await tester.ensureVisible(find.text('Recent'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Blood report'), findsOneWidget);
      expect(find.text('Prescription'), findsOneWidget);
    },
  );

  testWidgets('Shared controls and painters render with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const AppInput(label: 'Question'),
                  PrimaryButton(label: 'Continue', onPressed: () {}),
                  OutlineButton(label: 'Back', onPressed: () {}),
                  const SizedBox(height: 60, child: VoiceWaveform()),
                  const SizedBox(
                    width: 100,
                    height: 100,
                    child: DrawingRing(value: .7),
                  ),
                  const SizedBox(
                    width: 100,
                    height: 60,
                    child: DrawingChart(values: [1, 3, 2]),
                  ),
                  const SizedBox(
                    width: 100,
                    height: 60,
                    child: GraphLinks(
                      nodes: [Offset(0, 0), Offset(1, 1)],
                      links: [(0, 1)],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Question'), findsOneWidget);
  });
}
