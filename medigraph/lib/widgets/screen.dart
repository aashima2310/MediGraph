import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/routes.dart';
import '../core/theme.dart';
import '../core/language.dart';
import 'scaffold.dart';
import 'header_art.dart';
import 'bottom_nav.dart';

class LocalText extends StatelessWidget {
  const LocalText(this.text, {super.key, this.style});
  final String text;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) => Text(tr(context, text), style: style);
}

class ScreenFrame extends StatelessWidget {
  const ScreenFrame({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.icon = Icons.hub_outlined,
    this.art = HeaderArt.icon,
    this.back = false,
    this.trailing,
    this.showNavigation = true,
    this.footer,
    this.scrollController,
  });
  final String title;
  final String subtitle;
  final List<Widget> children;
  final IconData icon;
  final HeaderArt art;
  final bool back;
  final Widget? trailing;
  final bool showNavigation;
  final Widget? footer;
  final ScrollController? scrollController;
  @override
  Widget build(BuildContext context) {
    final content = SingleChildScrollView(
      controller: scrollController,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HeroHeader(
            title: title,
            subtitle: subtitle,
            icon: icon,
            art: art,
            trailing:
                trailing ??
                (back
                    ? IconButton(
                        tooltip: 'Back',
                        onPressed: () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.home);
                          }
                        },
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                        ),
                      )
                    : null),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.gap),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
    return AppScaffold(
      pageStyle: true,
      bottomNavigationBar: back && showNavigation
          ? const BottomNav.standalone()
          : null,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: footer == null
              ? content
              : Column(
                  children: [
                    Expanded(child: content),
                    footer!,
                  ],
                ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      tr(context, text),
      style: AppTextStyles.section.copyWith(
        color: isDark ? AppColors.darkInk : AppColors.ink,
      ),
    );
  }
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: isDark ? Border.all(color: AppColors.darkBorder) : null,
      ),
      child: child,
    );
  }
}

/// The raised surface used for Home's overlapping and summary cards.
class RaisedCard extends StatelessWidget {
  const RaisedCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.card),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: isDark ? Border.all(color: AppColors.darkBorder) : null,
        boxShadow: [
          BoxShadow(
            color: isDark
                ? const Color(0x45000000)
                : const Color(0x101B1440),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: child,
    );
  }
}
