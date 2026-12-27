import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/language.dart';
import 'screen.dart';

class LanguageSelector extends ConsumerWidget {
  const LanguageSelector({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(languageProvider);
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Language'),
          DropdownButton<Locale>(
            value: locale,
            isExpanded: true,
            items: [
              for (final item in const [Locale('en'), Locale('hi')])
                DropdownMenuItem(
                  value: item,
                  child: Text(item.languageCode == 'en' ? 'English' : 'हिन्दी'),
                ),
            ],
            onChanged: (value) {
              if (value != null) {
                ref.read(languageProvider.notifier).select(value);
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Compact selector for the gradient Welcome screen.
class OnboardingLanguageSelector extends ConsumerWidget {
  const OnboardingLanguageSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(languageProvider);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Icon(Icons.language_rounded, color: Colors.white, size: 20),
        const SizedBox(width: 8),
        Text(
          tr(context, 'Language'),
          style: const TextStyle(color: Colors.white),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<Locale>(
              value: locale,
              borderRadius: BorderRadius.circular(16),
              items: const [
                DropdownMenuItem(value: Locale('en'), child: Text('English')),
                DropdownMenuItem(value: Locale('hi'), child: Text('हिन्दी')),
              ],
              onChanged: (value) {
                if (value != null) {
                  ref.read(languageProvider.notifier).select(value);
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}
