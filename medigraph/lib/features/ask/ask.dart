import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../core/language.dart';
import '../../data/medical_repository.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../widgets/ai_avatar.dart';
import '../../widgets/chat_actions.dart';
import '../../widgets/controls.dart';
import '../../widgets/header_art.dart';
import '../../widgets/screen.dart';
import '../../widgets/source_citation.dart';
import '../records/records.dart';
import '../voice/voice.dart';

bool isAdviceRequest(String text) {
  final q = text.toLowerCase();
  return RegExp(
        r'\b(diagnos\w*|prescrib\w*|what (medicine|medication|drug)|which (medicine|medication|drug)|should (i|we) (take|stop|start)|dosage|what dose|do i have|am i suffering from|treat my)\b',
      ).hasMatch(q) ||
      ['निदान', 'कौन सी दवा', 'कौनसी दवा', 'दवा बताओ', 'खुराक'].any(q.contains);
}

class AskScreen extends StatelessWidget {
  const AskScreen({super.key});
  @override
  Widget build(BuildContext context) => const ChatScreen(embedded: true);
}

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    super.key,
    this.initialQuestion,
    this.voiceQuestion,
    this.embedded = false,
  });
  final String? initialQuestion;
  final VoiceQuestion? voiceQuestion;
  final bool embedded;
  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  late final _input = TextEditingController(text: widget.initialQuestion);
  final _scroll = ScrollController();
  final List<
    ({
      String question,
      String answer,
      List<MedicalFact> sources,
      List<Json> actions,
      bool refused,
      String? audioUrl,
    })
  >
  _messages = [];
  bool _busy = false;
  String? _speakingUrl;
  String? _error;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadHistory();
      if (mounted && widget.voiceQuestion != null) {
        await _send(audio: widget.voiceQuestion!.audio);
      }
    });
  }

  Future<void> _loadHistory() async {
    if (!mounted) return;
    final repository = ref.read(medicalRepositoryProvider);
    if (repository is! ApiMedicalRepository) return;
    final profileId = ref.read(selectedProfileProvider);
    if (profileId.isEmpty) return;
    setState(() => _busy = true);
    try {
      final turns = await repository.chatHistory(profileId);
      if (!mounted || profileId != ref.read(selectedProfileProvider)) return;
      setState(() {
        _messages
          ..clear()
          ..addAll([
            for (final t in turns)
              (
                question: t['question'] as String,
                answer: t['answer'] as String,
                sources: MedicalFact.listFromJson(
                  t['sources'] as List? ?? [],
                ).where((fact) => fact.profileId == profileId).toList(),
                actions: const <Json>[],
                refused: t['intent'] == 'medical_advice_refusal',
                audioUrl: null,
              ),
          ]);
      });
    } catch (_) {
      // Chat still works if earlier messages cannot be loaded.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send({Uint8List? audio}) async {
    final q = audio == null ? _input.text.trim() : 'Voice question';
    if (q.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (isAdviceRequest(q)) {
        setState(
          () => _messages.add((
            question: q,
            answer:
                'MediGraph cannot diagnose conditions or recommend medicines. Please discuss medical questions with a qualified clinician.',
            sources: <MedicalFact>[],
            actions: const <Json>[],
            refused: true,
            audioUrl: null,
          )),
        );
      } else {
        var profileId = ref.read(selectedProfileProvider);
        if (profileId.isEmpty) {
          final profiles = await ref.read(profilesProvider.future);
          if (profiles.isEmpty) throw StateError('No profile loaded.');
          profileId = profiles.first.id;
          ref.read(selectedProfileProvider.notifier).select(profileId);
        }
        final result = await ref
            .read(medicalRepositoryProvider)
            .ask(
              text: audio == null ? q : null,
              audio: audio,
              language: ref.read(languageProvider).languageCode,
              profileId: profileId,
            );
        final sources = MedicalFact.listFromJson(
          result['sources'] as List? ?? [],
        ).where((fact) => fact.profileId == profileId).toList();
        final actions = [
          for (final item in (result['actions'] as List? ?? []))
            if (item is Map) Map<String, dynamic>.from(item),
        ];
        if (!mounted) return;
        setState(
          () => _messages.add((
            question: audio == null
                ? q
                : (result['transcript'] as String? ?? q),
            answer: (result['answer'] as String?)?.trim().isNotEmpty == true
                ? result['answer'] as String
                : 'No matching records are available.',
            sources: sources,
            actions: actions,
            refused: result['intent'] == 'medical_advice_refusal',
            audioUrl: result['audio_url'] as String?,
          )),
        );
      }
      _input.clear();
    } catch (error) {
      if (mounted) {
        final message = switch (error) {
          UnsupportedError() =>
            'Backend API is not connected. Launch with --dart-define=API_BASE_URL=http://127.0.0.1:8000.',
          DioException(response: final res) when res?.statusCode == 401 =>
            'Session expired or wrong project. Please sign in again.',
          DioException(type: DioExceptionType.connectionError) ||
          DioException(type: DioExceptionType.connectionTimeout) =>
            'Could not reach the backend API. Check that uvicorn is running on API_BASE_URL.',
          DioException(response: final res) when res?.statusCode != null =>
            'Server error (${res!.statusCode}). Check backend logs and try again.',
          _ => 'Could not get an answer. Please try again.',
        };
        setState(() => _error = message);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_scroll.hasClients) return;
          final end = _scroll.position.maxScrollExtent;
          if (MediaQuery.disableAnimationsOf(context)) {
            _scroll.jumpTo(end);
          } else {
            _scroll.animateTo(
              end,
              duration: AppMotion.entry,
              curve: Curves.easeOut,
            );
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(selectedProfileProvider, (_, _) {
      setState(_messages.clear);
      _loadHistory();
    });
    return _screen(context);
  }

  Widget _screen(BuildContext context) => ScreenFrame(
    title: widget.embedded ? 'Ask MediGraph' : 'Ask chat',
    subtitle: 'Answers from your records, with source pages',
    art: HeaderArt.voiceWaveform,
    icon: Icons.chat_bubble_outline,
    back: !widget.embedded,
    scrollController: _scroll,
    footer: Material(
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: AppInput(
                label: 'Your question',
                controller: _input,
                minLines: 1,
                maxLines: 3,
                onChanged: (_) => setState(() {}),
              ),
            ),
            if (widget.embedded)
              IconButton(
                tooltip: tr(context, 'Record a voice question'),
                onPressed: () => context.push(AppRoutes.voice),
                icon: const Icon(Icons.mic_rounded),
              ),
            IconButton.filled(
              tooltip: tr(context, 'Send'),
              onPressed: _busy || _input.text.trim().isEmpty
                  ? null
                  : () => _send(),
              icon: const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    ),
    children: [
      Center(
        child: AiAvatar(
          size: widget.embedded ? 88 : 72,
          showStatusPill: true,
          state: _speakingUrl != null
              ? AiAvatarState.speaking
              : _busy
              ? AiAvatarState.thinking
              : AiAvatarState.idle,
          statusLabel: _speakingUrl != null
              ? 'Speaking…'
              : _busy
              ? 'Thinking…'
              : 'Tap mic or ask below',
          onTap: widget.embedded ? () => context.push(AppRoutes.voice) : null,
        ),
      ),
      if (_messages.isEmpty && widget.embedded) ...[
        const LocalText('Try asking about a recorded result.'),
        for (final q in [
          'Show my hemoglobin result',
          'Show my vitamin D result',
          'Find a pharmacy near me',
          'Book doctor appointment tomorrow at 10 AM',
        ])
          OutlinedButton(
            onPressed: _busy
                ? null
                : () {
                    _input.text = tr(context, q);
                    _send();
                  },
            child: Text(tr(context, q)),
          ),
      ],
      for (final m in _messages) ...[
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.violet,
              borderRadius: BorderRadius.circular(AppRadii.card),
            ),
            child: Text(
              tr(context, m.question),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr(context, m.answer),
                style: TextStyle(
                  color: m.refused
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
              if (m.actions.isNotEmpty)
                ChatActionsView(
                  profileId: ref.read(selectedProfileProvider),
                  actions: m.actions,
                ),
              for (final f in m.sources)
                SourceCitation(fact: f, onOpen: () => openSource(context, f)),
              if (m.audioUrl != null)
                AnswerPlayback(
                  url: m.audioUrl!,
                  onSpeakingChanged: (speaking) {
                    if (!mounted) return;
                    setState(() {
                      if (speaking) {
                        _speakingUrl = m.audioUrl;
                      } else if (_speakingUrl == m.audioUrl) {
                        _speakingUrl = null;
                      }
                    });
                  },
                ),
            ],
          ),
        ),
      ],
      if (_busy) const LinearProgressIndicator(),
      if (_error != null)
        Text(_error!, style: const TextStyle(color: AppColors.danger)),
    ],
  );
}
