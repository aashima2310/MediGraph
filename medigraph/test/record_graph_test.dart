import 'package:flutter_test/flutter_test.dart';
import 'package:medigraph/data/record_graph.dart';

void main() {
  test('Graph API response preserves nodes and edges', () {
    final graph = MedicalGraph.fromJson({
      'nodes': [
        {
          'id': 'profile:p1',
          'label': 'Riya',
          'kind': 'Patient',
          'column': 0,
          'fact': null,
        },
        {
          'id': 'document:d1',
          'label': 'Report',
          'kind': 'Document',
          'column': 1,
          'fact': null,
        },
      ],
      'edges': [
        {'source': 'profile:p1', 'target': 'document:d1'},
      ],
    });
    expect(graph.nodes, hasLength(2));
    expect(graph.edges.single, ('profile:p1', 'document:d1'));
  });

  test('Graph API response rejects missing edge endpoints', () {
    expect(
      () => MedicalGraph.fromJson({
        'nodes': [
          {
            'id': 'profile:p1',
            'label': 'Riya',
            'kind': 'Patient',
            'column': 0,
            'fact': null,
          },
        ],
        'edges': [
          {'source': 'profile:p1', 'target': 'missing'},
        ],
      }),
      throwsFormatException,
    );
  });
}
