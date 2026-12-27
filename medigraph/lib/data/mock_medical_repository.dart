import 'dart:convert';

import 'package:flutter/services.dart';

import 'medical_repository.dart';
import 'models.dart';

class MockMedicalRepository implements MedicalRepository {
  MockMedicalRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;
  final AssetBundle _bundle;
  Future<Json>? _sample;
  final List<MedicalFact> _addedFacts = [];
  final List<FamilyProfile> _addedProfiles = [];
  final List<MedicalDocument> _addedDocuments = [];
  final Map<String, MedicalFact> _jobs = {};
  final Set<String> _deleted = {};
  final Map<String, MedicalFact> _corrections = {};
  int _nextId = 1;
  Future<Json> get _data => _sample ??= _bundle
      .loadString('assets/mock/family.json')
      .then((s) => jsonDecode(s) as Json);

  @override
  Future<List<FamilyProfile>> profiles() async => [
    ...((await _data)['profiles'] as List).map(
      (e) => FamilyProfile.fromJson(e as Json),
    ),
    ..._addedProfiles,
  ];

  @override
  Future<FamilyProfile> addProfile(String name, String relationship) async {
    final profile = FamilyProfile(
      id: 'local-${_nextId++}',
      name: name,
      relationship: relationship,
    );
    _addedProfiles.add(profile);
    // TODO(db): Persist family profiles and their permitted access.
    return profile;
  }

  @override
  Future<List<MedicalDocument>> documents(String profileId) async {
    final facts = await timeline(profileId);
    final ids = facts.map((f) => f.docId).toSet();
    return [
      ...((await _data)['documents'] as List)
          .map((e) => MedicalDocument.fromJson(e as Json))
          .where((d) => ids.contains(d.id)),
      ..._addedDocuments.where((d) => ids.contains(d.id)),
    ];
  }

  @override
  Future<List<MedicalFact>> timeline(
    String profileId, {
    DateTime? from,
    DateTime? to,
  }) async {
    return [
          ...MedicalFact.listFromJson((await _data)['facts'] as List),
          ..._addedFacts,
        ]
        .where((f) => !_deleted.contains(f.docId))
        .map((f) => _corrections['${f.docId}:${f.name}'] ?? f)
        .where(
          (f) =>
              f.profileId == profileId &&
              (from == null || !f.date.isBefore(from)) &&
              (to == null || !f.date.isAfter(to)),
        )
        .toList();
  }

  // TODO(backend): Replace these demo responses as the contracts are finalized.
  // TODO(db): Store uploaded documents, extracted facts, and user corrections.
  @override
  Future<Json> upload(
    Uint8List bytes,
    String filename,
    String profileId,
  ) async {
    final id = 'demo-${_nextId++}';
    // The demo supplies a fictional result for any selected file. No OCR runs.
    _jobs[id] = MedicalFact(
      profileId: profileId,
      type: 'lab',
      name: 'Hemoglobin',
      value: '13.4',
      unit: 'g/dL',
      refRange: '12–16',
      date: DateTime(2026, 11, 12),
      docId: id,
      page: 1,
      box: const [.12, .24, .87, .31],
      confidence: .65,
      status: 'needs review',
    );
    _addedDocuments.add(
      MedicalDocument(id: id, title: filename, date: DateTime(2026, 11, 12)),
    );
    return {'job_id': id};
  }

  @override
  Future<Json> job(String jobId) async {
    final fact = _jobs[jobId];
    return {
      'status': fact == null ? 'failed' : 'needs review',
      'facts': [if (fact != null) fact.toJson()],
      'items_to_review': [if (fact != null) fact.toJson()],
    };
  }

  @override
  Future<Json> confirmFacts(List<MedicalFact> facts) async {
    for (final fact in facts) {
      if (_jobs.remove(fact.docId) != null) {
        _addedFacts.add(fact.copyWith(status: 'confirmed'));
      } else {
        _corrections['${fact.docId}:${fact.name}'] = fact.copyWith(
          status: 'confirmed',
        );
      }
    }
    // TODO(db): Persist reviewed facts and corrections.
    return {'status': 'confirmed'};
  }

  // TODO(backend): Document deletion endpoint is not defined.
  // TODO(db): Persist document deletion and associated fact removal.
  @override
  Future<void> deleteDocument(String id) async => _deleted.add(id);
  @override
  Future<Json> compare(String profileId, String test) async => {
    'values': (await timeline(
      profileId,
    )).where((f) => f.name == test).map((f) => f.toJson()).toList(),
  };
  @override
  Future<Json> ask({
    String? text,
    Uint8List? audio,
    String language = 'en',
    String? profileId,
  }) async {
    // TODO(backend): Confirm profile and source fields for questions.
    final facts = await timeline(profileId ?? 'p1');
    final query = (text ?? '').toLowerCase();
    final matched = facts
        .where(
          (f) =>
              query.contains(f.name.toLowerCase()) ||
              (f.name == 'Hemoglobin' && query.contains('हीमोग्लोबिन')) ||
              (f.name == 'Vitamin D' && query.contains('विटामिन डी')),
        )
        .toList();
    final selected = audio != null || query.contains('records')
        ? facts
        : matched;
    return {
      'answer': audio != null
          ? 'Demo audio is not transcribed. Here are the available recorded results.'
          : selected.isEmpty
          ? 'No matching records are available.'
          : selected
                .map(
                  (f) =>
                      '${f.name}: ${f.value} ${f.unit} on ${f.date.toIso8601String().split('T').first}.',
                )
                .join(' '),
      'sources': selected.map((f) => f.toJson()).toList(),
    };
  }

  @override
  Future<Json> confirmReminder(String taskId) async => {'status': 'confirmed'};
  @override
  Future<Json> visitPrep(String profileId) async {
    final facts = await timeline(profileId);
    return {
      'summary': facts.isEmpty
          ? 'No records available for this profile.'
          : 'Recorded results to bring to your visit.',
      'facts': facts.map((f) => f.toJson()).toList(),
      'questions': [
        'Which records should I bring to the appointment?',
        'Can we review the recorded results together?',
      ],
    };
  }
}
