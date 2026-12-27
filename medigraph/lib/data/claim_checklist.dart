import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/config.dart';
import 'models.dart';
import 'providers.dart';

/// Editable session checklist. Backend persistence can be connected later.
class ClaimChecklists extends Notifier<Map<String, List<ClaimItem>>> {
  int _nextId = 3;
  @override
  Map<String, List<ClaimItem>> build() => const {};

  List<ClaimItem> items(String profileId) =>
      state[profileId] ??
      const [
        ClaimItem('0', 'Policy document'),
        ClaimItem('1', 'Medical bills'),
        ClaimItem('2', 'Discharge summary'),
      ];

  void toggle(String profileId, String id) => _update(profileId, [
    for (final item in items(profileId))
      if (item.id == id) item.toggle() else item,
  ]);

  void add(String profileId, String label) {
    if (label.trim().isEmpty) return;
    _update(profileId, [
      ...items(profileId),
      ClaimItem('local-${_nextId++}', label.trim()),
    ]);
  }

  void remove(String profileId, String id) => _update(
    profileId,
    items(profileId).where((item) => item.id != id).toList(),
  );

  void _update(String profileId, List<ClaimItem> items) =>
      state = {...state, profileId: items};
}

final claimChecklistsProvider =
    NotifierProvider<ClaimChecklists, Map<String, List<ClaimItem>>>(
      ClaimChecklists.new,
    );

/// Document selections for a claim in this session.
class ClaimAttachments extends Notifier<Map<String, Set<String>>> {
  @override
  Map<String, Set<String>> build() => const {};

  void toggle(String profileId, String docId) {
    final selected = Set<String>.of(state[profileId] ?? const {});
    if (!selected.remove(docId)) selected.add(docId);
    state = {...state, profileId: selected};
  }
}

final claimAttachmentsProvider =
    NotifierProvider<ClaimAttachments, Map<String, Set<String>>>(
      ClaimAttachments.new,
    );

final claimWorkspaceProvider = FutureProvider.family<ClaimWorkspace, String>((
  ref,
  profileId,
) async {
  final database = ref.watch(databaseRepositoryProvider);
  if (database != null) return database.claimWorkspace(profileId);
  if (!AppConfig.useMock) {
    return const ClaimWorkspace('', [], {});
  }
  final state =
      ref.watch(claimChecklistsProvider)[profileId] ??
      const [
        ClaimItem('0', 'Policy document'),
        ClaimItem('1', 'Medical bills'),
        ClaimItem('2', 'Discharge summary'),
      ];
  return ClaimWorkspace(
    'demo',
    state,
    ref.watch(claimAttachmentsProvider)[profileId] ?? const {},
  );
});
