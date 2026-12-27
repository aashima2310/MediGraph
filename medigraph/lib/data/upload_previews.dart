import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';

class UploadedPreview {
  const UploadedPreview(this.bytes, this.filename);
  final Uint8List bytes;
  final String filename;
  bool get isPdf => filename.toLowerCase().endsWith('.pdf');
}

/// Originals selected in this session. Nothing is written to disk.
class UploadPreviews extends Notifier<Map<String, UploadedPreview>> {
  @override
  Map<String, UploadedPreview> build() => const {};

  void stage(String jobId, String filename, Uint8List bytes) {
    final extension = filename.toLowerCase().split('.').last;
    if (!['png', 'jpg', 'jpeg', 'pdf'].contains(extension)) return;
    state = {...state, 'job:$jobId': UploadedPreview(bytes, filename)};
  }

  void link(String jobId, List<MedicalFact> facts) {
    final bytes = state['job:$jobId'];
    if (bytes == null || facts.isEmpty) return;
    final next = Map<String, UploadedPreview>.of(state)..remove('job:$jobId');
    for (final fact in facts) {
      next['${fact.profileId}:${fact.docId}'] = bytes;
    }
    state = next;
  }

  void remove(String profileId, String docId) {
    final next = Map<String, UploadedPreview>.of(state)
      ..remove('$profileId:$docId');
    state = next;
  }
}

final uploadPreviewsProvider =
    NotifierProvider<UploadPreviews, Map<String, UploadedPreview>>(
      UploadPreviews.new,
    );
