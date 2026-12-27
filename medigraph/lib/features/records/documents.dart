import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../core/language.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../data/providers.dart';
import '../../data/upload_previews.dart';
import '../../widgets/controls.dart';
import '../../widgets/screen.dart';
import '../../widgets/status.dart';
import 'records.dart';

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});
  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  String _query = '';
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final id = ref.watch(selectedProfileProvider);
    final docs = ref.watch(documentsProvider(id));
    final facts = ref.watch(timelineProvider(id));
    return ScreenFrame(
      title: 'My documents',
      subtitle: 'Records for the selected profile',
      icon: Icons.folder_outlined,
      back: true,
      children: [
        TextField(
          controller: _search,
          decoration: InputDecoration(
            labelText: tr(context, 'Search documents'),
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _search.clear();
                      setState(() => _query = '');
                    },
                    icon: const Icon(Icons.close),
                  ),
          ),
          onChanged: (value) => setState(() => _query = value),
        ),
        docs.when(
          loading: () => const LoadingState(),
          error: (_, _) => RetryButton(
            onPressed: () => ref.invalidate(documentsProvider(id)),
          ),
          data: (items) {
            final query = _query.trim().toLowerCase();
            final filtered = items
                .where(
                  (doc) =>
                      query.isEmpty ||
                      '${doc.title} ${displayDate(doc.date)}'
                          .toLowerCase()
                          .contains(query) ||
                      (facts.value ?? []).any(
                        (f) =>
                            f.docId == doc.id &&
                            f.name.toLowerCase().contains(query),
                      ),
                )
                .toList();
            if (filtered.isEmpty && query.isNotEmpty) {
              return const LocalText('No documents match your search.');
            }
            return filtered.isEmpty
                ? const EmptyRecords()
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final doc in filtered) ...[
                        InfoCard(
                          icon: Icons.description_outlined,
                          color: AppColors.violet,
                          title: doc.title,
                          subtitle: displayDate(doc.date),
                          onTap: () {
                            final fact = facts.value
                                ?.where((f) => f.docId == doc.id)
                                .firstOrNull;
                            if (fact != null) {
                              openSource(context, fact);
                            } else {
                              context.push(AppRoutes.source(doc.id, 1, id));
                            }
                          },
                        ),
                        TextButton(
                          onPressed: () =>
                              context.push(AppRoutes.deleteReport(doc.id)),
                          child: Text(tr(context, 'Delete report')),
                        ),
                      ],
                    ],
                  );
          },
        ),
        PrimaryButton(
          label: 'Add document',
          onPressed: () => context.push(AppRoutes.addDocument),
        ),
      ],
    );
  }
}

class DeleteReportScreen extends ConsumerWidget {
  const DeleteReportScreen({super.key, required this.docId});
  final String docId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectedProfileProvider);
    final docs = ref.watch(documentsProvider(id));
    final doc = docs.value?.where((d) => d.id == docId).firstOrNull;
    return ScreenFrame(
      title: 'Delete report?',
      subtitle: doc?.title ?? 'Report unavailable',
      icon: Icons.delete_outline,
      back: true,
      children: [
        if (docs.isLoading)
          const LoadingState()
        else if (doc == null)
          const LocalText('This report is unavailable.')
        else ...[
          Text('Remove ${doc.title} and its recorded values?'),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () async {
              final repo = ref.read(medicalRepositoryProvider);
              // TODO(backend): Add document deletion endpoint.
              // TODO(db): Persist document deletion and associated fact removal.
              try {
                await repo.deleteDocument(docId);
                if (!context.mounted) return;
                ref.read(uploadPreviewsProvider.notifier).remove(id, docId);
                ref.invalidate(documentsProvider(id));
                ref.invalidate(timelineProvider(id));
                if (!context.mounted) return;
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.documents);
                }
              } catch (_) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Could not delete this report.'),
                  ),
                );
              }
            },
            child: Text(tr(context, 'Delete report')),
          ),
          OutlineButton(label: 'Cancel', onPressed: () => context.pop()),
        ],
      ],
    );
  }
}
