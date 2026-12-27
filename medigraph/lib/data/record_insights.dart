import 'models.dart';

enum TimelineCategory {
  tests,
  visits,
  prescriptions,
  followUps,
  admissions,
  other,
}

/// Classifies only types supplied by the record source.
TimelineCategory timelineCategory(String type) {
  final normalized = type.trim().toLowerCase().replaceAll(RegExp(r'[ _-]'), '');
  return switch (normalized) {
    'lab' || 'test' || 'tests' || 'laboratory' => TimelineCategory.tests,
    'visit' || 'visits' || 'consultation' => TimelineCategory.visits,
    'prescription' ||
    'prescriptions' ||
    'medicine' ||
    'medication' ||
    'rx' => TimelineCategory.prescriptions,
    'followup' || 'followups' || 'reminder' => TimelineCategory.followUps,
    'admission' ||
    'hospitalization' ||
    'hospitalisation' => TimelineCategory.admissions,
    _ => TimelineCategory.other,
  };
}

/// Possible duplicates or differing values for the same test and date.
/// These groups are for user review and do not determine which value is correct.
List<List<MedicalFact>> reviewGroups(List<MedicalFact> facts) {
  final groups = <String, List<MedicalFact>>{};
  for (final fact in facts) {
    final day = fact.date.toIso8601String().split('T').first;
    final key =
        '${fact.profileId}|${fact.type.trim().toLowerCase()}|${fact.name.trim().toLowerCase()}|$day';
    groups.putIfAbsent(key, () => []).add(fact);
  }
  return groups.values.where((group) => group.length > 1).toList();
}
