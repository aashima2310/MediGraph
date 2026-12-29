import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/data/models.dart';
import 'package:medigraph/data/workspace.dart';
import 'package:medigraph/widgets/medicine_reminder_prompt.dart';

class _FakeReminderStore extends ReminderStore {
  final List<Reminder> seeded;
  _FakeReminderStore(this.seeded);

  @override
  Future<List<Reminder>> build() async => seeded;

  @override
  Future<void> saveFollowUp(
    String profileId,
    String title,
    DateTime date,
    String description, {
    String? id,
    bool confirmed = false,
  }) async {
    final current = state.value ?? const <Reminder>[];
    state = AsyncData([
      ...current,
      Reminder(
        id: 'new-${current.length}',
        profileId: profileId,
        title: title,
        date: date,
        confirmed: confirmed,
        description: description,
      ),
    ]);
  }
}

void main() {
  MedicalFact med(String name, String value, {String type = 'medicine'}) =>
      MedicalFact(
        profileId: 'p1',
        type: type,
        name: name,
        value: value,
        unit: '',
        refRange: '',
        date: DateTime(2026, 12, 20),
        docId: 'd1',
        page: 1,
        box: const [],
        confidence: 0.95,
        status: 'confirmed',
      );

  test('unscheduledMedicines filters non-medicines and existing reminders', () {
    final facts = [
      med('Paracetamol', '500 mg | twice daily'),
      med('Vitamin D3', '60000 IU | weekly', type: 'prescription'),
      med('Hemoglobin', '13.2', type: 'lab'),
    ];
    final existing = [
      Reminder(
        id: 'r1',
        profileId: 'p1',
        title: 'Take Paracetamol',
        date: DateTime(2026, 12, 21),
        confirmed: true,
      ),
    ];
    final result = unscheduledMedicines(facts, existing);
    expect(result.map((f) => f.name).toList(), ['Vitamin D3']);
  });

  testWidgets('MedicineReminderPromptCard adds selected confirmed reminders', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        reminderStoreProvider.overrideWith(() => _FakeReminderStore([])),
      ],
    );
    addTearDown(container.dispose);
    await container.read(reminderStoreProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MedicineReminderPromptCard(
                profileId: 'p1',
                medicines: [
                  med('Paracetamol', '500 mg | twice daily'),
                  med('Cetirizine', '10 mg | at night'),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Yes, add reminders'));
    await tester.pumpAndSettle();

    final saved = container.read(reminderStoreProvider).value!;
    expect(saved, hasLength(2));
    expect(saved.every((r) => r.confirmed), isTrue);
    expect(saved.map((r) => r.title), contains('Take Paracetamol'));
    expect(saved.map((r) => r.title), contains('Take Cetirizine'));
  });
}
