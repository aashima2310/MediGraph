import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'models.dart';

abstract interface class MedicalRepository {
  Future<List<FamilyProfile>> profiles();
  Future<FamilyProfile> addProfile(String name, String relationship);
  Future<List<MedicalDocument>> documents(String profileId);
  Future<void> deleteDocument(String id);
  Future<List<MedicalFact>> timeline(
    String profileId, {
    DateTime? from,
    DateTime? to,
  });
  Future<Json> upload(Uint8List bytes, String filename, String profileId);
  Future<Json> job(String jobId);
  Future<Json> confirmFacts(List<MedicalFact> facts);
  Future<Json> compare(String profileId, String test);
  Future<Json> ask({
    String? text,
    Uint8List? audio,
    String language = 'en',
    String? profileId,
  });
  Future<Json> confirmReminder(String taskId);
  Future<Json> visitPrep(String profileId);
}

class ApiMedicalRepository implements MedicalRepository {
  ApiMedicalRepository(this._dio, {required MedicalRepository local})
    : _local = local;
  final Dio _dio;
  final MedicalRepository _local;

  Future<List<Json>> chatHistory(String profileId) async {
    final data = _object(
      await _dio.get('/chat/${Uri.encodeComponent(profileId)}'),
    );
    return [
      for (final item in data['messages'] as List? ?? [])
        Map<String, dynamic>.from(item as Map),
    ];
  }

  // TODO(backend): Confirm response envelopes and fields with the FastAPI contract.
  Json _object(Response<dynamic> response) =>
      Map<String, dynamic>.from(response.data as Map);

  // TODO(backend): Profile and document list endpoints are not defined yet.
  @override
  Future<List<FamilyProfile>> profiles() => _local.profiles();
  // TODO(backend): Family profile creation endpoint is not defined.
  @override
  Future<FamilyProfile> addProfile(String name, String relationship) =>
      _local.addProfile(name, relationship);
  @override
  Future<List<MedicalDocument>> documents(String profileId) =>
      _local.documents(profileId);
  // TODO(backend): Document deletion endpoint is not defined.
  @override
  Future<void> deleteDocument(String id) => _local.deleteDocument(id);

  @override
  Future<List<MedicalFact>> timeline(
    String profileId, {
    DateTime? from,
    DateTime? to,
  }) async {
    final data = _object(
      await _dio.get(
        '/timeline/${Uri.encodeComponent(profileId)}',
        queryParameters: {
          // TODO(backend): Confirm date filter names and event/conflict envelope.
          if (from != null) 'from': from.toIso8601String(),
          if (to != null) 'to': to.toIso8601String(),
        },
      ),
    );
    return MedicalFact.listFromJson(data['events'] as List);
  }

  @override
  Future<Json> upload(
    Uint8List bytes,
    String filename,
    String profileId,
  ) async {
    return _object(
      await _dio.post(
        '/documents/upload',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(bytes, filename: filename),
          'profile_id': profileId,
        }),
      ),
    );
  }

  @override
  Future<Json> job(String jobId) async =>
      _object(await _dio.get('/jobs/${Uri.encodeComponent(jobId)}'));
  @override
  Future<Json> confirmFacts(List<MedicalFact> facts) async => _object(
    await _dio.post(
      '/facts/confirm',
      data: {
        // TODO(backend): Confirm approval payload.
        'facts': facts.map((f) => f.toJson()).toList(),
      },
    ),
  );
  @override
  Future<Json> compare(String profileId, String test) async => _object(
    await _dio.get(
      '/compare/${Uri.encodeComponent(profileId)}/${Uri.encodeComponent(test)}',
    ),
  );
  @override
  Future<Json> ask({
    String? text,
    Uint8List? audio,
    String language = 'en',
    String? profileId,
  }) async => _object(
    await _dio.post(
      '/qa/ask',
      data: audio == null
          // TODO(backend): Confirm profile_id for questions.
          ? {'text': text, 'language': language, 'profile_id': ?profileId}
          : FormData.fromMap({
              'audio': MultipartFile.fromBytes(audio, filename: 'question.wav'),
              'language': language,
              'profile_id': ?profileId,
            }),
    ),
  );
  @override
  Future<Json> confirmReminder(String taskId) async => _object(
    await _dio.post(
      '/reminders/confirm',
      data: {
        // TODO(backend): Confirm task ID field.
        'task_id': taskId,
      },
    ),
  );
  @override
  Future<Json> visitPrep(String profileId) async =>
      _object(await _dio.post('/visit-prep/${Uri.encodeComponent(profileId)}'));
}
