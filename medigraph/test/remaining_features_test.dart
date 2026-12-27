import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/data/claim_checklist.dart';
import 'package:medigraph/data/models.dart';
import 'package:medigraph/data/providers.dart';
import 'package:medigraph/data/record_insights.dart';
import 'package:medigraph/data/upload_previews.dart';
import 'package:medigraph/data/workspace.dart';
import 'package:medigraph/features/insights/visit_summary_actions.dart';

class _EmptyReminders extends ReminderStore {
  @override
  Future<List<Reminder>> build() async => [];
}

void main() {
  test(
    'Follow-ups require confirmation after editing and stay profile scoped',
    () async {
      final container = ProviderContainer(
        overrides: [
          supabaseClientProvider.overrideWithValue(null),
          reminderStoreProvider.overrideWith(_EmptyReminders.new),
        ],
      );
      addTearDown(container.dispose);
      await container.read(reminderStoreProvider.future);
      final store = container.read(reminderStoreProvider.notifier);
      store.saveFollowUp(
        'p1',
        'Repeat CBC',
        DateTime(2027, 1, 12),
        'Bring report',
      );
      var reminder = container.read(reminderStoreProvider).requireValue.single;
      expect(reminder.localOnly, isTrue);
      expect(reminder.confirmed, isFalse);
      store.toggleCompleted(reminder.id);
      expect(
        container.read(reminderStoreProvider).requireValue.single.completed,
        isFalse,
      );
      store.confirm(reminder.id);
      store.toggleCompleted(reminder.id);
      reminder = container.read(reminderStoreProvider).requireValue.single;
      expect(reminder.completed, isTrue);
      store.saveFollowUp(
        'p2',
        'Wrong profile',
        DateTime(2027),
        '',
        id: reminder.id,
      );
      expect(
        container.read(reminderStoreProvider).requireValue.single.title,
        'Repeat CBC',
      );
      store.saveFollowUp(
        'p1',
        'Updated CBC',
        DateTime(2027, 2),
        '',
        id: reminder.id,
      );
      reminder = container.read(reminderStoreProvider).requireValue.single;
      expect(reminder.confirmed, isFalse);
      expect(reminder.completed, isFalse);
    },
  );

  test('Document selections and PDF previews are scoped to their source', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final attachments = container.read(claimAttachmentsProvider.notifier);
    attachments.toggle('p1', 'd1');
    expect(container.read(claimAttachmentsProvider)['p1'], contains('d1'));
    expect(container.read(claimAttachmentsProvider)['p2'], isNull);
    final fact = MedicalFact.fromJson({
      'profile_id': 'p1',
      'type': 'lab',
      'name': 'CBC',
      'value': '12',
      'unit': '',
      'ref_range': '',
      'date': '2026-12-18',
      'doc_id': 'd1',
      'page': 2,
      'box': [0, 0, 1, 1],
      'confidence': 1,
      'status': 'confirmed',
    });
    final previews = container.read(uploadPreviewsProvider.notifier);
    previews.stage('j1', 'report.PDF', Uint8List.fromList([1, 2]));
    previews.link('j1', [fact]);
    expect(container.read(uploadPreviewsProvider)['p1:d1']!.isPdf, isTrue);
    expect(container.read(uploadPreviewsProvider)['p2:d1'], isNull);
    previews.remove('p1', 'd1');
    expect(container.read(uploadPreviewsProvider), isEmpty);
  });

  test('Timeline categories recognize supplied event types', () {
    expect(timelineCategory(' Lab '), TimelineCategory.tests);
    expect(timelineCategory('Follow-up'), TimelineCategory.followUps);
    expect(timelineCategory('Prescription'), TimelineCategory.prescriptions);
    expect(timelineCategory('Hospitalisation'), TimelineCategory.admissions);
    expect(timelineCategory('Unknown'), TimelineCategory.other);
  });

  testWidgets('Visit questions can be added and removed', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: VisitSummaryActions(
              summary: 'Summary',
              facts: [],
              questions: [],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Add question'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'When should I return?');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('When should I return?'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove question'));
    await tester.pump();
    expect(find.text('When should I return?'), findsNothing);
  });
}
