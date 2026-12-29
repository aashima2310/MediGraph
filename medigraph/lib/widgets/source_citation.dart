import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/formatting.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/providers.dart';
import 'hover_info.dart';

class SourceCitation extends ConsumerWidget {
  const SourceCitation({super.key, required this.fact, required this.onOpen});
  final MedicalFact fact;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doc = ref
        .watch(documentsProvider(fact.profileId))
        .value
        ?.where((d) => d.id == fact.docId)
        .firstOrNull;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return HoverInfo(
      content: FactHoverDetails(
        fact: fact,
        titleOverride: doc?.title ?? fact.name,
      ),
      child: Card(
        margin: const EdgeInsets.only(top: 8),
        color: isDark ? AppColors.darkSurfaceAlt : AppColors.background,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadii.input),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc?.title ?? 'Source document',
                  style: AppTextStyles.cardTitle.copyWith(
                    color: isDark ? AppColors.darkInk : AppColors.ink,
                  ),
                ),
                Text(
                  '${displayDate(doc?.date ?? fact.date)} · Page ${fact.page}',
                  style: AppTextStyles.cardSubtitle.copyWith(
                    color: isDark ? AppColors.darkMuted : AppColors.navInactive,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Extracted value: ${fact.name} — ${fact.value} ${fact.unit}',
                ),
                const SizedBox(height: 4),
                Text(
                  'Open source →',
                  style: TextStyle(
                    color: isDark ? const Color(0xFFB5A4FF) : AppColors.violet,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
