import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
  const MedicalGraph(
    this.nodes,
    this.edges, {
    this.relations = const {},
    this.backend,
  });
  final List<GraphNode> nodes;
  final List<(String, String)> edges;
  final Map<(String, String), String> relations;
  final String? backend;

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
    final edges = <(String, String)>[];
    final relations = <(String, String), String>{};
    for (final raw in json['edges'] as List) {
      final edge = (raw['source'] as String, raw['target'] as String);
      edges.add(edge);
      final rel = raw['relation'] as String?;
      if (rel != null && rel.isNotEmpty) {
        relations[edge] = rel;
      }
    }
    if (nodes.isEmpty ||
        ids.length != nodes.length ||
        nodes.any((n) => n.column < 0 || n.column > 3) ||
        edges.any((e) => !ids.contains(e.$1) || !ids.contains(e.$2))) {
      throw const FormatException('Invalid graph structure');
    }
    return MedicalGraph(
      nodes,
      edges,
      relations: relations,
      backend: json['backend'] as String?,
    );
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
    final relations = <(String, String), String>{};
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
        final edge = (nodes.first.id, id);
        edges.add(edge);
        relations[edge] = 'HAS_DOCUMENT';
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
      final hasResult = (doc, result);
      final measures = (result, test);
      edges.add(hasResult);
      edges.add(measures);
      relations[hasResult] = 'HAS_RESULT';
      relations[measures] = 'MEASURES';
    }
    return MedicalGraph(
      nodes,
      edges,
      relations: relations,
      backend: 'local',
    );
  }
}

String effectiveGraphBaseUrl() => AppConfig.graphApiBaseUrl.isNotEmpty
    ? AppConfig.graphApiBaseUrl
    : AppConfig.apiBaseUrl;

final graphApiProvider = FutureProvider.family<MedicalGraph, String>((
  ref,
  id,
) async {
  final baseUrl = effectiveGraphBaseUrl();
  final dio = Dio(BaseOptions(baseUrl: baseUrl));
  if (AppConfig.supabaseEnabled && baseUrl == AppConfig.apiBaseUrl) {
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (token != null) {
      dio.options.headers['Authorization'] = 'Bearer $token';
    }
  }
  ref.onDispose(() => dio.close());
  final response = await dio.get<Json>('/graph/${Uri.encodeComponent(id)}');
  return MedicalGraph.fromJson(response.data!);
});
