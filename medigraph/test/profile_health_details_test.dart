import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/data/models.dart';

void main() {
  test('ProfileDetails parses health basics and calculates BMI', () {
    final details = ProfileDetails.fromJson({
      'insurance_provider': 'DemoCare',
      'age': '58',
      'gender': 'Female',
      'height_cm': '160',
      'weight_kg': 64,
      'blood_group': 'B+',
      'allergies': 'Penicillin',
      'conditions': 'Thyroid',
    });

    expect(details.hasHealthBasics, isTrue);
    expect(details.age, 58);
    expect(details.gender, 'Female');
    expect(details.heightCm, 160.0);
    expect(details.weightKg, 64.0);
    expect(details.bloodGroup, 'B+');
    expect(details.allergies, 'Penicillin');
    expect(details.conditions, 'Thyroid');
    expect(details.bmi, 25.0);
    expect(details.bmiLabel, 'Overweight');
    expect(details.toJson()['blood_group'], 'B+');
  });

  test('ProfileDetails handles empty or legacy rows safely', () {
    final empty = ProfileDetails.fromJson({'notes': 'none'});
    expect(empty.hasHealthBasics, isFalse);
    expect(empty.bmi, isNull);
    expect(empty.bmiLabel, '');
  });
}
