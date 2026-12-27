import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config.dart';
import 'models.dart';

class GraphNode {
  const GraphNode(this.id, this.label, this.kind, this.column, this.fact);
  final String id;
  final String label;
  final String kind;
  final int column;
  final MedicalFact? fact;
}

class MedicalGraph {
  const MedicalGraph(this.nodes, this.edges);
  final List<GraphNode> nodes;
  final List<(String, String)> edges;

  factory MedicalGraph.fromJson(Json json) {
    final nodes = [
      for (final raw in json['nodes'] as List)
        GraphNode(
          raw['id'] as String,
          raw['label'] as String,
          raw['kind'] as String,
          raw['column'] as int,
          raw['fact'] == null
              ? null
              : MedicalFact.fromJson(
                  Map<String, dynamic>.from(raw['fact'] as Map),
                ),
        ),
    ];
    final ids = nodes.map((n) => n.id).toSet();
    final edges = [
      for (final raw in json['edges'] as List)
        (raw['source'] as String, raw['target'] as String),
    ];
    if (nodes.isEmpty ||
        ids.length != nodes.length ||
        nodes.any((n) => n.column < 0 || n.column > 3) ||
        edges.any((e) => !ids.contains(e.$1) || !ids.contains(e.$2))) {
      throw const FormatException('Invalid graph structure');
    }
    return MedicalGraph(nodes, edges);
  }

  /// Local graph used by the existing demo and when no graph API is configured.
  factory MedicalGraph.fromRecords(
    String profileId,
    String name,
    List<MedicalFact> facts,
    List<MedicalDocument> documents,
  ) {
    final nodes = [GraphNode('profile:$profileId', name, 'Patient', 0, null)];
    final edges = <(String, String)>[];
    final docs = <String, String>{};
    final tests = <String, String>{};
    for (var i = 0; i < facts.length; i++) {
      final f = facts[i];
      final doc = docs.putIfAbsent(f.docId, () {
        final id = 'document:${f.docId}';
        final title = documents
            .where((d) => d.id == f.docId)
            .firstOrNull
            ?.title;
        nodes.add(
          GraphNode(id, title ?? 'Document ${f.docId}', 'Document', 1, f),
        );
        edges.add((nodes.first.id, id));
        return id;
      });
      final test = tests.putIfAbsent(f.name.trim().toLowerCase(), () {
        final id = 'test:${f.name.trim().toLowerCase()}';
        nodes.add(GraphNode(id, f.name, 'Test', 3, f));
        return id;
      });
      final result = 'result:$i';
      nodes.add(
        GraphNode(
          result,
          '${f.name}: ${f.value} ${f.unit}'.trim(),
          'Result',
          2,
          f,
        ),
      );
      edges.add((doc, result));
      edges.add((result, test));
    }
    return MedicalGraph(nodes, edges);
  }
}

final graphApiProvider = FutureProvider.family<MedicalGraph, String>((
  ref,
  id,
) async {
  final dio = Dio(BaseOptions(baseUrl: AppConfig.graphApiBaseUrl));
  ref.onDispose(() => dio.close());
  final response = await dio.get<Json>('/graph/${Uri.encodeComponent(id)}');
  return MedicalGraph.fromJson(response.data!);
});
