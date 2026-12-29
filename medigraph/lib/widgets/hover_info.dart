import 'dart:async';

import 'package:flutter/material.dart';

import '../core/formatting.dart';
import '../core/theme.dart';
import '../data/models.dart';

/// Shows a polished floating info card on mouse hover (Web/Desktop)
/// and on long-press (Mobile/Touch).
class HoverInfo extends StatefulWidget {
  const HoverInfo({
    super.key,
    required this.child,
    required this.content,
    this.delay = const Duration(milliseconds: 120),
    this.maxWidth = 264,
    this.enabled = true,
  });

  final Widget child;
  final Widget content;
  final Duration delay;
  final double maxWidth;
  final bool enabled;

  @override
  State<HoverInfo> createState() => _HoverInfoState();
}

class _HoverInfoState extends State<HoverInfo> {
  final _link = LayerLink();
  OverlayEntry? _entry;
  Timer? _timer;
  bool _hovering = false;

  void _scheduleShow() {
    if (!widget.enabled || _entry != null) return;
    _timer?.cancel();
    _timer = Timer(widget.delay, _show);
  }

  void _show() {
    if (!mounted || !widget.enabled || _entry != null) return;
    final overlay = Overlay.maybeOf(context);
    final box = context.findRenderObject() as RenderBox?;
    if (overlay == null || box == null || !box.hasSize) return;

    final origin = box.localToGlobal(Offset.zero);
    final screen = MediaQuery.sizeOf(context);
    final showAbove = origin.dy > screen.height * 0.56;
    final targetAnchor = showAbove
        ? Alignment.topCenter
        : Alignment.bottomCenter;
    final followerAnchor = showAbove
        ? Alignment.bottomCenter
        : Alignment.topCenter;
    final verticalOffset = showAbove ? -10.0 : 10.0;

    // Keep tooltip horizontally inside viewport margins.
    final centerX = origin.dx + box.size.width / 2;
    final half = widget.maxWidth / 2;
    double horizontalShift = 0;
    if (centerX - half < 12) {
      horizontalShift = 12 - (centerX - half);
    } else if (centerX + half > screen.width - 12) {
      horizontalShift = (screen.width - 12) - (centerX + half);
    }

    _entry = OverlayEntry(
      builder: (_) => Positioned(
        width: widget.maxWidth,
        child: CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: targetAnchor,
          followerAnchor: followerAnchor,
          offset: Offset(horizontalShift, verticalOffset),
          child: IgnorePointer(
            child: Material(
              color: Colors.transparent,
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOutCubic,
                tween: Tween(begin: 0, end: 1),
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, (showAbove ? 6 : -6) * (1 - value)),
                    child: child,
                  ),
                ),
                child: widget.content,
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_entry!);
  }

  void _hide() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }

  @override
  void didUpdateWidget(covariant HoverInfo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _entry != null) {
      _hide();
    }
  }

  @override
  void dispose() {
    _hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CompositedTransformTarget(
    link: _link,
    child: MouseRegion(
      onEnter: (_) {
        _hovering = true;
        _scheduleShow();
      },
      onExit: (_) {
        _hovering = false;
        _hide();
      },
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onLongPressStart: widget.enabled ? (_) => _show() : null,
        onLongPressEnd: widget.enabled
            ? (_) {
                if (!_hovering) _hide();
              }
            : null,
        child: widget.child,
      ),
    ),
  );
}

/// Styled floating info card used inside [HoverInfo].
class HoverInfoPanel extends StatelessWidget {
  const HoverInfoPanel({
    super.key,
    required this.title,
    this.subtitle,
    this.badge,
    this.badgeColor = AppColors.violet,
    this.icon,
    this.rows = const [],
    this.footer,
  });

  final String title;
  final String? subtitle;
  final String? badge;
  final Color badgeColor;
  final IconData? icon;
  final List<(String label, String value)> rows;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ink = isDark ? AppColors.darkInk : AppColors.ink;
    final muted = isDark ? AppColors.darkMuted : AppColors.navInactive;
    final border = isDark ? AppColors.darkBorder : AppColors.lilac;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : AppColors.ink).withValues(
              alpha: isDark ? 0.45 : 0.14,
            ),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: badgeColor),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
              ),
              if (badge != null && badge!.isNotEmpty) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: isDark ? 0.22 : 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 12,
                color: muted,
                height: 1.3,
              ),
            ),
          ],
          if (rows.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$label: ',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: muted,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        value,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          if (footer != null && footer!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              footer!,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? const Color(0xFFB5A4FF) : AppColors.violet,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Builds a rich [HoverInfoPanel] describing a [MedicalFact].
class FactHoverDetails extends StatelessWidget {
  const FactHoverDetails({
    super.key,
    required this.fact,
    this.titleOverride,
    this.footer = 'Click to open source proof',
  });

  final MedicalFact fact;
  final String? titleOverride;
  final String? footer;

  @override
  Widget build(BuildContext context) {
    final statusColor = switch (fact.status) {
      'confirmed' => AppColors.teal,
      'needs_review' => AppColors.amber,
      _ => AppColors.violet,
    };
    final confidencePct = (fact.confidence.clamp(0.0, 1.0) * 100).round();
    final rows = <(String, String)>[
      if (fact.value.isNotEmpty)
        ('Value', '${fact.value} ${fact.unit}'.trim()),
      if (fact.refRange.isNotEmpty) ('Range', fact.refRange),
      ('Date', displayDate(fact.date)),
      ('Source', 'Page ${fact.page}'),
      if (fact.confidence > 0) ('Confidence', '$confidencePct%'),
    ];
    return HoverInfoPanel(
      title: titleOverride ?? fact.name,
      badge: fact.status.replaceAll('_', ' '),
      badgeColor: statusColor,
      icon: Icons.fact_check_outlined,
      rows: rows,
      footer: footer,
    );
  }
}
