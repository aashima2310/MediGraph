import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models.dart';
import 'status.dart';

/// Displays an image selected during this session. Boxes use normalized
/// left, top, right, bottom coordinates from the extraction response.
class OriginalImagePreview extends StatefulWidget {
  const OriginalImagePreview({
    super.key,
    required this.bytes,
    required this.facts,
    this.highlight = true,
  });
  final Uint8List bytes;
  final List<MedicalFact> facts;
  final bool highlight;
  @override
  State<OriginalImagePreview> createState() => _OriginalImagePreviewState();
}

class _OriginalImagePreviewState extends State<OriginalImagePreview> {
  late final Future<double> _ratio = _readRatio();
  Future<double> _readRatio() async {
    final codec = await ui.instantiateImageCodec(widget.bytes);
    try {
      final frame = await codec.getNextFrame();
      final ratio = frame.image.width / frame.image.height;
      frame.image.dispose();
      return ratio;
    } finally {
      codec.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<double>(
    future: _ratio,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Text('This image could not be previewed.');
      }
      if (!snapshot.hasData) return const LoadingState();
      return AspectRatio(
        aspectRatio: snapshot.data!,
        child: LayoutBuilder(
          builder: (context, size) => Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(
                widget.bytes,
                fit: BoxFit.fill,
                errorBuilder: (_, _, _) => const Text('Image unavailable'),
              ),
              if (widget.highlight)
                for (final fact in widget.facts)
                  if (fact.box.length == 4 &&
                      fact.box.every((v) => v.isFinite) &&
                      fact.box[2] > fact.box[0] &&
                      fact.box[3] > fact.box[1])
                    Positioned(
                      left: fact.box[0].clamp(0.0, 1.0) * size.maxWidth,
                      top: fact.box[1].clamp(0.0, 1.0) * size.maxHeight,
                      width:
                          (fact.box[2].clamp(0.0, 1.0) -
                              fact.box[0].clamp(0.0, 1.0)) *
                          size.maxWidth,
                      height:
                          (fact.box[3].clamp(0.0, 1.0) -
                              fact.box[1].clamp(0.0, 1.0)) *
                          size.maxHeight,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.highlight.withValues(alpha: .18),
                            border: Border.all(
                              color: AppColors.amber,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
            ],
          ),
        ),
      );
    },
  );
}
