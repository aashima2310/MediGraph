import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/data/models.dart';
import 'package:medigraph/data/providers.dart';
import 'package:medigraph/data/supabase_records.dart';

class MemoryRows implements RecordRows {
  final tables = <String, List<Json>>{
    'profiles': [
      {
        'id': 'profile-a',
        'workspace_id': 'workspace',
        'name': 'Riya',
        'relationship': 'Self',
      },
    ],
    'documents': [
      {
        'id': 'doc-a',
        'profile_id': 'profile-a',
        'title': 'Report',
        'document_date': '2026-12-18',
        'status': 'confirmed',
      },
    ],
    'medical_facts': [
      {
        'id': 'fact-a',
        'profile_id': 'profile-a',
        'document_id': 'doc-a',
        'fact_type': 'lab',
        'name': 'Hemoglobin',
        'value': '12',
        'unit': 'g/dL',
        'reference_range': '12–16',
        'fact_date': '2026-12-18',
        'page': 1,
        'box': null,
        'confidence': .9,
        'status': 'confirmed',
      },
    ],
  };
  int next = 0;
  bool matches(Json row, Json filters) =>
      filters.entries.every((e) => row[e.key] == e.value);

  @override
  Future<List<Json>> select(String table, Json filters) async => [
    for (final row in tables[table] ?? [])
      if (matches(row, filters)) {...row},
  ];
  @override
  Future<Json> insert(String table, Json values) async {
    final row = {'id': 'new-${next++}', ...values};
    (tables[table] ??= []).add(row);
    return {...row};
  }

  @override
  Future<void> update(String table, Json values, Json filters) async {
    for (final row in tables[table] ?? []) {
      if (matches(row, filters)) row.addAll(values);
    }
  }

  @override
  Future<void> delete(String table, Json filters) async {
    tables[table]?.removeWhere((row) => matches(row, filters));
  }
}

void main() {
  test('Database records map dates and update existing facts', () async {
    final rows = MemoryRows();
    final repo = DatabaseMedicalRepository(
      rows,
      workspaceId: 'workspace',
      ownerId: 'workspace',
      accountName: 'Test user',
    );
    expect((await repo.profiles()).single.id, 'profile-a');
    expect((await repo.documents('profile-a')).single.title, 'Report');
    final fact = (await repo.timeline('profile-a')).single;
    expect(fact.docId, 'doc-a');
    expect(fact.box, isEmpty);
    await repo.confirmFacts([fact.copyWith(value: '13')]);
    final updated = (await repo.timeline('profile-a')).single;
    expect(updated.id, 'fact-a');
    expect(updated.value, '13');
    await expectLater(repo.timeline('other-profile'), throwsStateError);
    final added = await repo.addProfile('Maa', 'Mother');
    expect(added.name, 'Maa');
  });

  test('Database profile selection uses actual profile IDs', () async {
    final repo = DatabaseMedicalRepository(
      MemoryRows(),
      workspaceId: 'workspace',
      ownerId: 'workspace',
      accountName: 'Test user',
    );
    final container = ProviderContainer(
      overrides: [databaseRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.listen(selectedProfileProvider, (_, _) {});
    await container.read(profilesProvider.future);
    expect(container.read(selectedProfileProvider), 'profile-a');
  });
}
