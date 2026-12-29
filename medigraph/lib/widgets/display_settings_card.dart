import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/display_preferences.dart';
import '../core/language.dart';
import '../core/theme.dart';
import 'screen.dart';

/// Accessibility & readability controls tailored for seniors and low-vision users.
class DisplaySettingsCard extends ConsumerWidget {
  const DisplaySettingsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(displayPreferencesProvider);
    final controller = ref.read(displayPreferencesProvider.notifier);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = isDark ? AppColors.darkInk : AppColors.ink;
    final muted = isDark ? AppColors.darkMuted : AppColors.navInactive;
    final previewBg = isDark
        ? (prefs.highContrast ? AppColors.darkBackground : AppColors.darkSurfaceAlt)
        : (prefs.highContrast ? Colors.white : AppColors.background);

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.violet.withValues(alpha: isDark ? 0.25 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.text_fields_rounded,
                  color: isDark ? const Color(0xFFB5A4FF) : AppColors.violet,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr(context, 'Text & readability'),
                      style: AppTextStyles.cardTitle.copyWith(color: ink),
                    ),
                    Text(
                      tr(context, 'Make reports and buttons easier to read'),
                      style: AppTextStyles.cardSubtitle.copyWith(color: muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // 1-tap Senior-Friendly preset.
          Container(
            decoration: BoxDecoration(
              color: prefs.isSeniorMode
                  ? AppColors.teal.withValues(alpha: isDark ? 0.22 : 0.12)
                  : previewBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: prefs.isSeniorMode
                    ? AppColors.teal
                    : (isDark ? AppColors.darkBorder : AppColors.lilac),
                width: prefs.isSeniorMode ? 1.8 : 1,
              ),
            ),
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 2,
              ),
              title: Text(
                tr(context, 'Senior-Friendly Mode'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                tr(
                  context,
                  'Extra large text, bold letters, and stronger contrast',
                ),
              ),
              value: prefs.isSeniorMode,
              onChanged: controller.setSeniorMode,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            tr(context, 'Text size'),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in TextSizeOption.values)
                ChoiceChip(
                  label: Text(
                    '${switch (option) {
                      TextSizeOption.normal => 'A',
                      TextSizeOption.large => 'A+',
                      TextSizeOption.extraLarge => 'A++',
                    }} · ${tr(context, option.label)}',
                  ),
                  selected: prefs.textSize == option,
                  onSelected: (_) => controller.setTextSize(option),
                ),
            ],
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr(context, 'Dark mode')),
            subtitle: Text(
              tr(context, 'Easier on the eyes in low light'),
            ),
            secondary: Icon(
              prefs.darkMode
                  ? Icons.dark_mode_rounded
                  : Icons.light_mode_outlined,
            ),
            value: prefs.darkMode,
            onChanged: controller.setDarkMode,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr(context, 'Bold text')),
            subtitle: Text(
              tr(context, 'Thicker letters for easier scanning'),
            ),
            value: prefs.boldText,
            onChanged: controller.setBoldText,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr(context, 'High contrast')),
            subtitle: Text(
              tr(context, 'Darker text and clearer card borders'),
            ),
            value: prefs.highContrast,
            onChanged: controller.setHighContrast,
          ),
          const SizedBox(height: 8),
          // Live readability preview.
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: previewBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: prefs.highContrast
                    ? (isDark ? const Color(0xFF9B87FF) : AppColors.violet)
                    : (isDark ? AppColors.darkBorder : AppColors.lilac),
                width: prefs.highContrast ? 1.8 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr(context, 'Preview'),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? const Color(0xFFB5A4FF)
                        : (prefs.highContrast
                              ? const Color(0xFF3B1FC4)
                              : AppColors.violet),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hemoglobin: 13.4 g/dL',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: prefs.boldText
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: ink,
                  ),
                ),
                Text(
                  'Reference range: 12.0 – 15.5 g/dL · Page 1',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: prefs.boldText
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: muted,
                  ),
                ),
              ],
            ),
          ),
          if (prefs.textSize != TextSizeOption.normal ||
              prefs.boldText ||
              prefs.highContrast ||
              prefs.darkMode) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: controller.reset,
                child: Text(tr(context, 'Reset to standard')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Opens the readability controls inside a quick modal bottom sheet.
Future<void> showDisplaySettingsSheet(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => SafeArea(
        child: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.lilac,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const DisplaySettingsCard(),
              ],
            ),
          ),
        ),
      ),
    );
