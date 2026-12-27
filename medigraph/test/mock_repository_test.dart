import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/data/mock_medical_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Mock records are scoped to their profile and retain source pages',
    () async {
      final repository = MockMedicalRepository();
      final profiles = await repository.profiles();
      expect(profiles, hasLength(3));
      final facts = await repository.timeline(profiles.first.id);
      expect(facts, isNotEmpty);
      expect(
        facts.every((f) => f.profileId == profiles.first.id && f.page > 0),
        isTrue,
      );
      final documents = await repository.documents(profiles.first.id);
      expect(facts.every((f) => documents.any((d) => d.id == f.docId)), isTrue);
      expect(await repository.timeline(profiles.last.id), isEmpty);
      expect(await repository.timeline('unknown'), isEmpty);
    },
  );
}
