import 'package:flutter/material.dart';
import '../../widgets/header_art.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../core/formatting.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../data/workspace.dart';
import '../../widgets/controls.dart';
import '../../widgets/screen.dart';
import '../../widgets/status.dart';
import '../../widgets/result_bars.dart';
import '../records/records.dart';

class ComparePickerScreen extends ConsumerWidget {
  const ComparePickerScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectedProfileProvider);
    return ScreenFrame(
      title: 'Compare picker',
      subtitle: 'Choose a recorded test',
      icon: Icons.query_stats_rounded,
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
                final tests = facts.map((f) => f.name).toSet();
                if (tests.isEmpty) {
                  return const LocalText('No tests available to compare.');
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final test in tests) ...[
                      InfoCard(
                        icon: Icons.query_stats_rounded,
                        color: AppColors.violet,
                        title: test,
                        subtitle:
                            '${facts.where((f) => f.name == test).length} recorded results',
                        onTap: () => context.push(AppRoutes.compareTest(test)),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
      ],
    );
  }
}

class CompareScreen extends ConsumerStatefulWidget {
  const CompareScreen({super.key, required this.test});
  final String test;
  @override
  ConsumerState<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends ConsumerState<CompareScreen> {
  Future<Json>? _result;
  String? _key;
  @override
  Widget build(BuildContext context) {
    final id = ref.watch(selectedProfileProvider);
    final key = '$id:${widget.test}';
    if (_key != key) {
      _key = key;
      _result = ref.read(medicalRepositoryProvider).compare(id, widget.test);
    }
    return ScreenFrame(
      title: 'Compare chart',
      art: HeaderArt.trendChart,
      subtitle: widget.test,
      icon: Icons.show_chart_rounded,
      back: true,
      children: [
        FutureBuilder<Json>(
          future: _result,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return RetryButton(onPressed: () => setState(() => _key = null));
            }
            if (!snapshot.hasData) {
              return const LoadingState();
            }
            final facts = MedicalFact.listFromJson(
              snapshot.data!['values'] as List? ?? [],
            )..sort((a, b) => a.date.compareTo(b.date));
            if (facts.isEmpty) {
              return const LocalText('No recorded results for this test.');
            }
            final units = facts.map((f) => f.unit).toSet();
            final numbers = facts.map((f) => double.tryParse(f.value)).toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (units.length == 1 &&
                    numbers.every((v) => v != null && v.isFinite && v >= 0) &&
                    numbers.length > 1)
                  SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionTitle('${widget.test} · ${facts.first.unit}'),
                        if (facts.map((f) => f.refRange).toSet().length == 1 &&
                            facts.first.refRange.isNotEmpty)
                          Text('Printed range: ${facts.first.refRange}'),
                        const SizedBox(height: 16),
                        ResultBars(
                          values: numbers.cast<double>(),
                          labels: [
                            for (final f in facts) displayShortDate(f.date),
                          ],
                          referenceLower: _lowerBound(facts),
                        ),
                      ],
                    ),
                  ),
                if (units.length == 1 &&
                    numbers.length > 1 &&
                    numbers.every((v) => v != null && v.isFinite))
                  SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatChange(numbers.last! - numbers.first!),
                          style: AppTextStyles.section,
                        ),
                        const LocalText('Change since first result'),
                      ],
                    ),
                  ),
                if (units.length > 1)
                  const Text('Results use different units. Check each source.'),
                for (final f in facts) ...[
                  const SizedBox(height: 10),
                  InfoCard(
                    icon: Icons.description_outlined,
                    color: AppColors.teal,
                    title: '${f.value} ${f.unit}',
                    subtitle: '${displayDate(f.date)} · Range ${f.refRange}',
                    onTap: () => openSource(context, f),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  double? _lowerBound(List<MedicalFact> facts) {
    if (facts.map((f) => f.refRange).toSet().length != 1) return null;
    final match = RegExp(
      r'^\s*(-?\d+(?:\.\d+)?)\s*[–—-]\s*(-?\d+(?:\.\d+)?)\s*$',
    ).firstMatch(facts.first.refRange);
    return match == null ? null : double.tryParse(match.group(1)!);
  }

  String _formatChange(double value) {
    final rounded = double.parse(value.toStringAsFixed(2));
    return '${rounded > 0 ? '+' : ''}${rounded.toString()}';
  }
}

class MediRouteScreen extends ConsumerWidget {
  const MediRouteScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectedProfileProvider);
    return ScreenFrame(
      title: 'MediRoute',
      art: HeaderArt.progressRing,
      subtitle: 'Explore your record journey',
      icon: Icons.route_rounded,
      back: true,
      children: [
        ref
            .watch(reminderStoreProvider)
            .when(
              loading: () => const LoadingState(),
              error: (_, _) => RetryButton(
                onPressed: () => ref.invalidate(reminderStoreProvider),
              ),
              data: (all) {
                final items = all.where((r) => r.profileId == id).toList();
                final confirmed = items.where((r) => r.confirmed).length;
                return SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionTitle(
                        '$confirmed of ${items.length} reminders confirmed',
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: items.isEmpty ? 0 : confirmed / items.length,
                      ),
                      for (final item in items) ...[
                        const SizedBox(height: 12),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            item.confirmed
                                ? Icons.check_circle
                                : Icons.pending_outlined,
                            color: item.confirmed
                                ? AppColors.teal
                                : AppColors.violet,
                          ),
                          title: Text(item.title),
                          subtitle: Text(
                            '${displayDate(item.date)} · ${item.confirmed ? 'Confirmed' : 'Needs your approval'}',
                          ),
                          onTap: () => context.go(AppRoutes.tasks),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
        PrimaryButton(
          label: 'Review reminders',
          onPressed: () => context.go(AppRoutes.tasks),
        ),
        InfoCard(
          icon: Icons.timeline_rounded,
          color: AppColors.violet,
          title: 'Medical timeline',
          subtitle: 'Browse events by date',
          onTap: () => context.go(AppRoutes.timeline),
        ),
        InfoCard(
          icon: Icons.folder_outlined,
          color: AppColors.teal,
          title: 'My documents',
          subtitle: 'Open your record sources',
          onTap: () => context.push(AppRoutes.documents),
        ),
        InfoCard(
          icon: Icons.medical_services_outlined,
          color: AppColors.pink,
          title: 'Doctor visit',
          subtitle: 'Prepare records and questions',
          onTap: () => context.push(AppRoutes.doctorVisit),
        ),
      ],
    );
  }
}

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(selectedProfileProvider);
    return ScreenFrame(
      title: 'Reminders',
      subtitle: 'Review suggested tasks',
      icon: Icons.checklist_rounded,
      children: [
        OutlineButton(
          label: 'Open MediRoute tracker',
          onPressed: () => context.push(AppRoutes.mediRoute),
        ),
        ref
            .watch(reminderStoreProvider)
            .when(
              loading: () => const LoadingState(),
              error: (_, _) => RetryButton(
                onPressed: () => ref.invalidate(reminderStoreProvider),
              ),
              data: (all) {
                final items = all.where((r) => r.profileId == id).toList();
                if (items.isEmpty) {
                  return const LocalText('No reminders for this profile.');
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final r in items) ...[
                      SurfaceCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SectionTitle(r.title),
                            Text(displayDate(r.date)),
                            LocalText(
                              r.confirmed ? 'Confirmed' : 'Needs your approval',
                            ),
                            if (!r.confirmed)
                              TextButton(
                                onPressed: () async {
                                  final approved = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Confirm reminder?'),
                                      content: Text(r.title),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: const Text('Confirm'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (approved != true || !context.mounted) {
                                    return;
                                  }
                                  try {
                                    await ref
                                        .read(medicalRepositoryProvider)
                                        .confirmReminder(r.id);
                                    ref
                                        .read(reminderStoreProvider.notifier)
                                        .confirm(r.id);
                                  } catch (_) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Could not confirm reminder.',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                                child: const Text('Review and confirm'),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
      ],
    );
  }
}

class DoctorVisitScreen extends ConsumerStatefulWidget {
  const DoctorVisitScreen({super.key});
  @override
  ConsumerState<DoctorVisitScreen> createState() => _DoctorVisitScreenState();
}

class _DoctorVisitScreenState extends ConsumerState<DoctorVisitScreen> {
  String? _id;
  Future<Json>? _prep;
  @override
  Widget build(BuildContext context) {
    final id = ref.watch(selectedProfileProvider);
    if (_id != id) {
      _id = id;
      _prep = ref.read(medicalRepositoryProvider).visitPrep(id);
    }
    return ScreenFrame(
      title: 'Doctor visit',
      subtitle: 'Prepare for your appointment',
      icon: Icons.medical_services_outlined,
      back: true,
      children: [
        FutureBuilder<Json>(
          future: _prep,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return RetryButton(onPressed: () => setState(() => _id = null));
            }
            if (!snapshot.hasData) {
              return const LoadingState();
            }
            final facts = MedicalFact.listFromJson(
              snapshot.data!['facts'] as List? ?? [],
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionTitle('Visit summary'),
                      Text(
                        snapshot.data!['summary'] as String? ??
                            'Summary unavailable.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const SectionTitle('Records to bring'),
                for (final f in facts) ...[
                  const SizedBox(height: 8),
                  InfoCard(
                    icon: Icons.description_outlined,
                    color: AppColors.violet,
                    title: f.name,
                    subtitle: '${f.value} ${f.unit} · ${displayDate(f.date)}',
                    onTap: () => openSource(context, f),
                  ),
                ],
                const SizedBox(height: 12),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionTitle('Questions for your doctor'),
                      for (final q
                          in snapshot.data!['questions'] as List? ?? [])
                        Text('• $q'),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
