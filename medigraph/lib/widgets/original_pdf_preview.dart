import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../core/theme.dart';
import '../data/models.dart';

/// A scrollable, zoomable preview of an original selected in this session.
class OriginalPdfPreview extends StatelessWidget {
  const OriginalPdfPreview({
    super.key,
    required this.bytes,
    required this.sourceName,
    required this.page,
    required this.facts,
    this.highlight = true,
  });

  final Uint8List bytes;
  final String sourceName;
  final int page;
  final List<MedicalFact> facts;
  final bool highlight;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 420,
    child: PdfViewer.data(
      bytes,
      key: ValueKey('$sourceName:$page'),
      sourceName: sourceName,
      initialPageNumber: page < 1 ? 1 : page,
      params: PdfViewerParams(
        pageOverlaysBuilder: (context, rect, pdfPage) {
          if (!highlight || pdfPage.pageNumber != page) return const [];
          return [
            for (final fact in facts)
              if (fact.box.length == 4 &&
                  fact.box.every((v) => v.isFinite) &&
                  fact.box[2].clamp(0.0, 1.0) > fact.box[0].clamp(0.0, 1.0) &&
                  fact.box[3].clamp(0.0, 1.0) > fact.box[1].clamp(0.0, 1.0))
                Positioned(
                  left: fact.box[0].clamp(0.0, 1.0) * rect.width,
                  top: fact.box[1].clamp(0.0, 1.0) * rect.height,
                  width:
                      (fact.box[2].clamp(0.0, 1.0) -
                          fact.box[0].clamp(0.0, 1.0)) *
                      rect.width,
                  height:
                      (fact.box[3].clamp(0.0, 1.0) -
                          fact.box[1].clamp(0.0, 1.0)) *
                      rect.height,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.highlight.withValues(alpha: .18),
                        border: Border.all(color: AppColors.amber, width: 2),
                      ),
                    ),
                  ),
                ),
          ];
        },
      ),
    ),
  );
}
