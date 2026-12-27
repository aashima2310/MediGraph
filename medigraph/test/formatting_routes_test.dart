import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/core/formatting.dart';
import 'package:medigraph/core/routes.dart';

void main() {
  test('Dates retain the existing long and short display formats', () {
    final date = DateTime(2026, 11, 2);
    expect(displayDate(date), '2 Nov 2026');
    expect(displayShortDate(date), '2 Nov');
  });

  test('Source and comparison routes preserve encoded parameters', () {
    final source = Uri.parse(AppRoutes.source('doc/a', 2, 'profile a'));
    expect(source.pathSegments, ['source', 'doc/a']);
    expect(source.queryParameters, {'page': '2', 'profile': 'profile a'});
    final compare = Uri.parse(AppRoutes.compareTest('Vitamin D'));
    expect(compare.queryParameters['test'], 'Vitamin D');
  });
}
