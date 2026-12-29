import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/language.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/workspace.dart';
import 'ai_avatar.dart';
import 'controls.dart';
import 'screen.dart';

bool isMedicineFact(MedicalFact fact) {
  final t = fact.type.trim().toLowerCase();
  return t == 'medicine' ||
      t == 'prescription' ||
      t == 'medication' ||
      t == 'rx';
}

/// Returns unique prescribed medicines (newest first) that don't yet have a
/// matching reminder title in [reminders] for the same profile.
List<MedicalFact> unscheduledMedicines(
  List<MedicalFact> facts,
  List<Reminder> reminders,
) {
  final reminderTitles = {
    for (final r in reminders) r.title.trim().toLowerCase(),
  };
  final seenNames = <String>{};
  final sorted = List<MedicalFact>.of(facts)
    ..sort((a, b) => b.date.compareTo(a.date));

  final result = <MedicalFact>[];
  for (final fact in sorted) {
    if (!isMedicineFact(fact)) continue;
    final key = fact.name.trim().toLowerCase();
    if (key.isEmpty || seenNames.contains(key)) continue;
    final alreadyScheduled = reminderTitles.any((title) => title.contains(key));
    if (alreadyScheduled) continue;
    seenNames.add(key);
    result.add(fact);
  }
  return result;
}

String buildMedicineReminderTitle(MedicalFact fact) => 'Take ${fact.name}';

String buildMedicineReminderDescription(MedicalFact fact) {
  final written = [
    if (fact.value.trim().isNotEmpty) fact.value.trim(),
    if (fact.unit.trim().isNotEmpty) fact.unit.trim(),
  ].join(' ');
  final parts = <String>[
    if (written.isNotEmpty) 'From your doctor’s record: $written.',
    'Confirm exact timing with your prescription.',
  ];
  return parts.join(' ');
}

/// Friendly card asking whether to create reminders for doctor-prescribed medicines.
class MedicineReminderPromptCard extends ConsumerStatefulWidget {
  const MedicineReminderPromptCard({
    super.key,
    required this.profileId,
    required this.medicines,
    this.onAdded,
    this.onDismiss,
  });

  final String profileId;
  final List<MedicalFact> medicines;
  final ValueChanged<int>? onAdded;
  final VoidCallback? onDismiss;

  @override
  ConsumerState<MedicineReminderPromptCard> createState() =>
      _MedicineReminderPromptCardState();
}

class _MedicineReminderPromptCardState
    extends ConsumerState<MedicineReminderPromptCard> {
  late final Set<String> _selected = {
    for (final m in widget.medicines) m.name.trim().toLowerCase(),
  };
  bool _saving = false;
  bool _done = false;
  String? _error;

  @override
  void didUpdateWidget(covariant MedicineReminderPromptCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final validKeys = {
      for (final m in widget.medicines) m.name.trim().toLowerCase(),
    };
    _selected.retainAll(validKeys);
    for (final key in validKeys) {
      if (!oldWidget.medicines.any((m) => m.name.trim().toLowerCase() == key)) {
        _selected.add(key);
      }
    }
  }

  Future<void> _addSelected() async {
    final chosen = [
      for (final m in widget.medicines)
        if (_selected.contains(m.name.trim().toLowerCase())) m,
    ];
    if (chosen.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final store = ref.read(reminderStoreProvider.notifier);
      final today = DateTime.now();
      for (final med in chosen) {
        await store.saveFollowUp(
          widget.profileId,
          buildMedicineReminderTitle(med),
          today,
          buildMedicineReminderDescription(med),
          confirmed: true,
        );
      }
      if (!mounted) return;
      setState(() {
        _done = true;
        _saving = false;
      });
      widget.onAdded?.call(chosen.length);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            chosen.length == 1
                ? 'Added 1 medicine reminder.'
                : 'Added ${chosen.length} medicine reminders.',
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not add reminders. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_done || widget.medicines.isEmpty) return const SizedBox.shrink();
    final count = widget.medicines.length;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AiAvatar(size: 46, showHoverInfo: false),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(context, 'Medicines found'),
                      style: AppTextStyles.cardTitle,
                    ),
                    Text(
                      count == 1
                          ? tr(
                              context,
                              'Your doctor prescribed this medicine. Should I add a reminder?',
                            )
                          : '${tr(context, 'Your doctor prescribed')} $count ${tr(context, 'medicines. Should I add reminders for them?')}',
                      style: AppTextStyles.cardSubtitle,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final med in widget.medicines)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                med.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                [
                  if (med.value.trim().isNotEmpty) med.value.trim(),
                  if (med.unit.trim().isNotEmpty) med.unit.trim(),
                ].join(' '),
              ),
              value: _selected.contains(med.name.trim().toLowerCase()),
              onChanged: _saving
                  ? null
                  : (checked) => setState(() {
                      final key = med.name.trim().toLowerCase();
                      if (checked == true) {
                        _selected.add(key);
                      } else {
                        _selected.remove(key);
                      }
                    }),
            ),
          const SizedBox(height: 4),
          PrimaryButton(
            label: _saving
                ? tr(context, 'Adding reminders…')
                : tr(context, 'Yes, add reminders'),
            icon: Icons.notifications_active_outlined,
            onPressed: _saving || _selected.isEmpty ? null : _addSelected,
          ),
          if (widget.onDismiss != null)
            TextButton(
              onPressed: _saving ? null : widget.onDismiss,
              child: Text(tr(context, 'Not now')),
            ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
        ],
      ),
    );
  }
}

/// Modal prompt shown right after saving a prescription with medicines.
Future<void> showMedicineReminderDialog(
  BuildContext context, {
  required String profileId,
  required List<MedicalFact> medicines,
}) async {
  if (medicines.isEmpty) return;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.all(20),
      backgroundColor: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: SingleChildScrollView(
          child: MedicineReminderPromptCard(
            profileId: profileId,
            medicines: medicines,
            onAdded: (_) => Navigator.of(dialogContext).pop(),
            onDismiss: () => Navigator.of(dialogContext).pop(),
          ),
        ),
      ),
    ),
  );
}
