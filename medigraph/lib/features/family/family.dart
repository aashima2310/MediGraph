import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../core/language.dart';
import '../../core/theme.dart';
import '../../core/formatting.dart';
import '../../data/providers.dart';
import '../../data/models.dart';
import '../../data/claim_checklist.dart';
import '../../data/workspace.dart';
import '../../widgets/controls.dart';
import '../../widgets/display_settings_card.dart';
import '../../widgets/language_selector.dart';
import '../../widgets/screen.dart';
import '../../widgets/status.dart';

class _ClaimDocuments extends ConsumerWidget {
  const _ClaimDocuments({required this.profileId});
  final String profileId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final database = ref.watch(databaseRepositoryProvider);
    final demoSelected =
        ref.watch(claimAttachmentsProvider)[profileId] ?? const <String>{};
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Claim documents'),
          Text(
            database == null
                ? 'Selections are kept for this session.'
                : 'Documents linked to this claim.',
          ),
          if (database == null)
            ref
                .watch(claimWorkspaceProvider(profileId))
                .when(
                  loading: () => const LoadingState(),
                  error: (_, _) => RetryButton(
                    onPressed: () =>
                        ref.invalidate(claimWorkspaceProvider(profileId)),
                  ),
                  data: (claim) => _claimDocumentList(
                    context,
                    ref,
                    claim.attachedDocuments,
                    demoSelected,
                  ),
                )
          else
            ref
                .watch(claimWorkspaceProvider(profileId))
                .when(
                  loading: () => const LoadingState(),
                  error: (_, _) => RetryButton(
                    onPressed: () =>
                        ref.invalidate(claimWorkspaceProvider(profileId)),
                  ),
                  data: (claim) => _claimDocumentList(
                    context,
                    ref,
                    claim.attachedDocuments,
                    demoSelected,
                  ),
                ),
        ],
      ),
    );
  }

  Widget _claimDocumentList(
    BuildContext context,
    WidgetRef ref,
    Set<String> attached,
    Set<String> demoSelected,
  ) => ref
      .watch(documentsProvider(profileId))
      .when(
        loading: () => const LoadingState(),
        error: (_, _) => RetryButton(
          onPressed: () => ref.invalidate(documentsProvider(profileId)),
        ),
        data: (documents) {
          if (documents.isEmpty) return const Text('No documents available.');
          return Column(
            children: [
              for (final doc in documents)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(doc.title),
                  subtitle: Text(displayDate(doc.date)),
                  value: ref.watch(databaseRepositoryProvider) == null
                      ? demoSelected.contains(doc.id)
                      : attached.contains(doc.id),
                  onChanged: (_) async {
                    final database = ref.read(databaseRepositoryProvider);
                    if (database == null) {
                      ref
                          .read(claimAttachmentsProvider.notifier)
                          .toggle(profileId, doc.id);
                    } else {
                      await database.toggleClaimDocument(
                        profileId,
                        doc.id,
                        !attached.contains(doc.id),
                      );
                      ref.invalidate(claimWorkspaceProvider(profileId));
                    }
                  },
                ),
            ],
          );
        },
      );
}

class FamilyScreen extends ConsumerWidget {
  const FamilyScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedProfileProvider);
    return ScreenFrame(
      title: 'My family',
      subtitle: 'Manage your family profiles',
      icon: Icons.people_alt_rounded,
      children: [
        ref
            .watch(profilesProvider)
            .when(
              loading: () => const LoadingState(),
              error: (_, _) => RetryButton(
                onPressed: () => ref.invalidate(profilesProvider),
              ),
              data: (profiles) => LayoutBuilder(
                builder: (context, constraints) {
                  final width = (constraints.maxWidth - AppSpacing.gap) / 2;
                  const colors = [
                    AppColors.amber,
                    AppColors.pink,
                    AppColors.teal,
                    AppColors.violet,
                  ];
                  return Wrap(
                    spacing: AppSpacing.gap,
                    runSpacing: AppSpacing.gap,
                    children: [
                      for (var i = 0; i < profiles.length; i++)
                        SizedBox(
                          width: width,
                          child: _ProfileCard(
                            name: profiles[i].name,
                            relationship: profiles[i].relationship,
                            selected: profiles[i].id == selected,
                            color: colors[i % colors.length],
                            onTap: () {
                              ref
                                  .read(selectedProfileProvider.notifier)
                                  .select(profiles[i].id);
                              context.go(AppRoutes.home);
                            },
                          ),
                        ),
                      SizedBox(
                        width: width,
                        child: Material(
                          color: AppColors.navActive.withValues(alpha: .45),
                          borderRadius: BorderRadius.circular(AppRadii.card),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(AppRadii.card),
                            onTap: () => context.push(AppRoutes.addMember),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 140),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                border: Border.all(color: AppColors.lilac),
                                borderRadius: BorderRadius.circular(
                                  AppRadii.card,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const CircleAvatar(
                                    radius: 28,
                                    backgroundColor: Colors.white,
                                    child: Icon(
                                      Icons.person_add_alt_1_rounded,
                                      color: AppColors.violet,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    tr(context, 'Add member'),
                                    textAlign: TextAlign.center,
                                    style: AppTextStyles.cardTitle,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
      ],
    );
  }
}

class _ClaimChecklist extends ConsumerWidget {
  const _ClaimChecklist({required this.profileId});
  final String profileId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final database = ref.watch(databaseRepositoryProvider);
    final store = ref.read(claimChecklistsProvider.notifier);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Claim checklist'),
          Text(
            database == null
                ? 'Editable for this session.'
                : 'Saved to your account.',
          ),
          ref
              .watch(claimWorkspaceProvider(profileId))
              .when(
                loading: () => const LoadingState(),
                error: (_, _) => RetryButton(
                  onPressed: () =>
                      ref.invalidate(claimWorkspaceProvider(profileId)),
                ),
                data: (claim) => Column(
                  children: [
                    for (final item in claim.items)
                      Row(
                        children: [
                          Expanded(
                            child: CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(tr(context, item.label)),
                              value: item.checked,
                              onChanged: (_) async {
                                if (database == null) {
                                  store.toggle(profileId, item.id);
                                } else {
                                  await database.saveClaimItem(
                                    profileId,
                                    item.label,
                                    id: item.id,
                                    checked: !item.checked,
                                  );
                                  ref.invalidate(
                                    claimWorkspaceProvider(profileId),
                                  );
                                }
                              },
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove item',
                            onPressed: () async {
                              if (database == null) {
                                store.remove(profileId, item.id);
                              } else {
                                await database.saveClaimItem(
                                  profileId,
                                  '',
                                  id: item.id,
                                );
                                ref.invalidate(
                                  claimWorkspaceProvider(profileId),
                                );
                              }
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    TextButton.icon(
                      onPressed: () async {
                        var label = '';
                        final result = await showDialog<String>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Add checklist item'),
                            content: TextField(
                              autofocus: true,
                              decoration: const InputDecoration(
                                labelText: 'Item name',
                              ),
                              onChanged: (value) => label = value,
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, label),
                                child: const Text('Add'),
                              ),
                            ],
                          ),
                        );
                        if (result != null && context.mounted) {
                          if (database == null) {
                            store.add(profileId, result);
                          } else {
                            await database.saveClaimItem(profileId, result);
                            ref.invalidate(claimWorkspaceProvider(profileId));
                          }
                        }
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add item'),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.name,
    required this.relationship,
    required this.selected,
    required this.color,
    required this.onTap,
  });
  final String name;
  final String relationship;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(AppRadii.card),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 108),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color.withValues(alpha: .65),
                child: Text(
                  name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                name,
                textAlign: TextAlign.center,
                style: AppTextStyles.cardTitle,
              ),
              Text(
                selected ? '$relationship · Selected' : relationship,
                textAlign: TextAlign.center,
                style: AppTextStyles.cardSubtitle,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class AddMemberScreen extends ConsumerStatefulWidget {
  const AddMemberScreen({super.key});
  @override
  ConsumerState<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState extends ConsumerState<AddMemberScreen> {
  final _name = TextEditingController();
  String _relationship = 'Other';
  bool _saving = false;
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(medicalRepositoryProvider)
          .addProfile(_name.text.trim(), _relationship);
      ref.invalidate(profilesProvider);
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not add member.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(
    title: 'Add member',
    subtitle: 'Create a family profile',
    icon: Icons.person_add_alt_1_rounded,
    back: true,
    children: [
      AppInput(
        label: 'Name',
        controller: _name,
        onChanged: (_) => setState(() {}),
      ),
      SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle('Relationship'),
            DropdownButton<String>(
              value: _relationship,
              isExpanded: true,
              items: [
                for (final r in [
                  'Other',
                  'Mother',
                  'Father',
                  'Partner',
                  'Child',
                  'Sibling',
                ])
                  DropdownMenuItem(value: r, child: Text(tr(context, r))),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _relationship = v);
              },
            ),
          ],
        ),
      ),
      PrimaryButton(
        label: 'Save',
        onPressed: _saving || _name.text.trim().isEmpty ? null : _save,
      ),
      if (_error != null)
        Text(_error!, style: const TextStyle(color: AppColors.danger)),
    ],
  );
}

class ProfileDetailsScreen extends ConsumerWidget {
  const ProfileDetailsScreen({super.key, required this.insurance});
  final bool insurance;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectedProfileProvider);
    final profiles = ref.watch(profilesProvider);
    final name =
        profiles.value?.where((p) => p.id == id).firstOrNull?.name ?? '';
    return ScreenFrame(
      title: insurance ? 'Insurance' : 'Emergency card',
      subtitle: name,
      icon: insurance
          ? Icons.health_and_safety_outlined
          : Icons.emergency_outlined,
      back: true,
      children: [
        ref
            .watch(detailsStoreProvider)
            .when(
              loading: () => const LoadingState(),
              error: (_, _) => RetryButton(
                onPressed: () => ref.invalidate(detailsStoreProvider),
              ),
              data: (all) => _DetailsEditor(
                key: ValueKey('$id:$insurance'),
                details: all[id] ?? const ProfileDetails(),
                insurance: insurance,
                onSave: (details) {
                  ref.read(detailsStoreProvider.notifier).save(id, details);
                  ScaffoldMessenger.of(
                    context,
                  ).showSnackBar(SnackBar(content: Text(tr(context, 'Saved'))));
                },
              ),
            ),
        if (insurance) _ClaimChecklist(profileId: id),
        if (insurance) _ClaimDocuments(profileId: id),
      ],
    );
  }
}

class _DetailsEditor extends StatefulWidget {
  const _DetailsEditor({
    super.key,
    required this.details,
    required this.insurance,
    required this.onSave,
  });
  final ProfileDetails details;
  final bool insurance;
  final ValueChanged<ProfileDetails> onSave;
  @override
  State<_DetailsEditor> createState() => _DetailsEditorState();
}

class _DetailsEditorState extends State<_DetailsEditor> {
  late final _provider = TextEditingController(
    text: widget.details.insuranceProvider,
  );
  late final _policy = TextEditingController(text: widget.details.insuranceId);
  late final _contact = TextEditingController(
    text: widget.details.emergencyContact,
  );
  late final _phone = TextEditingController(
    text: widget.details.emergencyPhone,
  );
  late final _notes = TextEditingController(text: widget.details.notes);
  late final _age = TextEditingController(
    text: widget.details.age?.toString() ?? '',
  );
  late final _heightCm = TextEditingController(
    text: widget.details.heightCm?.toString() ?? '',
  );
  late final _weightKg = TextEditingController(
    text: widget.details.weightKg?.toString() ?? '',
  );
  late final _allergies = TextEditingController(text: widget.details.allergies);
  late final _conditions = TextEditingController(
    text: widget.details.conditions,
  );
  late String _gender = widget.details.gender;
  late String _bloodGroup = widget.details.bloodGroup;

  @override
  void dispose() {
    for (final c in [
      _provider,
      _policy,
      _contact,
      _phone,
      _notes,
      _age,
      _heightCm,
      _weightKg,
      _allergies,
      _conditions,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  ProfileDetails _currentDetails() => ProfileDetails(
    insuranceProvider: _provider.text.trim(),
    insuranceId: _policy.text.trim(),
    emergencyContact: _contact.text.trim(),
    emergencyPhone: _phone.text.trim(),
    notes: _notes.text.trim(),
    age: int.tryParse(_age.text.trim()),
    gender: _gender,
    heightCm: double.tryParse(_heightCm.text.trim()),
    weightKg: double.tryParse(_weightKg.text.trim()),
    bloodGroup: _bloodGroup,
    allergies: _allergies.text.trim(),
    conditions: _conditions.text.trim(),
  );

  @override
  Widget build(BuildContext context) {
    final bmi = _currentDetails().bmi;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.insurance) ...[
          AppInput(label: 'Insurance provider', controller: _provider),
          const SizedBox(height: 12),
          AppInput(label: 'Policy number', controller: _policy),
        ] else ...[
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr(context, 'Basic health details (optional)'),
                  style: AppTextStyles.cardTitle,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: AppInput(
                        label: 'Age',
                        controller: _age,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _gender.isEmpty ? null : _gender,
                        decoration: InputDecoration(
                          labelText: tr(context, 'Gender'),
                        ),
                        items: [
                          for (final g in const [
                            'Female',
                            'Male',
                            'Other',
                            'Prefer not to say',
                          ])
                            DropdownMenuItem(
                              value: g,
                              child: Text(tr(context, g)),
                            ),
                        ],
                        onChanged: (v) => setState(() => _gender = v ?? ''),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: AppInput(
                        label: 'Height (cm)',
                        controller: _heightCm,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppInput(
                        label: 'Weight (kg)',
                        controller: _weightKg,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
                if (bmi != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text('BMI: $bmi (${_currentDetails().bmiLabel})'),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _bloodGroup.isEmpty ? null : _bloodGroup,
                  decoration: InputDecoration(
                    labelText: tr(context, 'Blood group'),
                  ),
                  items: [
                    for (final bg in const [
                      'A+',
                      'A-',
                      'B+',
                      'B-',
                      'AB+',
                      'AB-',
                      'O+',
                      'O-',
                    ])
                      DropdownMenuItem(value: bg, child: Text(bg)),
                  ],
                  onChanged: (v) => setState(() => _bloodGroup = v ?? ''),
                ),
                const SizedBox(height: 10),
                AppInput(
                  label: 'Allergies (optional)',
                  hint: 'e.g. Penicillin, Dust',
                  controller: _allergies,
                ),
                const SizedBox(height: 10),
                AppInput(
                  label: 'Existing conditions (optional)',
                  hint: 'e.g. Diabetes, Thyroid, BP',
                  controller: _conditions,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppInput(label: 'Emergency contact', controller: _contact),
          const SizedBox(height: 12),
          AppInput(label: 'Contact phone', controller: _phone),
          const SizedBox(height: 12),
          AppInput(label: 'Notes', controller: _notes, maxLines: 3),
        ],
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'Save',
          onPressed: () => widget.onSave(_currentDetails()),
        ),
      ],
    );
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => ScreenFrame(
    title: 'Settings',
    subtitle: 'MediGraph preferences',
    icon: Icons.settings_outlined,
    back: true,
    children: [
      const LanguageSelector(),
      const DisplaySettingsCard(),
      InfoCard(
        icon: Icons.folder_outlined,
        color: AppColors.violet,
        title: 'My documents',
        subtitle: 'View and delete records',
        onTap: () => context.push(AppRoutes.documents),
      ),
      InfoCard(
        icon: Icons.people_alt_outlined,
        color: AppColors.teal,
        title: 'My family',
        subtitle: 'Manage family profiles',
        onTap: () => context.go(AppRoutes.family),
      ),
      InfoCard(
        icon: Icons.checklist_rounded,
        color: AppColors.pink,
        title: 'Reminders',
        subtitle: 'Review suggested tasks',
        onTap: () => context.go(AppRoutes.tasks),
      ),
      if (ref.watch(supabaseClientProvider) != null)
        OutlineButton(
          label: 'Log out',
          onPressed: () async {
            await ref.read(supabaseClientProvider)!.auth.signOut();
            if (context.mounted) context.go(AppRoutes.welcome);
          },
        ),
    ],
  );
}
