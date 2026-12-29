import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models.dart';
import 'hover_info.dart';

/// A horizontally scrollable comparison with a zero baseline and hover details.
class ResultBars extends StatelessWidget {
  const ResultBars({
    super.key,
    required this.values,
    required this.labels,
    this.referenceLower,
    this.facts,
    this.onTapBar,
  });
  final List<double> values;
  final List<String> labels;
  final double? referenceLower;
  final List<MedicalFact>? facts;
  final ValueChanged<MedicalFact>? onTapBar;

  @override
  Widget build(BuildContext context) {
    final maximum =
        math.max(
          math.max(values.reduce(math.max), referenceLower ?? 1.0),
          1.0,
        ) *
        1.15;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.max(constraints.maxWidth, values.length * 76.0);
        final slot = width / values.length;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            child: Column(
              children: [
                Row(
                  children: [
                    for (final value in values)
                      SizedBox(
                        width: slot,
                        child: Text(
                          value.toString(),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.cardTitle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 132,
                  child: Stack(
                    children: [
                      if (referenceLower != null && referenceLower! >= 0)
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 132 * referenceLower! / maximum,
                          child: const Divider(
                            height: 1,
                            color: AppColors.navInactive,
                          ),
                        ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < values.length; i++)
                            SizedBox(
                              width: slot,
                              height: 132,
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: _ResultBarItem(
                                  width: math.min(42, slot * .62),
                                  height: 132 * values[i] / maximum,
                                  color: i.isEven
                                      ? AppColors.violet
                                      : AppColors.pink,
                                  value: values[i],
                                  label: labels[i],
                                  fact: facts != null && i < facts!.length
                                      ? facts![i]
                                      : null,
                                  onTap: onTapBar,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final label in labels)
                      SizedBox(
                        width: slot,
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: AppTextStyles.cardSubtitle,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ResultBarItem extends StatefulWidget {
  const _ResultBarItem({
    required this.width,
    required this.height,
    required this.color,
    required this.value,
    required this.label,
    this.fact,
    this.onTap,
  });

  final double width;
  final double height;
  final Color color;
  final double value;
  final String label;
  final MedicalFact? fact;
  final ValueChanged<MedicalFact>? onTap;

  @override
  State<_ResultBarItem> createState() => _ResultBarItemState();
}

class _ResultBarItemState extends State<_ResultBarItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bar = AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: _hovered ? widget.color : widget.color.withValues(alpha: 0.88),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
        boxShadow: _hovered
            ? [
                BoxShadow(
                  color: widget.color.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : const [],
      ),
    );

    final tooltipContent = widget.fact != null
        ? FactHoverDetails(
            fact: widget.fact!,
            footer: widget.onTap != null ? 'Click bar to open source' : null,
          )
        : HoverInfoPanel(
            title: '${widget.value}',
            subtitle: widget.label,
            icon: Icons.bar_chart_rounded,
          );

    return HoverInfo(
      content: tooltipContent,
      child: MouseRegion(
        cursor: widget.fact != null && widget.onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.fact != null && widget.onTap != null
              ? () => widget.onTap!(widget.fact!)
              : null,
          child: bar,
        ),
      ),
    );
  }
}
