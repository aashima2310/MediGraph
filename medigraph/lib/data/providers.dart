import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config.dart';
import 'medical_repository.dart';
import 'mock_medical_repository.dart';
import 'models.dart';
import 'supabase_records.dart';

/// Supply a database repository when embedding the app with a configured client.
final supabaseClientProvider = Provider<SupabaseClient?>(
  (ref) => AppConfig.supabaseEnabled ? Supabase.instance.client : null,
);

final authUserProvider = StreamProvider<User?>((ref) async* {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) {
    yield null;
    return;
  }
  yield client.auth.currentUser;
  await for (final state in client.auth.onAuthStateChange) {
    yield state.session?.user;
  }
});

final databaseRepositoryProvider = Provider<DatabaseMedicalRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final auth = ref.watch(authUserProvider);
  final user = auth.hasValue ? auth.value : client?.auth.currentUser;
  if (client == null || user == null) return null;
  return DatabaseMedicalRepository(
    SupabaseRecordRows(client),
    workspaceId: user.id,
    ownerId: user.id,
    accountName:
        user.userMetadata?['full_name'] as String? ??
        user.userMetadata?['name'] as String? ??
        user.email?.split('@').first ??
        'My family',
  );
});

/// Sends the signed-in user's token so the API can check profile ownership.
Dio _apiClient() {
  final dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
  if (AppConfig.supabaseEnabled) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token =
              Supabase.instance.client.auth.currentSession?.accessToken;
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
      ),
    );
  }
  return dio;
}

final medicalRepositoryProvider = Provider<MedicalRepository>((ref) {
  final database = ref.watch(databaseRepositoryProvider);
  if (database != null && AppConfig.apiBaseUrl.isNotEmpty) {
    return ApiMedicalRepository(
      _apiClient(),
      local: database,
    );
  }
  if (database != null) return database;
  if (AppConfig.useMock) return MockMedicalRepository();
  if (AppConfig.apiBaseUrl.isEmpty) {
    throw StateError('Set API_BASE_URL when USE_MOCK is false.');
  }
  return ApiMedicalRepository(
    _apiClient(),
    local: MockMedicalRepository(),
  );
});

final profilesProvider = FutureProvider<List<FamilyProfile>>(
  (ref) => ref.watch(medicalRepositoryProvider).profiles(),
);

final documentsProvider = FutureProvider.family<List<MedicalDocument>, String>(
  (ref, id) async =>
      id.isEmpty ? const [] : ref.watch(medicalRepositoryProvider).documents(id),
);

final originalDocumentProvider =
    FutureProvider.family<Uint8List, (String profileId, String documentId)>((
      ref,
      key,
    ) {
      final database = ref.watch(databaseRepositoryProvider);
      if (database == null) {
        throw StateError(
          'Private document storage requires a signed-in account.',
        );
      }
      return database.originalDocument(key.$1, key.$2);
    });

class SelectedProfile extends Notifier<String> {
  String _selected = '';
  @override
  String build() {
    if (ref.watch(databaseRepositoryProvider) != null) {
      final profiles = ref.watch(profilesProvider).value;
      if (profiles == null || profiles.isEmpty) return '';
      if (!profiles.any((p) => p.id == _selected)) {
        _selected = profiles.first.id;
      }
      return _selected;
    }
    return _selected.isEmpty ? 'p1' : _selected;
  }

  void select(String id) {
    _selected = id;
    state = id;
  }
}

final selectedProfileProvider = NotifierProvider<SelectedProfile, String>(
  SelectedProfile.new,
);

final timelineProvider = FutureProvider.family<List<MedicalFact>, String>(
  (ref, id) async =>
      id.isEmpty ? const [] : ref.watch(medicalRepositoryProvider).timeline(id),
);
