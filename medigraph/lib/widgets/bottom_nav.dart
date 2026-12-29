import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/language.dart';
import '../core/routes.dart';
import '../core/theme.dart';
import 'motion.dart';

class BottomNav extends StatelessWidget {
  const BottomNav({super.key, required this.navigationShell})
    : selectedIndex = null;
  const BottomNav.standalone({super.key, this.selectedIndex = -1})
    : navigationShell = null;

  final StatefulNavigationShell? navigationShell;
  final int? selectedIndex;
  static const _labels = ['Home', 'Timeline', 'Ask', 'Tasks', 'Family'];
  static const _icons = [
    Icons.home_rounded,
    Icons.timeline_rounded,
    Icons.mic_rounded,
    Icons.checklist_rounded,
    Icons.people_alt_rounded,
  ];
  static const _routes = [
    AppRoutes.home,
    AppRoutes.timeline,
    AppRoutes.ask,
    AppRoutes.tasks,
    AppRoutes.family,
  ];

  int get _current => navigationShell?.currentIndex ?? selectedIndex ?? -1;

  void _select(BuildContext context, int index) {
    final shell = navigationShell;
    if (shell != null) {
      shell.goBranch(index, initialLocation: index == shell.currentIndex);
    } else {
      context.go(_routes[index]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeBg = isDark ? AppColors.darkSurfaceAlt : AppColors.navActive;
    final activeFg = isDark ? const Color(0xFFB5A4FF) : AppColors.violet;
    final inactiveFg = isDark ? AppColors.darkMuted : AppColors.navInactive;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 616),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(AppRadii.nav),
              border: isDark ? Border.all(color: AppColors.darkBorder) : null,
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? const Color(0x55000000)
                      : const Color(0x161B1440),
                  blurRadius: 16,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < _labels.length; i++)
                    Expanded(
                      child: Semantics(
                        selected: i == _current,
                        button: true,
                        label: tr(context, _labels[i]),
                        child: ExcludeSemantics(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => _select(context, i),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (i == 2)
                                  MotionLoop(
                                    duration: AppMotion.mic,
                                    builder: (context, progress) => Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: AppColors.pink,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.pink.withValues(
                                              alpha:
                                                  .18 +
                                                  .15 *
                                                      (1 -
                                                          (progress * 2 - 1)
                                                              .abs()),
                                            ),
                                            blurRadius:
                                                8 +
                                                5 *
                                                    (1 -
                                                        (progress * 2 - 1)
                                                            .abs()),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.mic_rounded,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    height: 34,
                                    width: 42,
                                    decoration: BoxDecoration(
                                      color: i == _current
                                          ? activeBg
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      _icons[i],
                                      size: 22,
                                      color: i == _current
                                          ? activeFg
                                          : inactiveFg,
                                    ),
                                  ),
                                const SizedBox(height: 3),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    tr(context, _labels[i]),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: i == _current
                                          ? activeFg
                                          : inactiveFg,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
