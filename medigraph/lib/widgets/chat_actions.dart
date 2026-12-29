import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/language.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../data/workspace.dart';

/// Renders clickable Google Maps links and drafted appointment cards returned
/// by `/qa/ask`.
class ChatActionsView extends ConsumerWidget {
  const ChatActionsView({
    super.key,
    required this.profileId,
    required this.actions,
  });

  final String profileId;
  final List<Json> actions;

  Future<void> _openMaps(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        await Clipboard.setData(ClipboardData(text: url));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Link copied. Paste it in your browser.'),
            ),
          );
        }
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: url));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Link copied. Paste it in your browser.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (actions.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final action in actions)
          if (action['type'] == 'maps_link')
            _MapsLinkCard(
              action: action,
              onOpen: () => _openMaps(context, action['url'] as String? ?? ''),
            )
          else if (action['type'] == 'appointment')
            _AppointmentCard(
              profileId: profileId,
              action: action,
              onOpenMaps: () =>
                  _openMaps(context, action['maps_url'] as String? ?? ''),
            ),
      ],
    );
  }
}

class _MapsLinkCard extends StatelessWidget {
  const _MapsLinkCard({required this.action, required this.onOpen});

  final Json action;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final category = (action['category'] as String? ?? 'doctor').toLowerCase();
    final (icon, color) = switch (category) {
      'pharmacy' => (Icons.local_pharmacy_outlined, AppColors.teal),
      'lab' => (Icons.science_outlined, AppColors.violet),
      'hospital' => (Icons.local_hospital_outlined, AppColors.pink),
      _ => (Icons.medical_services_outlined, AppColors.violet),
    };
    final url = action['url'] as String? ?? '';
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceAlt : AppColors.background,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lilac,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: isDark ? 0.24 : 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  action['title'] as String? ?? 'Nearby care',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkInk : AppColors.ink,
                  ),
                ),
                Text(
                  action['subtitle'] as String? ?? 'Open in Google Maps',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.darkMuted : AppColors.navInactive,
                  ),
                ),
              ],
            ),
          ),
          if (url.isNotEmpty)
            FilledButton.tonalIcon(
              onPressed: onOpen,
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: Text(tr(context, 'Maps')),
            ),
        ],
      ),
    );
  }
}

class _AppointmentCard extends ConsumerStatefulWidget {
  const _AppointmentCard({
    required this.profileId,
    required this.action,
    required this.onOpenMaps,
  });

  final String profileId;
  final Json action;
  final VoidCallback onOpenMaps;

  @override
  ConsumerState<_AppointmentCard> createState() => _AppointmentCardState();
}

class _AppointmentCardState extends ConsumerState<_AppointmentCard> {
  bool _saving = false;
  bool _confirmed = false;

  Future<void> _confirm() async {
    setState(() => _saving = true);
    try {
      final title = widget.action['title'] as String? ?? 'Doctor appointment';
      final rawDate = widget.action['date'] as String? ?? '';
      final date =
          DateTime.tryParse(rawDate) ??
          DateTime.now().add(const Duration(days: 1));
      final description = widget.action['description'] as String? ?? '';

      final existing = ref.read(reminderStoreProvider).value ?? const <Reminder>[];
      final match = existing
          .where(
            (r) =>
                r.profileId == widget.profileId &&
                r.title.trim().toLowerCase() == title.trim().toLowerCase(),
          )
          .firstOrNull;
      final store = ref.read(reminderStoreProvider.notifier);
      if (match != null) {
        await store.confirm(match.id);
      } else {
        await store.saveFollowUp(
          widget.profileId,
          title,
          date,
          description,
          confirmed: true,
        );
      }
      if (!mounted) return;
      setState(() {
        _confirmed = true;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment reminder confirmed.')),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not confirm appointment.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final title = widget.action['title'] as String? ?? 'Doctor appointment';
    final date = widget.action['date'] as String? ?? '';
    final time = widget.action['time'] as String? ?? '';
    final mapsUrl = widget.action['maps_url'] as String? ?? '';
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceAlt : AppColors.background,
        borderRadius: BorderRadius.circular(AppRadii.input),
        border: Border.all(
          color: _confirmed
              ? AppColors.teal
              : (isDark ? AppColors.darkBorder : AppColors.violet),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                _confirmed
                    ? Icons.event_available_rounded
                    : Icons.calendar_today_outlined,
                color: _confirmed ? AppColors.teal : AppColors.violet,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkInk : AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          if (date.isNotEmpty || time.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              [if (date.isNotEmpty) date, if (time.isNotEmpty) time].join(' · '),
              style: TextStyle(
                fontSize: 13,
                color: isDark ? AppColors.darkMuted : AppColors.navInactive,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              FilledButton.icon(
                onPressed: _saving || _confirmed ? null : _confirm,
                icon: Icon(
                  _confirmed ? Icons.check_rounded : Icons.event_note_outlined,
                  size: 18,
                ),
                label: Text(
                  tr(
                    context,
                    _confirmed
                        ? 'Confirmed'
                        : _saving
                        ? 'Saving…'
                        : 'Confirm appointment',
                  ),
                ),
              ),
              if (mapsUrl.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: widget.onOpenMaps,
                  icon: const Icon(Icons.location_on_outlined, size: 18),
                  label: Text(tr(context, 'Open in Google Maps')),
                ),
              TextButton.icon(
                onPressed: () => context.push(AppRoutes.doctorVisit),
                icon: const Icon(Icons.description_outlined, size: 16),
                label: Text(tr(context, 'Visit summary')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
