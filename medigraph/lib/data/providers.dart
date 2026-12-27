import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config.dart';
import 'medical_repository.dart';
import 'mock_medical_repository.dart';
import 'models.dart';

final medicalRepositoryProvider = Provider<MedicalRepository>((ref) {
  if (AppConfig.useMock) return MockMedicalRepository();
  if (AppConfig.apiBaseUrl.isEmpty) {
    throw StateError('Set API_BASE_URL when USE_MOCK is false.');
  }
  return ApiMedicalRepository(
    Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl)),
    local: MockMedicalRepository(),
  );
});

final profilesProvider = FutureProvider<List<FamilyProfile>>(
  (ref) => ref.watch(medicalRepositoryProvider).profiles(),
);

final documentsProvider = FutureProvider.family<List<MedicalDocument>, String>(
  (ref, id) => ref.watch(medicalRepositoryProvider).documents(id),
);

class SelectedProfile extends Notifier<String> {
  @override
  String build() => 'p1';
  void select(String id) => state = id;
}

final selectedProfileProvider = NotifierProvider<SelectedProfile, String>(
  SelectedProfile.new,
);

final timelineProvider = FutureProvider.family<List<MedicalFact>, String>(
  (ref, id) => ref.watch(medicalRepositoryProvider).timeline(id),
);
