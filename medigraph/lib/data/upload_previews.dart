import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';

/// Original images selected in this session. Nothing is written to disk.
class UploadPreviews extends Notifier<Map<String, Uint8List>> {
  @override
  Map<String, Uint8List> build() => const {};

  void stage(String jobId, String filename, Uint8List bytes) {
    final extension = filename.toLowerCase().split('.').last;
    if (!['png', 'jpg', 'jpeg'].contains(extension)) return;
    state = {...state, 'job:$jobId': bytes};
  }

  void link(String jobId, List<MedicalFact> facts) {
    final bytes = state['job:$jobId'];
    if (bytes == null || facts.isEmpty) return;
    final next = Map<String, Uint8List>.of(state)..remove('job:$jobId');
    for (final fact in facts) {
      next['${fact.profileId}:${fact.docId}'] = bytes;
    }
    state = next;
  }

  void remove(String profileId, String docId) {
    final next = Map<String, Uint8List>.of(state)..remove('$profileId:$docId');
    state = next;
  }
}

final uploadPreviewsProvider =
    NotifierProvider<UploadPreviews, Map<String, Uint8List>>(
      UploadPreviews.new,
    );
