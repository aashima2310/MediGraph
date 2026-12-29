import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'medical_repository.dart';
import 'models.dart';

/// Table operations used by the record repository.
abstract interface class RecordRows {
  Future<List<Json>> select(String table, Json filters);
  Future<Json> insert(String table, Json values);
  Future<void> update(String table, Json values, Json filters);
  Future<void> delete(String table, Json filters);
}

/// Uses an existing client. Client lifecycle is owned by the caller.
class SupabaseRecordRows implements RecordRows {
  SupabaseRecordRows(this.client);
  final SupabaseClient client;

  Map<String, Object> _filters(Json values) => Map<String, Object>.from(values);

  @override
  Future<List<Json>> select(String table, Json filters) async {
    final rows = await client
        .schema('medigraph')
        .from(table)
        .select()
        .match(_filters(filters));
    return [for (final row in rows) Map<String, dynamic>.from(row)];
  }

  @override
  Future<Json> insert(String table, Json values) async {
    final row = await client
        .schema('medigraph')
        .from(table)
        .insert(values)
        .select()
        .single();
    return Map<String, dynamic>.from(row);
  }

  @override
  Future<void> update(String table, Json values, Json filters) async {
    await client
        .schema('medigraph')
        .from(table)
        .update(values)
        .match(_filters(filters));
  }

  @override
  Future<void> delete(String table, Json filters) async {
    await client
        .schema('medigraph')
        .from(table)
        .delete()
        .match(_filters(filters));
  }
}

/// Relational record operations. Document extraction and question answering
/// are separate services and are not simulated by this repository.
class DatabaseMedicalRepository implements MedicalRepository {
  DatabaseMedicalRepository(
    this.rows, {
    required this.workspaceId,
    required this.ownerId,
    required this.accountName,
  });
  final RecordRows rows;
  final String workspaceId;
  final String ownerId;
  final String accountName;
  SupabaseClient? get _client =>
      rows is SupabaseRecordRows ? (rows as SupabaseRecordRows).client : null;

  Future<void> _ensureWorkspace() async {
    final existing = await rows.select('workspaces', {'id': workspaceId});
    if (existing.isNotEmpty) return;
    await rows.insert('workspaces', {
      'id': workspaceId,
      'owner_id': ownerId,
      'name': accountName,
    });
  }

  static final Map<String, Future<List<FamilyProfile>>> _profilesInFlight = {};

  @override
  Future<List<FamilyProfile>> profiles() {
    return _profilesInFlight[workspaceId] ??= _loadProfiles().whenComplete(
      () => _profilesInFlight.remove(workspaceId),
    );
  }

  Future<List<FamilyProfile>> _loadProfiles() async {
    await _ensureWorkspace();
    var found = await rows.select('profiles', {'workspace_id': workspaceId});
    if (found.isEmpty) {
      try {
        final inserted = await rows.insert('profiles', {
          'workspace_id': workspaceId,
          'name': accountName,
          'relationship': 'Self',
        });
        await _seedSelfHealthDetails(inserted['id'] as String);
      } catch (_) {
        found = await rows.select('profiles', {'workspace_id': workspaceId});
        if (found.isEmpty) rethrow;
        return [for (final row in found) FamilyProfile.fromJson(row)];
      }
      found = await rows.select('profiles', {'workspace_id': workspaceId});
    }
    return [for (final row in found) FamilyProfile.fromJson(row)];
  }

  Future<void> _seedSelfHealthDetails(String profileId) async {
    final meta = _client?.auth.currentUser?.userMetadata;
    if (meta == null) return;
    final details = ProfileDetails.fromJson(Map<String, dynamic>.from(meta));
    if (!details.hasHealthBasics) return;
    try {
      final existing = await rows.select('profile_details', {
        'profile_id': profileId,
      });
      if (existing.isEmpty) {
        await saveProfileDetails(profileId, details);
      }
    } catch (_) {
      // Never block profile loading if optional health details cannot be seeded.
    }
  }

  Future<void> _checkProfile(String id) async {
    if (!(await profiles()).any((p) => p.id == id)) {
      throw StateError('Profile is not in this workspace.');
    }
  }

  @override
  Future<FamilyProfile> addProfile(String name, String relationship) async {
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    await _ensureWorkspace();
    return FamilyProfile.fromJson(
      await rows.insert('profiles', {
        'workspace_id': workspaceId,
        'name': name.trim(),
        'relationship': relationship.trim(),
      }),
    );
  }

  @override
  Future<List<MedicalDocument>> documents(String profileId) async {
    await _checkProfile(profileId);
    return [
      for (final row in await rows.select('documents', {
        'profile_id': profileId,
      }))
        MedicalDocument.fromJson({...row, 'date': row['document_date']}),
    ];
  }

  @override
  Future<void> deleteDocument(String id) async {
    for (final profile in await profiles()) {
      final filters = {'profile_id': profile.id, 'id': id};
      final found = await rows.select('documents', filters);
      if (found.isNotEmpty) {
        final path = found.single['storage_path'] as String?;
        if (path != null && _client != null) {
          await _client!.storage.from('medigraph-documents').remove([path]);
        }
        await rows.delete('documents', filters);
        return;
      }
    }
    throw StateError('Document not found in this workspace.');
  }

  MedicalFact _fact(Json row) => MedicalFact.fromJson({
    ...row,
    'type': row['fact_type'],
    'ref_range': row['reference_range'],
    'date': row['fact_date'],
    'doc_id': row['document_id'],
    'box': row['box'] ?? const [],
    'confidence': row['confidence'] ?? 0,
  });

  @override
  Future<List<MedicalFact>> timeline(
    String profileId, {
    DateTime? from,
    DateTime? to,
  }) async {
    await _checkProfile(profileId);
    final facts = [
      for (final row in await rows.select('medical_facts', {
        'profile_id': profileId,
      }))
        _fact(row),
    ];
    return facts
        .where(
          (f) =>
              (from == null || !f.date.isBefore(from)) &&
              (to == null || !f.date.isAfter(to)),
        )
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  @override
  Future<Json> confirmFacts(List<MedicalFact> facts) async {
    for (final fact in facts) {
      await _checkProfile(fact.profileId);
      final document = await rows.select('documents', {
        'id': fact.docId,
        'profile_id': fact.profileId,
      });
      if (document.isEmpty) throw StateError('Document not found.');
      final values = <String, dynamic>{
        'profile_id': fact.profileId,
        'document_id': fact.docId,
        'fact_type': fact.type,
        'name': fact.name,
        'value': fact.value,
        'unit': fact.unit,
        'reference_range': fact.refRange,
        'fact_date': fact.date.toIso8601String().split('T').first,
        'page': fact.page,
        'box': fact.box.isEmpty ? null : fact.box,
        'confidence': fact.confidence,
        'status': 'confirmed',
      };
      if (fact.id == null) {
        await rows.insert('medical_facts', values);
      } else {
        await rows.update('medical_facts', values, {
          'id': fact.id,
          'profile_id': fact.profileId,
          'document_id': fact.docId,
        });
      }
      await rows.update(
        'documents',
        {'status': 'confirmed'},
        {'id': fact.docId, 'profile_id': fact.profileId},
      );
    }
    return {'status': 'confirmed'};
  }

  @override
  Future<Json> compare(String profileId, String test) async => {
    'values': [
      for (final fact in await timeline(profileId))
        if (fact.name == test) fact.toJson(),
    ],
  };

  @override
  Future<Json> visitPrep(String profileId) async => {
    'summary': 'Recorded results to bring to your visit.',
    'facts': [for (final fact in await timeline(profileId)) fact.toJson()],
    'questions': ['Which records should I bring to the appointment?'],
  };

  @override
  Future<Json> confirmReminder(String taskId) async {
    await profiles();
    final found = await rows.select('reminders', {'id': taskId});
    if (found.isEmpty) {
      throw StateError('Reminder not found in this workspace.');
    }
    await rows.update('reminders', {'confirmed': true}, {'id': taskId});
    return {'status': 'confirmed'};
  }

  Future<List<Json>> reminders() async {
    final profiles = await this.profiles();
    final result = <Json>[];
    for (final profile in profiles) {
      result.addAll(await rows.select('reminders', {'profile_id': profile.id}));
    }
    return result;
  }

  Future<void> setLanguage(String languageCode) async {
    if (!const {'en', 'hi'}.contains(languageCode)) {
      throw ArgumentError.value(languageCode, 'languageCode');
    }
    await _ensureWorkspace();
    await rows.update(
      'workspaces',
      {'language_code': languageCode},
      {'id': workspaceId},
    );
  }

  Future<String> language() async {
    await _ensureWorkspace();
    final found = await rows.select('workspaces', {'id': workspaceId});
    return found.single['language_code'] as String? ?? 'en';
  }

  Future<Json> saveReminder(Json values, {String? id}) async {
    final profileId = values['profile_id'] as String;
    await _checkProfile(profileId);
    if (id == null) return rows.insert('reminders', values);
    await rows.update('reminders', values, {'id': id, 'profile_id': profileId});
    final found = await rows.select('reminders', {
      'id': id,
      'profile_id': profileId,
    });
    if (found.isEmpty) {
      throw StateError('Reminder not found in this workspace.');
    }
    return found.single;
  }

  Future<void> completeReminder(String id, bool completed) async {
    final found = await rows.select('reminders', {'id': id});
    if (found.isEmpty) {
      throw StateError('Reminder not found in this workspace.');
    }
    await rows.update('reminders', {'completed': completed}, {'id': id});
  }

  Future<ProfileDetails> profileDetails(String profileId) async {
    await _checkProfile(profileId);
    final found = await rows.select('profile_details', {
      'profile_id': profileId,
    });
    return found.isEmpty
        ? const ProfileDetails()
        : ProfileDetails.fromJson(found.single);
  }

  Future<void> saveProfileDetails(
    String profileId,
    ProfileDetails details,
  ) async {
    await _checkProfile(profileId);
    final baseValues = {
      'insurance_provider': details.insuranceProvider,
      'insurance_id': details.insuranceId,
      'emergency_contact': details.emergencyContact,
      'emergency_phone': details.emergencyPhone,
      'notes': details.notes,
    };
    final fullValues = {
      ...baseValues,
      'age': details.age,
      'gender': details.gender,
      'height_cm': details.heightCm,
      'weight_kg': details.weightKg,
      'blood_group': details.bloodGroup,
      'allergies': details.allergies,
      'conditions': details.conditions,
    };
    final filters = {'profile_id': profileId};
    final exists = (await rows.select('profile_details', filters)).isNotEmpty;
    Future<void> write(Json payload) async {
      if (exists) {
        await rows.update('profile_details', payload, filters);
      } else {
        await rows.insert('profile_details', {...filters, ...payload});
      }
    }

    try {
      await write(fullValues);
    } catch (_) {
      // Fallback if the health-details migration has not been applied yet.
      await write(baseValues);
    }
  }

  Future<ClaimWorkspace> claimWorkspace(String profileId) async {
    await _checkProfile(profileId);
    var claims = await rows.select('claims', {'profile_id': profileId});
    if (claims.isEmpty) {
      claims = [
        await rows.insert('claims', {
          'profile_id': profileId,
          'title': 'Claim checklist',
        }),
      ];
    }
    final claimId = claims.first['id'] as String;
    var items = await rows.select('claim_items', {
      'profile_id': profileId,
      'claim_id': claimId,
    });
    if (items.isEmpty) {
      for (final label in [
        'Policy document',
        'Medical bills',
        'Discharge summary',
      ]) {
        await rows.insert('claim_items', {
          'profile_id': profileId,
          'claim_id': claimId,
          'label': label,
        });
      }
      items = await rows.select('claim_items', {
        'profile_id': profileId,
        'claim_id': claimId,
      });
    }
    final links = await rows.select('claim_documents', {
      'profile_id': profileId,
      'claim_id': claimId,
    });
    return ClaimWorkspace(
      claimId,
      [
        for (final item in items)
          ClaimItem(
            item['id'] as String,
            item['label'] as String,
            checked: item['checked'] as bool? ?? false,
          ),
      ],
      {for (final link in links) link['document_id'] as String},
    );
  }

  Future<void> saveClaimItem(
    String profileId,
    String label, {
    String? id,
    bool? checked,
  }) async {
    final claim = await claimWorkspace(profileId);
    if (id == null) {
      await rows.insert('claim_items', {
        'profile_id': profileId,
        'claim_id': claim.id,
        'label': label.trim(),
      });
    } else if (label.isEmpty) {
      await rows.delete('claim_items', {
        'profile_id': profileId,
        'claim_id': claim.id,
        'id': id,
      });
    } else {
      await rows.update(
        'claim_items',
        {'label': label, 'checked': ?checked},
        {'profile_id': profileId, 'claim_id': claim.id, 'id': id},
      );
    }
  }

  Future<void> toggleClaimDocument(
    String profileId,
    String documentId,
    bool attached,
  ) async {
    final claim = await claimWorkspace(profileId);
    final values = {
      'profile_id': profileId,
      'claim_id': claim.id,
      'document_id': documentId,
    };
    if (attached) {
      try {
        await rows.insert('claim_documents', values);
      } catch (_) {
        // Composite key makes repeated selection idempotent.
      }
    } else {
      await rows.delete('claim_documents', values);
    }
  }

  Future<Uint8List> originalDocument(
    String profileId,
    String documentId,
  ) async {
    await _checkProfile(profileId);
    final found = await rows.select('documents', {
      'id': documentId,
      'profile_id': profileId,
    });
    if (found.isEmpty || found.single['storage_path'] == null) {
      throw StateError('Original file is unavailable.');
    }
    final client =
        _client ?? (throw StateError('Supabase storage is unavailable.'));
    return client.storage
        .from('medigraph-documents')
        .download(found.single['storage_path'] as String);
  }

  @override
  Future<Json> upload(
    Uint8List bytes,
    String filename,
    String profileId,
  ) async {
    await _checkProfile(profileId);
    final extension = filename.toLowerCase().split('.').last;
    final mimeType = switch (extension) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => throw ArgumentError.value(
        filename,
        'filename',
        'Unsupported document type',
      ),
    };
    final documentId = const Uuid().v4();
    final safeName = filename.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final path = '$ownerId/$profileId/$documentId-$safeName';
    final client =
        _client ?? (throw StateError('Supabase storage is unavailable.'));
    await client.storage
        .from('medigraph-documents')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mimeType),
        );
    try {
      await rows.insert('documents', {
        'id': documentId,
        'profile_id': profileId,
        'title': filename,
        'document_date': DateTime.now().toIso8601String().split('T').first,
        'status': 'uploaded',
        'filename': filename,
        'storage_bucket': 'medigraph-documents',
        'storage_path': path,
      });
    } catch (_) {
      await client.storage.from('medigraph-documents').remove([path]);
      rethrow;
    }
    return {'job_id': documentId};
  }

  @override
  Future<Json> job(String jobId) async {
    final found = await rows.select('documents', {'id': jobId});
    if (found.isEmpty) return {'status': 'failed', 'facts': []};
    final doc = found.single;
    final facts = await rows.select('medical_facts', {'document_id': jobId});
    return {
      'status': 'complete',
      'document_id': jobId,
      'facts': [for (final row in facts) _fact(row).toJson()],
      'filename': doc['filename'] ?? doc['title'],
    };
  }

  @override
  Future<Json> ask({
    String? text,
    Uint8List? audio,
    String language = 'en',
    String? profileId,
  }) => Future.error(UnsupportedError('Question answering is not connected.'));
}
