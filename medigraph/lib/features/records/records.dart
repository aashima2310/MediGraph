import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:flutter/material.dart';
import '../../widgets/header_art.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/routes.dart';
import '../../core/config.dart';
import '../../core/formatting.dart';
import '../../core/language.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../data/record_insights.dart';
import '../../data/upload_previews.dart';
import '../../data/workspace.dart';
import '../../widgets/controls.dart';
import '../../widgets/hover_info.dart';
import '../../widgets/medicine_reminder_prompt.dart';
import '../../widgets/original_image_preview.dart';
import '../../widgets/original_pdf_preview.dart';
import '../../widgets/screen.dart';
import '../../widgets/status.dart';
import '../../widgets/visuals.dart';

void openSource(BuildContext context, MedicalFact fact) =>
    context.push(AppRoutes.source(fact.docId, fact.page, fact.profileId));

class AddDocumentScreen extends ConsumerStatefulWidget {
  const AddDocumentScreen({super.key});
  @override
  ConsumerState<AddDocumentScreen> createState() => _AddDocumentScreenState();
}

class _AddDocumentScreenState extends ConsumerState<AddDocumentScreen> {
  bool _busy = false;

  Future<void> _upload({bool sample = false, bool camera = false}) async {
    try {
      late final List<int> bytes;
      late final String name;
      if (sample) {
        setState(() => _busy = true);
        bytes = utf8.encode('Fictional demo report');
        name = 'Sample blood report.pdf';
      } else if (camera && !kIsWeb) {
        final image = await ImagePicker().pickImage(source: ImageSource.camera);
        if (image == null) return;
        if (!mounted) return;
        setState(() => _busy = true);
        bytes = await image.readAsBytes();
        name = image.name;
      } else {
        final file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
        );
        if (file == null) return;
        if (!mounted) return;
        setState(() => _busy = true);
        bytes = await file.readAsBytes();
        name = file.name;
      }
      debugPrint('[upload] picked $name (${bytes.length} bytes)');
      if (!mounted) return;
      var uploadProfileId = ref.read(selectedProfileProvider);
      if (uploadProfileId.isEmpty) {
        final profiles = await ref
            .read(medicalRepositoryProvider)
            .profiles()
            .timeout(const Duration(seconds: 20));
        if (profiles.isEmpty) throw StateError('No profile loaded.');
        uploadProfileId = profiles.first.id;
        ref.read(selectedProfileProvider.notifier).select(uploadProfileId);
      }
      debugPrint('[upload] posting for profile $uploadProfileId');
      if (!mounted) return;
      final result = await ref
          .read(medicalRepositoryProvider)
          .upload(
            Uint8List.fromList(bytes),
            name,
            uploadProfileId,
          );
      if (mounted) {
        if (!sample) {
          ref
              .read(uploadPreviewsProvider.notifier)
              .stage(
                result['job_id'] as String,
                name,
                Uint8List.fromList(bytes),
              );
        }
        context.push(AppRoutes.reading(result['job_id'] as String));
      }
    } catch (error) {
      debugPrint('[upload] failed: $error');
      if (mounted) {
        final offline =
            error is DioException &&
            (error.type == DioExceptionType.connectionError ||
                error.type == DioExceptionType.connectionTimeout);
        context.push(offline ? AppRoutes.noInternet : AppRoutes.uploadFailed);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(
    title: 'Add document',
    subtitle: 'Upload a medical record',
    icon: Icons.upload_file_rounded,
    back: true,
    children: [
      Material(
        color: AppColors.navActive,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.card),
          onTap: _busy ? null : () => _upload(camera: true),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.violet,
                  child: Icon(Icons.add_rounded, size: 34, color: Colors.white),
                ),
                SizedBox(height: 12),
                SectionTitle('Scan a report'),
                Text('PDF, JPG or PNG', textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
      PrimaryButton(
        label: _busy ? 'Uploading…' : 'Choose file',
        icon: Icons.folder_open,
        onPressed: _busy ? null : () => _upload(),
      ),
      if (AppConfig.useMock)
        OutlineButton(
          label: 'Try sample report',
          onPressed: _busy ? null : () => _upload(sample: true),
        ),
      if (AppConfig.useMock)
        Text(tr(context, 'Demo uploads use a fictional result for review.')),
    ],
  );
}

class ReadingScreen extends ConsumerStatefulWidget {
  const ReadingScreen({super.key, required this.jobId});
  final String jobId;
  @override
  ConsumerState<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends ConsumerState<ReadingScreen> {
  late Future<Json> _job;
  @override
  void initState() {
    super.initState();
    _job = _load();
  }

  Future<Json> _load() async {
    final repo = ref.read(medicalRepositoryProvider);
    for (var i = 0; i < 60; i++) {
      final job = await repo.job(widget.jobId);
      if (!['pending', 'running'].contains(job['status'])) {
        if (mounted) {
          final facts = MedicalFact.listFromJson(job['facts'] as List? ?? []);
          ref.read(uploadPreviewsProvider.notifier).link(widget.jobId, facts);
          // The server may have added documents and suggested reminders.
          ref.invalidate(reminderStoreProvider);
          ref.invalidate(documentsProvider);
          ref.invalidate(timelineProvider);
        }
        return job;
      }
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    return {'status': 'failed'};
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(
    title: 'Reading report',
    art: HeaderArt.scanningReport,
    subtitle: 'Review the values before saving',
    icon: Icons.document_scanner_outlined,
    back: true,
    children: [
      FutureBuilder<Json>(
        future: _job,
        builder: (context, snapshot) {
          if (snapshot.hasError || snapshot.data?['status'] == 'failed') {
            return OutlineButton(
              label: 'Retry reading',
              onPressed: () => setState(() => _job = _load()),
            );
          }
          if (!snapshot.hasData) {
            return const SurfaceCard(
              child: ScanLine(
                child: SizedBox(
                  height: 160,
                  child: Center(
                    child: Icon(
                      Icons.description_outlined,
                      size: 60,
                      color: AppColors.violet,
                    ),
                  ),
                ),
              ),
            );
          }
          final facts = MedicalFact.listFromJson(
            snapshot.data!['facts'] as List? ?? [],
          );
          return _ReviewFacts(
            facts: facts,
            needsReview: snapshot.data!['status'] == 'needs review',
          );
        },
      ),
    ],
  );
}

class _ReviewFacts extends ConsumerStatefulWidget {
  const _ReviewFacts({required this.facts, required this.needsReview});
  final List<MedicalFact> facts;
  final bool needsReview;
  @override
  ConsumerState<_ReviewFacts> createState() => _ReviewFactsState();
}

class _ReviewFactsState extends ConsumerState<_ReviewFacts> {
  late final List<MedicalFact> _facts = List.of(widget.facts);
  final Set<int> _approved = {};
  bool _saving = false;
  String? _error;
  Future<void> _correct(int index) async {
    final fact = _facts[index];
    var name = fact.name;
    var value = fact.value;
    var unit = fact.unit;
    var range = fact.refRange;
    var type = fact.type;
    var date = fact.date.toIso8601String().split('T').first;
    final form = GlobalKey<FormState>();
    final edited = await showDialog<MedicalFact>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Review extracted fields'),
        content: Form(
          key: form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final field in [
                  ('Name', name, (String v) => name = v),
                  ('Value', value, (String v) => value = v),
                  ('Unit', unit, (String v) => unit = v),
                  ('Reference range', range, (String v) => range = v),
                  ('Type', type, (String v) => type = v),
                  ('Date (YYYY-MM-DD)', date, (String v) => date = v),
                ])
                  TextFormField(
                    initialValue: field.$2,
                    decoration: InputDecoration(labelText: field.$1),
                    onChanged: field.$3,
                    validator: (v) {
                      if (field.$1 == 'Date (YYYY-MM-DD)' &&
                          DateTime.tryParse(v ?? '') == null) {
                        return 'Enter a valid date';
                      }
                      if ((field.$1 == 'Name' || field.$1 == 'Value') &&
                          (v ?? '').trim().isEmpty) {
                        return 'Required';
                      }
                      return null;
                    },
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(
                  context,
                  fact.copyWith(
                    name: name.trim(),
                    value: value.trim(),
                    unit: unit.trim(),
                    refRange: range.trim(),
                    type: type.trim(),
                    date: DateTime.parse(date),
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (mounted && edited != null) {
      setState(() {
        _facts[index] = edited;
        _approved.add(index);
      });
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(medicalRepositoryProvider).confirmFacts(_facts);
      for (final fact in _facts) {
        ref.invalidate(timelineProvider(fact.profileId));
        ref.invalidate(documentsProvider(fact.profileId));
      }
      if (!mounted) return;
      final medicines = _facts.where(isMedicineFact).toList();
      if (medicines.isNotEmpty) {
        final existing =
            ref.read(reminderStoreProvider).value ?? const <Reminder>[];
        final profileId = medicines.first.profileId;
        final suggestions = unscheduledMedicines(
          medicines,
          existing.where((r) => r.profileId == profileId).toList(),
        );
        if (suggestions.isNotEmpty && mounted) {
          await showMedicineReminderDialog(
            context,
            profileId: profileId,
            medicines: suggestions,
          );
        }
      }
      if (mounted) context.go(AppRoutes.timeline);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not save. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (_facts.isEmpty) ...[
        const SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle('Document stored'),
              Text(
                'The original file is saved to your private MediGraph storage. No values were extracted from it.',
              ),
            ],
          ),
        ),
        PrimaryButton(
          label: 'View documents',
          onPressed: () => context.go(AppRoutes.documents),
        ),
      ],
      if (_facts.isEmpty) const Text('No values were found.'),
      for (var i = 0; i < _facts.length; i++) ...[
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(_facts[i].name),
              Text('${_facts[i].value} ${_facts[i].unit}'),
              Text('${_facts[i].type} · ${displayDate(_facts[i].date)}'),
              if (_facts[i].refRange.isNotEmpty)
                Text('Range: ${_facts[i].refRange}'),
              Text('Page ${_facts[i].page} · ${_facts[i].status}'),
              if (widget.needsReview || _facts[i].confidence < .8)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr(context, 'I approve this value')),
                  value: _approved.contains(i),
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      _approved.add(i);
                    } else {
                      _approved.remove(i);
                    }
                  }),
                ),
              TextButton(
                onPressed: () => _correct(i),
                child: Text(tr(context, 'Correct value')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      PrimaryButton(
        label: 'Confirm and save',
        onPressed:
            _saving ||
                _facts.isEmpty ||
                _facts.asMap().entries.any(
                  (e) =>
                      (widget.needsReview || e.value.confidence < .8) &&
                      !_approved.contains(e.key),
                )
            ? null
            : _save,
      ),
      if (_error != null)
        Text(_error!, style: const TextStyle(color: AppColors.danger)),
    ],
  );
}

class TimelineScreen extends ConsumerStatefulWidget {
  const TimelineScreen({super.key});
  @override
  ConsumerState<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends ConsumerState<TimelineScreen> {
  DateTimeRange? _range;
  String _filter = 'All';
  @override
  Widget build(BuildContext context) {
    final id = ref.watch(selectedProfileProvider);
    final facts = ref.watch(timelineProvider(id));
    return ScreenFrame(
      title: 'Medical timeline',
      art: HeaderArt.knowledgeGraph,
      subtitle: 'Your records in date order',
      icon: Icons.timeline_rounded,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final filter in [
              'All',
              'Tests',
              'Visits',
              'Prescriptions',
              'Follow-ups',
              'Admissions',
            ])
              ChoiceChip(
                label: Text(tr(context, filter)),
                selected: _filter == filter,
                onSelected: (_) => setState(() => _filter = filter),
              ),
            IconButton(
              tooltip: tr(context, 'Filter by date'),
              icon: const Icon(Icons.calendar_month_outlined),
              onPressed: () async {
                final range = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now().add(const Duration(days: 365)),
                  initialDateRange: _range,
                );
                if (mounted && range != null) setState(() => _range = range);
              },
            ),
          ],
        ),
        if (_range != null)
          TextButton(
            onPressed: () => setState(() => _range = null),
            child: Text(
              '${displayDate(_range!.start)} – ${displayDate(_range!.end)} · ${tr(context, 'Clear filter')}',
            ),
          ),
        facts.when(
          loading: () => const LoadingState(),
          error: (_, _) => RetryButton(
            onPressed: () => ref.invalidate(timelineProvider(id)),
          ),
          data: (items) {
            final visible =
                items
                    .where(
                      (f) =>
                          (_filter == 'All' ||
                              timelineCategory(f.type) ==
                                  switch (_filter) {
                                    'Tests' => TimelineCategory.tests,
                                    'Visits' => TimelineCategory.visits,
                                    'Prescriptions' =>
                                      TimelineCategory.prescriptions,
                                    'Follow-ups' => TimelineCategory.followUps,
                                    'Admissions' => TimelineCategory.admissions,
                                    _ => TimelineCategory.other,
                                  }) &&
                          (_range == null ||
                              (!f.date.isBefore(_range!.start) &&
                                  f.date.isBefore(
                                    _range!.end.add(const Duration(days: 1)),
                                  ))),
                    )
                    .toList()
                  ..sort((a, b) => b.date.compareTo(a.date));
            if (visible.isEmpty) {
              if (_filter != 'All' || _range != null) {
                return const LocalText('No records match this filter.');
              }
              return const EmptyRecords();
            }
            final conflicts = reviewGroups(items);
            final byDate = <String, List<MedicalFact>>{};
            for (final f in visible) {
              byDate.putIfAbsent(displayDate(f.date), () => []).add(f);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (conflicts.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => context.push(AppRoutes.conflictReview),
                    icon: const Icon(Icons.warning_amber_rounded),
                    label: Text(
                      'Review ${conflicts.length} possible duplicate groups',
                    ),
                  ),
                for (final entry in byDate.entries) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 64,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12, right: 6),
                          child: Text(
                            displayShortDate(entry.value.first.date),
                            style: AppTextStyles.cardTitle,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final f in entry.value) ...[
                              HoverInfo(
                                content: FactHoverDetails(fact: f),
                                child: InfoCard(
                                  icon: switch (timelineCategory(f.type)) {
                                    TimelineCategory.tests =>
                                      Icons.science_outlined,
                                    TimelineCategory.visits =>
                                      Icons.medical_services_outlined,
                                    TimelineCategory.prescriptions =>
                                      Icons.medication_outlined,
                                    TimelineCategory.followUps =>
                                      Icons.event_repeat_outlined,
                                    TimelineCategory.admissions =>
                                      Icons.local_hospital_outlined,
                                    TimelineCategory.other =>
                                      Icons.description_outlined,
                                  },
                                  color: AppColors.violet,
                                  title: f.name,
                                  subtitle: [
                                    if (f.value.isNotEmpty)
                                      '${f.value} ${f.unit}'.trim(),
                                    'Page ${f.page}',
                                  ].join(' · '),
                                  onTap: () => openSource(context, f),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                ],
              ],
            );
          },
        ),
        OutlineButton(
          label: 'Compare results',
          onPressed: () => context.push(AppRoutes.comparePicker),
        ),
        OutlineButton(
          label: 'Explore knowledge graph',
          onPressed: () => context.push(AppRoutes.recordGraph),
        ),
      ],
    );
  }
}

class SourceProofScreen extends ConsumerWidget {
  const SourceProofScreen({
    super.key,
    required this.docId,
    required this.page,
    required this.profileId,
  });
  final String docId;
  final int page;
  final String profileId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(profilesProvider);
    final allowed = profiles.value?.any((p) => p.id == profileId) ?? false;
    final facts = allowed ? ref.watch(timelineProvider(profileId)) : null;
    final docs = allowed ? ref.watch(documentsProvider(profileId)) : null;
    final doc = docs?.value?.where((d) => d.id == docId).firstOrNull;
    final image = ref.watch(uploadPreviewsProvider)['$profileId:$docId'];
    final database = ref.watch(databaseRepositoryProvider);
    final stored = image == null && database != null
        ? ref.watch(originalDocumentProvider((profileId, docId)))
        : null;
    final bytes = image?.bytes ?? stored?.value;
    final isPdf =
        image?.isPdf ?? (doc?.title.toLowerCase().endsWith('.pdf') ?? false);
    final pageFacts =
        facts?.value
            ?.where((f) => f.docId == docId && f.page == page)
            .toList() ??
        const <MedicalFact>[];
    return ScreenFrame(
      title: 'Source proof',
      subtitle: 'Document and page',
      icon: Icons.fact_check_outlined,
      back: true,
      children: [
        if (profiles.isLoading ||
            (allowed && (facts!.isLoading || docs!.isLoading)))
          const LoadingState()
        else if (!allowed || doc == null || facts?.hasError == true)
          const LocalText('This source is unavailable.')
        else
          SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(doc.title),
                Text('Page $page · ${displayDate(doc.date)}'),
                const Divider(height: 28),
                const SizedBox(height: 12),
                if (bytes != null && (isPdf || page == 1)) ...[
                  if (isPdf)
                    OriginalPdfPreview(
                      bytes: bytes,
                      sourceName: '$profileId:$docId',
                      page: page,
                      facts: pageFacts,
                      highlight: !AppConfig.useMock,
                    )
                  else
                    OriginalImagePreview(
                      bytes: bytes,
                      facts: pageFacts,
                      highlight: !AppConfig.useMock,
                    ),
                  if (AppConfig.useMock)
                    const Text(
                      'Demo extraction does not describe the selected file.',
                    ),
                ] else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.lilac),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tr(context, 'Recorded values on this page')),
                        const SizedBox(height: 12),
                        for (final f in pageFacts)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            color: AppColors.highlight.withValues(alpha: .5),
                            child: Text('${f.name}  ${f.value} ${f.unit}'),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                if (stored?.isLoading == true)
                  const LinearProgressIndicator()
                else if (bytes == null || (!isPdf && page != 1))
                  Text(
                    tr(
                      context,
                      AppConfig.useMock
                          ? 'Fictional page preview'
                          : 'Original file preview is unavailable.',
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
