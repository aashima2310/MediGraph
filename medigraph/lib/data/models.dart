import 'dart:typed_data';

typedef Json = Map<String, dynamic>;

class VoiceQuestion {
  const VoiceQuestion(this.audio);
  final Uint8List audio;
}

class FamilyProfile {
  const FamilyProfile({
    required this.id,
    required this.name,
    required this.relationship,
  });
  final String id;
  final String name;
  final String relationship;

  factory FamilyProfile.fromJson(Json json) => FamilyProfile(
    id: json['id'] as String,
    name: json['name'] as String,
    relationship: json['relationship'] as String,
  );
}

class MedicalDocument {
  const MedicalDocument({
    required this.id,
    required this.title,
    required this.date,
    this.status = 'confirmed',
  });
  final String id;
  final String title;
  final DateTime date;
  final String status;

  factory MedicalDocument.fromJson(Json json) => MedicalDocument(
    id: json['id'] as String,
    title: json['title'] as String,
    date: DateTime.parse(json['date'] as String),
    status: json['status'] as String? ?? 'confirmed',
  );
}

class MedicalFact {
  const MedicalFact({
    required this.profileId,
    required this.type,
    required this.name,
    required this.value,
    required this.unit,
    required this.refRange,
    required this.date,
    required this.docId,
    required this.page,
    required this.box,
    required this.confidence,
    required this.status,
  });
  final String profileId;
  final String type;
  final String name;
  final String value;
  final String unit;
  final String refRange;
  final DateTime date;
  final String docId;
  final int page;
  final List<double> box;
  final double confidence;
  final String status;

  static List<MedicalFact> listFromJson(List<dynamic> items) => items
      .map(
        (item) => MedicalFact.fromJson(Map<String, dynamic>.from(item as Map)),
      )
      .toList();

  MedicalFact copyWith({
    String? value,
    String? status,
    String? name,
    String? type,
    String? unit,
    String? refRange,
    DateTime? date,
  }) => MedicalFact(
    profileId: profileId,
    type: type ?? this.type,
    name: name ?? this.name,
    value: value ?? this.value,
    unit: unit ?? this.unit,
    refRange: refRange ?? this.refRange,
    date: date ?? this.date,
    docId: docId,
    page: page,
    box: box,
    confidence: confidence,
    status: status ?? this.status,
  );

  factory MedicalFact.fromJson(Json json) => MedicalFact(
    profileId: json['profile_id'] as String,
    type: json['type'] as String,
    name: json['name'] as String,
    value: json['value'].toString(),
    unit: json['unit'] as String,
    refRange: json['ref_range'] as String,
    date: DateTime.parse(json['date'] as String),
    docId: json['doc_id'] as String,
    page: json['page'] as int,
    box: (json['box'] as List).map((e) => (e as num).toDouble()).toList(),
    confidence: (json['confidence'] as num).toDouble(),
    status: json['status'] as String,
  );

  Json toJson() => {
    'profile_id': profileId,
    'type': type,
    'name': name,
    'value': value,
    'unit': unit,
    'ref_range': refRange,
    'date': date.toIso8601String().split('T').first,
    'doc_id': docId,
    'page': page,
    'box': box,
    'confidence': confidence,
    'status': status,
  };
}
