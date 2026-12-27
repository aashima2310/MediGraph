import 'package:flutter/material.dart';

import '../core/language.dart';
import '../core/theme.dart';

class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    required this.color,
    this.size = 48,
    this.radius = AppRadii.iconTile,
    this.iconSize = 24,
    this.opacity = .14,
  });
  final IconData icon;
  final Color color;
  final double size;
  final double radius;
  final double iconSize;
  final double opacity;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: opacity),
      borderRadius: BorderRadius.circular(radius),
    ),
    child: Icon(icon, color: color, size: iconSize),
  );
}

class IconActionTile extends StatelessWidget {
  const IconActionTile({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: InkWell(
      borderRadius: BorderRadius.circular(AppRadii.input),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 2,
          vertical: AppSpacing.small,
        ),
        child: Column(
          children: [
            IconTile(
              icon: icon,
              color: color,
              size: 56,
              radius: 17,
              iconSize: 26,
            ),
            const SizedBox(height: 6),
            Text(
              tr(context, label),
              textAlign: TextAlign.center,
              style: AppTextStyles.actionTile,
            ),
          ],
        ),
      ),
    ),
  );
}
