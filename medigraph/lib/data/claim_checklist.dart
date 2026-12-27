import 'package:flutter_riverpod/flutter_riverpod.dart';

class ClaimItem {
  const ClaimItem(this.id, this.label, {this.checked = false});
  final int id;
  final String label;
  final bool checked;
  ClaimItem toggle() => ClaimItem(id, label, checked: !checked);
}

/// Editable session checklist. Backend persistence can be connected later.
class ClaimChecklists extends Notifier<Map<String, List<ClaimItem>>> {
  int _nextId = 3;
  @override
  Map<String, List<ClaimItem>> build() => const {};

  List<ClaimItem> items(String profileId) =>
      state[profileId] ??
      const [
        ClaimItem(0, 'Policy document'),
        ClaimItem(1, 'Medical bills'),
        ClaimItem(2, 'Discharge summary'),
      ];

  void toggle(String profileId, int id) => _update(profileId, [
    for (final item in items(profileId))
      if (item.id == id) item.toggle() else item,
  ]);

  void add(String profileId, String label) {
    if (label.trim().isEmpty) return;
    _update(profileId, [
      ...items(profileId),
      ClaimItem(_nextId++, label.trim()),
    ]);
  }

  void remove(String profileId, int id) => _update(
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
