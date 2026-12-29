import 'dart:typed_data';

typedef Json = Map<String, dynamic>;

class VoiceQuestion {
  const VoiceQuestion(this.audio);
  final Uint8List audio;
}

class ProfileDetails {
  const ProfileDetails({
    this.insuranceProvider = '',
    this.insuranceId = '',
    this.emergencyContact = '',
    this.emergencyPhone = '',
    this.notes = '',
    this.age,
    this.gender = '',
    this.heightCm,
    this.weightKg,
    this.bloodGroup = '',
    this.allergies = '',
    this.conditions = '',
  });
  final String insuranceProvider;
  final String insuranceId;
  final String emergencyContact;
  final String emergencyPhone;
  final String notes;
  final int? age;
  final String gender;
  final double? heightCm;
  final double? weightKg;
  final String bloodGroup;
  final String allergies;
  final String conditions;

  double? get bmi {
    final h = heightCm;
    final w = weightKg;
    if (h == null || w == null || h <= 0 || w <= 0) return null;
    final meters = h / 100.0;
    return double.parse((w / (meters * meters)).toStringAsFixed(1));
  }

  String get bmiLabel {
    final value = bmi;
    if (value == null) return '';
    if (value < 18.5) return 'Underweight';
    if (value < 25.0) return 'Normal';
    if (value < 30.0) return 'Overweight';
    return 'Obese';
  }

  bool get hasHealthBasics =>
      age != null ||
      gender.isNotEmpty ||
      heightCm != null ||
      weightKg != null ||
      bloodGroup.isNotEmpty ||
      allergies.isNotEmpty ||
      conditions.isNotEmpty;

  ProfileDetails copyWith({
    String? insuranceProvider,
    String? insuranceId,
    String? emergencyContact,
    String? emergencyPhone,
    String? notes,
    int? age,
    String? gender,
    double? heightCm,
    double? weightKg,
    String? bloodGroup,
    String? allergies,
    String? conditions,
  }) => ProfileDetails(
    insuranceProvider: insuranceProvider ?? this.insuranceProvider,
    insuranceId: insuranceId ?? this.insuranceId,
    emergencyContact: emergencyContact ?? this.emergencyContact,
    emergencyPhone: emergencyPhone ?? this.emergencyPhone,
    notes: notes ?? this.notes,
    age: age ?? this.age,
    gender: gender ?? this.gender,
    heightCm: heightCm ?? this.heightCm,
    weightKg: weightKg ?? this.weightKg,
    bloodGroup: bloodGroup ?? this.bloodGroup,
    allergies: allergies ?? this.allergies,
    conditions: conditions ?? this.conditions,
  );

  static int? _parseInt(dynamic raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    return int.tryParse(raw.toString().trim());
  }

  static double? _parseDouble(dynamic raw) {
    if (raw == null) return null;
    if (raw is double) return raw;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString().trim());
  }

  factory ProfileDetails.fromJson(Map<String, dynamic> json) => ProfileDetails(
    insuranceProvider: json['insurance_provider'] as String? ?? '',
    insuranceId: json['insurance_id'] as String? ?? '',
    emergencyContact: json['emergency_contact'] as String? ?? '',
    emergencyPhone: json['emergency_phone'] as String? ?? '',
    notes: json['notes'] as String? ?? '',
    age: _parseInt(json['age']),
    gender: json['gender'] as String? ?? '',
    heightCm: _parseDouble(json['height_cm']),
    weightKg: _parseDouble(json['weight_kg']),
    bloodGroup: json['blood_group'] as String? ?? '',
    allergies: json['allergies'] as String? ?? '',
    conditions: json['conditions'] as String? ?? '',
  );

  Json toJson() => {
    'insurance_provider': insuranceProvider,
    'insurance_id': insuranceId,
    'emergency_contact': emergencyContact,
    'emergency_phone': emergencyPhone,
    'notes': notes,
    'age': age,
    'gender': gender,
    'height_cm': heightCm,
    'weight_kg': weightKg,
    'blood_group': bloodGroup,
    'allergies': allergies,
    'conditions': conditions,
  };
}

class ClaimItem {
  const ClaimItem(this.id, this.label, {this.checked = false});
  final String id;
  final String label;
  final bool checked;
  ClaimItem toggle() => ClaimItem(id, label, checked: !checked);
}

class ClaimWorkspace {
  const ClaimWorkspace(this.id, this.items, this.attachedDocuments);
  final String id;
  final List<ClaimItem> items;
  final Set<String> attachedDocuments;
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
    this.id,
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
  final String? id;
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
    id: id,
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
    id: json['id'] as String?,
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
    'id': ?id,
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
