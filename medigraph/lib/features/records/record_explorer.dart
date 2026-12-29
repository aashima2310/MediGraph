import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../data/record_insights.dart';
import '../../data/record_graph.dart';
import '../../widgets/controls.dart';
import '../../widgets/hover_info.dart';
import '../../widgets/screen.dart';
import '../../widgets/status.dart';
import 'records.dart';

class ConflictReviewScreen extends ConsumerWidget {
  const ConflictReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectedProfileProvider);
    return ScreenFrame(
      title: 'Review possible conflicts',
      subtitle: 'Compare records before deciding what needs correction',
      icon: Icons.fact_check_outlined,
      back: true,
      children: [
        ref
            .watch(timelineProvider(id))
            .when(
              loading: () => const LoadingState(),
              error: (_, _) => RetryButton(
                onPressed: () => ref.invalidate(timelineProvider(id)),
              ),
              data: (facts) {
                final groups = reviewGroups(facts);
                if (groups.isEmpty) {
                  return const LocalText(
                    'No duplicate test entries found on the same date.',
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const LocalText(
                      'These entries share a test name and date. They may represent separate tests. Check each source.',
                    ),
                    for (final group in groups) ...[
                      const SizedBox(height: 12),
                      SurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SectionTitle(group.first.name),
                            Text(displayDate(group.first.date)),
                            for (final fact in group)
                              TextButton.icon(
                                onPressed: () => openSource(context, fact),
                                icon: const Icon(Icons.description_outlined),
                                label: Text(
                                  '${fact.value} ${fact.unit} · ${fact.docId} · Page ${fact.page}',
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
      ],
    );
  }
}

class RecordGraphScreen extends ConsumerWidget {
  const RecordGraphScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectedProfileProvider);
    final name =
        ref
            .watch(profilesProvider)
            .value
            ?.where((p) => p.id == id)
            .firstOrNull
            ?.name ??
        id;
    final documents =
        ref.watch(documentsProvider(id)).value ?? const <MedicalDocument>[];
    return ScreenFrame(
      title: 'Medical knowledge graph',
      subtitle: 'Explore connections in the selected profile',
      icon: Icons.account_tree_outlined,
      back: true,
      children: [
        if (effectiveGraphBaseUrl().isNotEmpty && id.isNotEmpty)
          ref
              .watch(graphApiProvider(id))
              .when(
                loading: () => const LoadingState(),
                error: (_, _) => RetryButton(
                  onPressed: () => ref.invalidate(graphApiProvider(id)),
                ),
                data: (graph) => graph.nodes.length <= 1
                    ? const LocalText(
                        'No recorded facts are available to connect.',
                      )
                    : _RecordGraph(
                        graph: graph,
                        onRefresh: () => ref.invalidate(graphApiProvider(id)),
                      ),
              )
        else
          ref
              .watch(timelineProvider(id))
              .when(
                loading: () => const LoadingState(),
                error: (_, _) => RetryButton(
                  onPressed: () => ref.invalidate(timelineProvider(id)),
                ),
                data: (facts) => facts.isEmpty
                    ? const LocalText(
                        'No recorded facts are available to connect.',
                      )
                    : _RecordGraph(
                        graph: MedicalGraph.fromRecords(
                          id,
                          name,
                          facts,
                          documents,
                        ),
                      ),
              ),
      ],
    );
  }
}

class _RecordGraph extends StatefulWidget {
  const _RecordGraph({required this.graph, this.onRefresh});
  final MedicalGraph graph;
  final VoidCallback? onRefresh;
  @override
  State<_RecordGraph> createState() => _RecordGraphState();
}

class _RecordGraphState extends State<_RecordGraph> {
  final _transform = TransformationController();
  int _selected = 0;
  double _fit = 0;
  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final columns = List.generate(4, (_) => <GraphNode>[]);
    final positions = <String, (int, int)>{};
    for (final node in widget.graph.nodes) {
      positions[node.id] = (node.column, columns[node.column].length);
      columns[node.column].add(node);
    }
    final edges = <(int, int, int, int)>[
      for (final edge in widget.graph.edges)
        (
          positions[edge.$1]!.$1,
          positions[edge.$1]!.$2,
          positions[edge.$2]!.$1,
          positions[edge.$2]!.$2,
        ),
    ];
    final nodes = [for (final column in columns) ...column];
    final selected = nodes[math.min(_selected, nodes.length - 1)];
    final rows = columns.map((c) => c.length).reduce(math.max);
    final height = math.max(180.0, rows * 72.0 + 24);
    const width = 640.0;
    const nodeWidth = 132.0;
    const nodeHeight = 52.0;
    Offset position(int col, int row) =>
        Offset(12 + col * 160.0, 12 + row * 72.0);
    final incomingRels = [
      for (final edge in widget.graph.edges)
        if (edge.$2 == selected.id) widget.graph.relations[edge] ?? 'CONNECTED',
    ];
    final outgoingRels = [
      for (final edge in widget.graph.edges)
        if (edge.$1 == selected.id) widget.graph.relations[edge] ?? 'CONNECTED',
    ];
    final sourceLabel = switch (widget.graph.backend) {
      'neo4j' => 'Neo4j graph',
      'supabase' => 'Supabase graph',
      'local' => 'Local records',
      _ => 'Graph API',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Chip(
              avatar: const Icon(Icons.hub_outlined, size: 16),
              label: Text(sourceLabel),
            ),
            Chip(label: Text('${widget.graph.nodes.length} nodes')),
            Chip(label: Text('${widget.graph.edges.length} links')),
            if (widget.onRefresh != null)
              IconButton(
                tooltip: 'Refresh graph',
                onPressed: widget.onRefresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
          ],
        ),
        const SizedBox(height: 6),
        const LocalText(
          'Pinch to zoom, drag to explore, or select a node for details.',
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final fit = math.min(1.0, constraints.maxWidth / width);
            if (_fit != fit) {
              _fit = fit;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  _transform.value = Matrix4.diagonal3Values(fit, fit, 1);
                }
              });
            }
            return SizedBox(
              height: 320,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadii.card),
                child: ColoredBox(
                  color: Colors.white,
                  child: InteractiveViewer(
                    constrained: false,
                    alignment: Alignment.topLeft,
                    transformationController: _transform,
                    minScale: .2,
                    maxScale: 2,
                    boundaryMargin: const EdgeInsets.all(40),
                    child: SizedBox(
                      width: width,
                      height: height,
                      child: Stack(
                        children: [
                          CustomPaint(
                            size: Size(width, height),
                            painter: _Edges(
                              edges,
                              position,
                              nodeWidth,
                              nodeHeight,
                            ),
                          ),
                          for (var c = 0; c < columns.length; c++)
                            for (var r = 0; r < columns[c].length; r++)
                              Positioned(
                                left: position(c, r).dx,
                                top: position(c, r).dy,
                                width: nodeWidth,
                                height: nodeHeight,
                                child: _GraphNode(
                                  node: columns[c][r],
                                  selected: identical(selected, columns[c][r]),
                                  onTap: () => setState(
                                    () => _selected =
                                        columns
                                            .take(c)
                                            .fold<int>(
                                              0,
                                              (n, col) => n + col.length,
                                            ) +
                                        r,
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        TextButton.icon(
          onPressed: () => setState(
            () => _transform.value = Matrix4.diagonal3Values(_fit, _fit, 1),
          ),
          icon: const Icon(Icons.fit_screen_rounded),
          label: const Text('Fit graph to width'),
        ),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LocalText(selected.kind),
              SectionTitle(selected.label),
              if (incomingRels.isNotEmpty || outgoingRels.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final rel in {...incomingRels, ...outgoingRels})
                      Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(rel, style: const TextStyle(fontSize: 11)),
                      ),
                  ],
                ),
              ],
              if (selected.fact case final fact?) ...[
                Text(displayDate(fact.date)),
                TextButton(
                  onPressed: () => openSource(context, fact),
                  child: const Text('Open source'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _GraphNode extends StatelessWidget {
  const _GraphNode({
    required this.node,
    required this.selected,
    required this.onTap,
  });
  final GraphNode node;
  final bool selected;
  final VoidCallback onTap;
  Color _kindColor(String kind) => switch (kind) {
    'Patient' => AppColors.violet,
    'Document' => AppColors.teal,
    'Result' => AppColors.pink,
    'Test' => AppColors.amber,
    _ => AppColors.violet,
  };

  @override
  Widget build(BuildContext context) {
    final accent = _kindColor(node.kind);
    final hoverContent = node.fact != null
        ? FactHoverDetails(
            fact: node.fact!,
            titleOverride: '${node.kind}: ${node.label}',
            footer: 'Click node to inspect details',
          )
        : HoverInfoPanel(
            title: node.label,
            subtitle: 'Family profile root node in the knowledge graph.',
            badge: node.kind,
            badgeColor: accent,
            icon: Icons.person_outline_rounded,
          );
    return HoverInfo(
      content: hoverContent,
      child: Material(
        color: selected ? accent.withValues(alpha: .14) : AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? accent : accent.withValues(alpha: .45),
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      node.kind,
                      style: TextStyle(fontSize: 11, color: accent),
                    ),
                  ),
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(node.label, maxLines: 1),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Edges extends CustomPainter {
  const _Edges(this.edges, this.position, this.width, this.height);
  final List<(int, int, int, int)> edges;
  final Offset Function(int, int) position;
  final double width;
  final double height;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.lilac
      ..strokeWidth = 2;
    for (final (a, b, c, d) in edges) {
      final start = position(a, b) + Offset(width, height / 2);
      final end = position(c, d) + Offset(0, height / 2);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(start.dx + 12, start.dy, end.dx - 12, end.dy, end.dx, end.dy);
      canvas.drawPath(path, paint..style = PaintingStyle.stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _Edges oldDelegate) => true;
}
