import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';

import '../../core/routes.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../widgets/ai_avatar.dart';
import '../../widgets/controls.dart';
import '../../widgets/screen.dart';
import '../../widgets/visuals.dart';

/// Wrap mono, 16-bit PCM samples in a WAV container for playback and upload.
Uint8List pcmToWav(Uint8List pcm, {int sampleRate = 16000}) {
  final header = ByteData(44);
  void tag(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      header.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  header.setUint32(4, 36 + pcm.length, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, 1, Endian.little);
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, sampleRate * 2, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  header.setUint32(40, pcm.length, Endian.little);
  return (BytesBuilder(copy: false)
        ..add(header.buffer.asUint8List())
        ..add(pcm))
      .takeBytes();
}

class VoiceScreen extends StatefulWidget {
  const VoiceScreen({super.key});
  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> {
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();
  final _transcript = TextEditingController();
  StreamSubscription<Uint8List>? _subscription;
  BytesBuilder _pcm = BytesBuilder();
  Uint8List? _wav;
  bool _recording = false;
  bool _playingPreview = false;
  bool _busy = false;
  bool _micOff = false;
  String? _error;

  Future<void> _start() async {
    setState(() {
      _busy = true;
      _error = null;
      _micOff = false;
    });
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted) setState(() => _micOff = true);
        return;
      }
      await _player.stop();
      _pcm = BytesBuilder();
      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      _subscription = stream.listen(_pcm.add);
      if (mounted) {
        setState(() {
          _recording = true;
          _wav = null;
          _transcript.clear();
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _micOff = true;
          _error = 'Microphone is unavailable on this device.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    setState(() => _busy = true);
    try {
      await _recorder.stop();
      await _subscription?.cancel();
      final bytes = _pcm.takeBytes();
      if (mounted) {
        setState(() {
          _recording = false;
          _wav = bytes.isEmpty ? null : pcmToWav(bytes);
          if (bytes.isEmpty) _error = 'No audio was captured. Try again.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _recording = false;
          _error = 'Could not stop recording.';
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _play() async {
    try {
      setState(() => _playingPreview = true);
      await _player.setAudioSource(
        AudioSource.uri(Uri.dataFromBytes(_wav!, mimeType: 'audio/wav')),
      );
      await _player.play();
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not play this recording.');
    } finally {
      if (mounted) setState(() => _playingPreview = false);
    }
  }

  @override
  void dispose() {
    _transcript.dispose();
    unawaited(_subscription?.cancel());
    unawaited(_recorder.dispose());
    unawaited(_player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScreenFrame(
    title: _micOff ? 'Microphone off' : 'Voice question',
    subtitle: _micOff
        ? 'Allow microphone access to record a question'
        : 'Record a question about your records',
    icon: _micOff ? Icons.mic_off_rounded : Icons.mic_rounded,
    back: true,
    children: [
      SurfaceCard(
        child: Column(
          children: [
            AiAvatar(
              size: 132,
              showStatusPill: true,
              state: _recording
                  ? AiAvatarState.listening
                  : _playingPreview
                  ? AiAvatarState.speaking
                  : _busy
                  ? AiAvatarState.thinking
                  : AiAvatarState.idle,
              statusLabel: _micOff
                  ? 'Microphone off'
                  : _recording
                  ? 'Listening…'
                  : _playingPreview
                  ? 'Playing back…'
                  : 'Tap below to speak',
              onTap: _busy
                  ? null
                  : _recording
                  ? _stop
                  : _start,
            ),
            const SizedBox(height: 8),
            VoiceWaveform(active: _recording),
          ],
        ),
      ),
      PrimaryButton(
        label: _micOff
            ? 'Try again'
            : _recording
            ? 'Stop recording'
            : 'Start recording',
        onPressed: _busy
            ? null
            : _recording
            ? _stop
            : _start,
      ),
      OutlineButton(
        label: 'Type a question',
        onPressed: _recording || _busy ? null : () => context.go(AppRoutes.ask),
      ),
      if (_wav != null && !_recording) ...[
        OutlineButton(label: 'Play recording', onPressed: _play),
        TextField(
          controller: _transcript,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Optional typed transcript',
            hintText: 'Type your question to review it before sending',
          ),
          onChanged: (_) => setState(() {}),
        ),
        if (_transcript.text.trim().isNotEmpty)
          OutlineButton(
            label: 'Review typed question',
            onPressed: () =>
                context.push(AppRoutes.askChat, extra: _transcript.text.trim()),
          ),
        PrimaryButton(
          label: 'Send recording',
          onPressed: () =>
              context.push(AppRoutes.askChat, extra: VoiceQuestion(_wav!)),
        ),
      ],
      if (_error != null)
        Text(_error!, style: const TextStyle(color: AppColors.danger)),
    ],
  );
}

class AnswerPlayback extends StatefulWidget {
  const AnswerPlayback({
    super.key,
    required this.url,
    this.onSpeakingChanged,
  });
  final String url;
  final ValueChanged<bool>? onSpeakingChanged;
  @override
  State<AnswerPlayback> createState() => _AnswerPlaybackState();
}

class _AnswerPlaybackState extends State<AnswerPlayback> {
  final _player = AudioPlayer();
  StreamSubscription<PlayerState>? _stateSub;
  bool _failed = false;
  bool _loaded = false;
  bool _loading = false;
  bool _lastSpeaking = false;

  @override
  void initState() {
    super.initState();
    _stateSub = _player.playerStateStream.listen((state) {
      final speaking =
          state.playing && state.processingState != ProcessingState.completed;
      if (speaking != _lastSpeaking) {
        _lastSpeaking = speaking;
        widget.onSpeakingChanged?.call(speaking);
      }
    });
  }

  Future<void> _toggle(PlayerState state) async {
    try {
      if (state.playing && state.processingState != ProcessingState.completed) {
        await _player.pause();
        return;
      }
      if (!_loaded) {
        setState(() {
          _loading = true;
          _failed = false;
        });
        await _player.setUrl(widget.url);
        if (!mounted) return;
        setState(() {
          _loaded = true;
          _loading = false;
        });
      }
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      await _player.play();
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    if (_lastSpeaking) {
      final callback = widget.onSpeakingChanged;
      WidgetsBinding.instance.addPostFrameCallback((_) => callback?.call(false));
    }
    unawaited(_stateSub?.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<PlayerState>(
    stream: _player.playerStateStream,
    builder: (context, snapshot) {
      final state = snapshot.data ?? PlayerState(false, ProcessingState.idle);
      final playing =
          state.playing && state.processingState != ProcessingState.completed;
      final avatarState = _loading
          ? AiAvatarState.thinking
          : playing
          ? AiAvatarState.speaking
          : AiAvatarState.idle;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: playing
                  ? AppColors.teal.withValues(alpha: 0.08)
                  : AppColors.background,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: playing
                    ? AppColors.teal.withValues(alpha: 0.45)
                    : AppColors.lilac,
              ),
            ),
            child: Row(
              children: [
                AiAvatar(
                  size: 46,
                  state: avatarState,
                  onTap: _loading ? null : () => _toggle(state),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _loading
                            ? 'Preparing voice…'
                            : playing
                            ? 'MediGraph is speaking…'
                            : 'Hear this answer',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        playing ? 'Tap avatar to pause' : 'Tap to speak aloud',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.navInactive,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: playing ? 'Pause answer' : 'Play answer',
                  onPressed: _loading ? null : () => _toggle(state),
                  icon: Icon(
                    _loading
                        ? Icons.hourglass_top_rounded
                        : playing
                        ? Icons.pause_rounded
                        : Icons.volume_up_rounded,
                  ),
                ),
              ],
            ),
          ),
          if (_loaded)
            StreamBuilder<Duration?>(
              stream: _player.durationStream,
              builder: (context, duration) => StreamBuilder<Duration>(
                stream: _player.positionStream,
                builder: (context, position) {
                  final total = duration.data?.inMilliseconds ?? 0;
                  if (total <= 0) return const SizedBox.shrink();
                  return Slider(
                    value: (position.data?.inMilliseconds ?? 0)
                        .clamp(0, total)
                        .toDouble(),
                    max: total.toDouble(),
                    onChanged: (v) =>
                        _player.seek(Duration(milliseconds: v.round())),
                    semanticFormatterCallback: (v) =>
                        '${(v / 1000).round()} seconds',
                  );
                },
              ),
            ),
          if (_failed) const Text('Audio playback is unavailable.'),
        ],
      );
    },
  );
}
