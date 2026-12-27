import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// A horizontally scrollable comparison with a zero baseline.
class ResultBars extends StatelessWidget {
  const ResultBars({
    super.key,
    required this.values,
    required this.labels,
    this.referenceLower,
  });
  final List<double> values;
  final List<String> labels;
  final double? referenceLower;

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
                                child: SizedBox(
                                  width: math.min(42, slot * .62),
                                  height: 132 * values[i] / maximum,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: i.isEven
                                          ? AppColors.violet
                                          : AppColors.pink,
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(8),
                                      ),
                                    ),
                                  ),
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
