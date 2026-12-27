import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../data/record_insights.dart';
import '../../widgets/controls.dart';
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
                      name: name,
                      facts: facts,
                      documents: documents,
                    ),
            ),
      ],
    );
  }
}

class _Node {
  const _Node(this.label, this.kind, this.fact);
  final String label;
  final String kind;
  final MedicalFact? fact;
}

class _RecordGraph extends StatefulWidget {
  const _RecordGraph({
    required this.name,
    required this.facts,
    required this.documents,
  });
  final String name;
  final List<MedicalFact> facts;
  final List<MedicalDocument> documents;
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
    final columns = <List<_Node>>[
      [_Node(widget.name, 'Patient', null)],
      [],
      [],
      [],
    ];
    final docIndex = <String, int>{};
    final testIndex = <String, int>{};
    final edges = <(int, int, int, int)>[];
    for (final fact in widget.facts) {
      final document = widget.documents
          .where((d) => d.id == fact.docId)
          .firstOrNull;
      final d = docIndex.putIfAbsent(fact.docId, () {
        columns[1].add(
          _Node(document?.title ?? 'Document ${fact.docId}', 'Document', fact),
        );
        return columns[1].length - 1;
      });
      final r = columns[2].length;
      columns[2].add(
        _Node('${fact.name}: ${fact.value} ${fact.unit}', 'Result', fact),
      );
      final t = testIndex.putIfAbsent(fact.name.trim().toLowerCase(), () {
        columns[3].add(_Node(fact.name, 'Test', fact));
        return columns[3].length - 1;
      });
      edges.add((1, d, 2, r));
      edges.add((2, r, 3, t));
    }
    for (var i = 0; i < columns[1].length; i++) {
      edges.add((0, 0, 1, i));
    }
    final nodes = [for (final column in columns) ...column];
    final selected = nodes[math.min(_selected, nodes.length - 1)];
    final rows = columns.map((c) => c.length).reduce(math.max);
    final height = math.max(180.0, rows * 72.0 + 24);
    const width = 640.0;
    const nodeWidth = 132.0;
    const nodeHeight = 52.0;
    Offset position(int col, int row) =>
        Offset(12 + col * 160.0, 12 + row * 72.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
  final _Node node;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.navActive : AppColors.background,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: selected ? AppColors.violet : AppColors.lilac),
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
                  style: const TextStyle(fontSize: 11, color: AppColors.violet),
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
  );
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
