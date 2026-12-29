import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/display_preferences.dart';
import '../../core/routes.dart';
import '../../core/language.dart';
import '../../core/formatting.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../data/workspace.dart';
import '../../widgets/ai_avatar.dart';
import '../../widgets/display_settings_card.dart';
import '../../widgets/hover_info.dart';
import '../../widgets/scaffold.dart';
import '../../widgets/screen.dart';
import '../../widgets/tiles.dart';
import '../records/records.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedId = ref.watch(selectedProfileProvider);
    final profiles = ref.watch(profilesProvider);
    final authUser = ref.watch(authUserProvider).value;
    final documents = ref.watch(documentsProvider(selectedId));
    final facts = ref.watch(timelineProvider(selectedId));
    final profileList = profiles.value;
    final selected =
        profileList?.where((p) => p.id == selectedId).firstOrNull ??
        profileList?.firstOrNull;
    final fallbackName =
        (authUser?.userMetadata?['full_name'] as String?)?.trim().isNotEmpty ==
            true
        ? (authUser!.userMetadata!['full_name'] as String).trim()
        : (authUser?.userMetadata?['name'] as String?)?.trim().isNotEmpty ==
              true
        ? (authUser!.userMetadata!['name'] as String).trim()
        : authUser?.email?.split('@').first;
    final displayName = selected?.name.trim().isNotEmpty == true
        ? selected!.name.trim()
        : fallbackName;
    final docs = documents.value;
    final toCheck = docs?.where((d) => d.status == 'needs review').length;

    return AppScaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HomeHeader(
                  name: displayName,
                  documentCount: docs?.length,
                  reviewCount: toCheck,
                  profiles: profileList ?? const [],
                  selectedId: selected?.id ?? selectedId,
                  onSelect: (id) =>
                      ref.read(selectedProfileProvider.notifier).select(id),
                  darkMode: ref.watch(displayPreferencesProvider).darkMode,
                  onToggleDarkMode: () {
                    final prefs = ref.read(displayPreferencesProvider);
                    ref
                        .read(displayPreferencesProvider.notifier)
                        .setDarkMode(!prefs.darkMode);
                  },
                ),
                Transform.translate(
                  offset: const Offset(0, -24),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screen,
                    ),
                    child: RaisedCard(
                      child: Column(
                        children: [
                          for (final row in _actions)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (final action in row)
                                  Expanded(
                                    child: HoverInfo(
                                      content: HoverInfoPanel(
                                        title: action.label,
                                        subtitle: action.description,
                                        icon: action.icon,
                                        badgeColor: action.color,
                                      ),
                                      child: IconActionTile(
                                        label: action.label,
                                        icon: action.icon,
                                        color: action.color,
                                        onTap: () {
                                          if (action.tab) {
                                            context.go(action.route);
                                          } else {
                                            context.push(action.route);
                                          }
                                        },
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -12),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _AiAssistantBanner(),
                        const SizedBox(height: 16),
                        _HomeReminder(profileId: selectedId),
                        const SizedBox(height: 20),
                        RaisedCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SectionTitle('Recent'),
                              const SizedBox(height: 8),
                              if (documents.isLoading)
                                const LinearProgressIndicator()
                              else if (documents.hasError)
                                TextButton(
                                  onPressed: () => ref.invalidate(
                                    documentsProvider(selectedId),
                                  ),
                                  child: Text(tr(context, 'Retry')),
                                )
                              else if (docs == null || docs.isEmpty)
                                Text(
                                  tr(
                                    context,
                                    'No records for this profile or date range.',
                                  ),
                                )
                              else
                                for (final doc in _recent(docs))
                                  _RecentDocument(
                                    document: doc,
                                    onTap: () {
                                      final fact = facts.value
                                          ?.where((f) => f.docId == doc.id)
                                          .firstOrNull;
                                      if (fact != null) {
                                        openSource(context, fact);
                                      } else {
                                        context.push(AppRoutes.documents);
                                      }
                                    },
                                  ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static List<MedicalDocument> _recent(List<MedicalDocument> docs) => (List.of(
    docs,
  )..sort((a, b) => b.date.compareTo(a.date))).take(2).toList();
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.name,
    required this.documentCount,
    required this.reviewCount,
    required this.profiles,
    required this.selectedId,
    required this.onSelect,
    required this.darkMode,
    required this.onToggleDarkMode,
  });

  final String? name;
  final int? documentCount;
  final int? reviewCount;
  final List<FamilyProfile> profiles;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final bool darkMode;
  final VoidCallback onToggleDarkMode;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkHeaderGradient
            : AppColors.headerGradient,
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -18,
            top: -32,
            child: IgnorePointer(child: _SoftCircle(size: 124)),
          ),
          const Positioned(
            right: 58,
            bottom: 32,
            child: IgnorePointer(child: _SoftCircle(size: 54)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 42),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        name == null ? 'Records' : "$name's records",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: tr(
                        context,
                        darkMode ? 'Light mode' : 'Dark mode',
                      ),
                      onPressed: onToggleDarkMode,
                      icon: Icon(
                        darkMode
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        color: Colors.white,
                      ),
                    ),
                    HoverInfo(
                      content: const HoverInfoPanel(
                        title: 'Text & Readability',
                        subtitle:
                            'Switch to larger text, bold letters, high contrast, or 1-tap Senior-Friendly Mode.',
                        badge: 'accessibility',
                        badgeColor: AppColors.teal,
                        icon: Icons.text_fields_rounded,
                      ),
                      child: IconButton(
                        tooltip: tr(context, 'Text & readability'),
                        onPressed: () => showDisplaySettingsSheet(context),
                        icon: const Icon(
                          Icons.text_fields_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: tr(context, 'Settings'),
                      onPressed: () => context.push(AppRoutes.settings),
                      icon: const Icon(
                        Icons.settings_outlined,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Text(
                  documentCount == null || reviewCount == null
                      ? '…'
                      : '$documentCount ${documentCount == 1 ? 'document' : 'documents'}, $reviewCount to check',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .9),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final profile in profiles)
                      Semantics(
                        selected: profile.id == selectedId,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => onSelect(profile.id),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 40),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: profile.id == selectedId
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: .14),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: .5),
                              ),
                            ),
                            child: Text(
                              profile.name,
                              style: TextStyle(
                                color: profile.id == selectedId
                                    ? AppColors.violet
                                    : Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _SoftCircle extends StatelessWidget {
  const _SoftCircle({required this.size});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: .08),
    ),
  );
}

class _AiAssistantBanner extends StatelessWidget {
  const _AiAssistantBanner();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return HoverInfo(
      content: const HoverInfoPanel(
        title: 'MediGraph AI Assistant',
        subtitle:
            'Ask questions by voice or text in English or Hindi. Every answer cites the exact report and page.',
        badge: 'voice + proof',
        badgeColor: AppColors.teal,
        icon: Icons.auto_awesome_rounded,
        rows: [
          ('Voice', 'Saaras STT & Bulbul natural speech'),
          ('Safety', 'No diagnoses — record-grounded only'),
        ],
      ),
      child: RaisedCard(
        child: Row(
          children: [
            AiAvatar(
              size: 76,
              showHoverInfo: false,
              onTap: () => context.push(AppRoutes.voice),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MediGraph AI',
                    style: AppTextStyles.cardTitle.copyWith(
                      color: isDark ? AppColors.darkInk : AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Tap Speak to hear answers aloud from your records.',
                    style: AppTextStyles.cardSubtitle.copyWith(
                      color: isDark
                          ? AppColors.darkMuted
                          : AppColors.navInactive,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () => context.push(AppRoutes.voice),
                        icon: const Icon(Icons.mic_rounded, size: 18),
                        label: const Text('Speak'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.go(AppRoutes.ask),
                        icon: const Icon(Icons.chat_bubble_outline, size: 16),
                        label: const Text('Ask'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeAction {
  const _HomeAction(
    this.label,
    this.description,
    this.icon,
    this.color,
    this.route, {
    this.tab = false,
  });
  final String label;
  final String description;
  final IconData icon;
  final Color color;
  final String route;
  final bool tab;
}

const _actions = [
  [
    _HomeAction(
      'Add',
      'Upload a lab report, prescription, bill, or discharge summary for AI extraction.',
      Icons.upload_file_outlined,
      AppColors.violet,
      AppRoutes.addDocument,
    ),
    _HomeAction(
      'Visit summary',
      'Generate a concise doctor-visit summary and questions to ask.',
      Icons.medical_services_outlined,
      AppColors.pink,
      AppRoutes.doctorVisit,
    ),
    _HomeAction(
      'Timeline',
      'Browse all extracted medical records sorted by date.',
      Icons.timeline_outlined,
      AppColors.teal,
      AppRoutes.timeline,
      tab: true,
    ),
    _HomeAction(
      'Compare',
      'Track lab test trends and value changes across reports.',
      Icons.show_chart_outlined,
      AppColors.violet,
      AppRoutes.comparePicker,
    ),
  ],
  [
    _HomeAction(
      'Reminders',
      'Review and confirm follow-up tasks suggested from your reports.',
      Icons.notifications_none_rounded,
      AppColors.amber,
      AppRoutes.tasks,
      tab: true,
    ),
    _HomeAction(
      'Family',
      'Manage separate record profiles for your family members.',
      Icons.people_outline_rounded,
      AppColors.violet,
      AppRoutes.family,
      tab: true,
    ),
    _HomeAction(
      'Insurance',
      'Store insurance policy info and claim checklists.',
      Icons.health_and_safety_outlined,
      AppColors.teal,
      AppRoutes.insurance,
    ),
    _HomeAction(
      'Emergency',
      'Quick access to emergency contact numbers and notes.',
      Icons.emergency_outlined,
      AppColors.pink,
      AppRoutes.emergencyCard,
    ),
  ],
];

class _HomeReminder extends ConsumerStatefulWidget {
  const _HomeReminder({required this.profileId});
  final String profileId;
  @override
  ConsumerState<_HomeReminder> createState() => _HomeReminderState();
}

class _HomeReminderState extends ConsumerState<_HomeReminder> {
  bool _busy = false;
  Future<void> _confirm(Reminder reminder) async {
    setState(() => _busy = true);
    try {
      await ref.read(reminderStoreProvider.notifier).confirm(reminder.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not confirm reminder.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reminders =
        ref.watch(reminderStoreProvider).value ?? const <Reminder>[];
    final reminder = reminders
        .where((r) => r.profileId == widget.profileId && !r.completed)
        .firstOrNull;
    if (reminder == null) return const SizedBox.shrink();
    final date = displayShortDate(reminder.date);
    final label =
        '${reminder.title} $date${reminder.description.isEmpty ? '' : ', ${reminder.description}'}';
    return RaisedCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconTile(
                icon: Icons.notifications_none_rounded,
                color: AppColors.amber,
                opacity: .16,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: _busy || reminder.confirmed
                ? null
                : () => _confirm(reminder),
            child: Text(
              tr(context, reminder.confirmed ? 'Confirmed' : 'Confirm'),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentDocument extends StatelessWidget {
  const _RecentDocument({required this.document, required this.onTap});
  final MedicalDocument document;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.description_outlined, color: AppColors.violet),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              document.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            displayShortDate(document.date),
            style: TextStyle(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkMuted
                  : AppColors.navInactive,
            ),
          ),
        ],
      ),
    ),
  );
}
