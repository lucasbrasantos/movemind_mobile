import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_tokens.dart';
import '../../home/widgets/home_format.dart';

/// Rounded ticks in mL. The axis is labelled in litres.
class InsightsVolumeScale {
  factory InsightsVolumeScale(double maximum) {
    final step = _interval(maximum);
    return InsightsVolumeScale._(
      step,
      math.max(2, (maximum * 1.08 / step).ceil()),
    );
  }

  const InsightsVolumeScale._(this.interval, this.divisions);

  final double interval;
  final int divisions;
  double get ceiling => interval * divisions;
  double valueAt(int index) => interval * index;

  static double _interval(double maximum) {
    final raw = math.max(250, maximum * 1.08 / 5);
    final power = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    return [
      1,
      2,
      2.5,
      5,
      7.5,
      10,
    ].map((factor) => factor * power).firstWhere((step) => step >= raw);
  }
}

class InsightsLitresAxis extends StatelessWidget {
  const InsightsLitresAxis({
    required this.scale,
    required this.height,
    super.key,
  });
  final InsightsVolumeScale scale;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.labelSmall;
    return ExcludeSemantics(
      child: SizedBox(
        height: height,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = scale.divisions; i >= 0; i--)
              Text(HomeFormat.water(scale.valueAt(i)), style: style),
          ],
        ),
      ),
    );
  }
}

class InsightsChartScroll extends StatefulWidget {
  const InsightsChartScroll({
    required this.builder,
    required this.hint,
    this.initialOffset = 0,
    this.hintAbove = false,
    super.key,
  });
  final Widget Function(ScrollController) builder;
  final String hint;
  final double initialOffset;
  final bool hintAbove;

  @override
  State<InsightsChartScroll> createState() => _InsightsChartScrollState();
}

class _InsightsChartScrollState extends State<InsightsChartScroll> {
  late final _controller = ScrollController(
    initialScrollOffset: widget.initialOffset,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hint = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Icon(
            Icons.swipe_rounded,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(widget.hint, style: theme.textTheme.bodySmall)),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.hintAbove) hint,
        Scrollbar(
          controller: _controller,
          thumbVisibility: true,
          scrollbarOrientation: ScrollbarOrientation.bottom,
          child: SingleChildScrollView(
            controller: _controller,
            scrollDirection: Axis.horizontal,
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: widget.builder(_controller),
            ),
          ),
        ),
        if (!widget.hintAbove) hint,
      ],
    );
  }
}
