import 'package:flutter/material.dart';

import '../models/interview_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';
import 'app_pressable.dart';

/// One measure: its name, its value out of 100 with a bar, and a line that explains it. With [onPressed] the row
/// leads to the detail of the measure and also says the value in a word.
class MetricRow extends StatelessWidget {
  final String name;

  /// Null when the measure is missing: the row says so and has no bar.
  final double? value;
  final String? description;
  final VoidCallback? onPressed;

  const MetricRow(this.name, this.value, {super.key, this.description, this.onPressed});

  @override
  Widget build(BuildContext context) {
    if (onPressed == null) return MergeSemantics(child: _buildContent(context, false));
    return AppPressable(
      onPressed: onPressed,
      pressedScale: 1,
      radius: BorderRadius.circular(kRadiusSm),
      builder: (context, states) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kTapTarget),
        child: _buildContent(context, states.contains(WidgetState.hovered)),
      ),
    );
  }

  Widget _buildContent(BuildContext context, bool hovered) {
    final c = context.colors;
    final score = value;
    final quiet = appText(14, 500, color: c.textSecondary);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  name,
                  textAlign: TextAlign.start,
                  style: appText(16, 600, height: 1.55, color: c.textPrimary).copyWith(
                    decoration: hovered ? TextDecoration.underline : TextDecoration.none,
                    decorationColor: c.textPrimary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: kS16),
            if (score == null)
              Text('Sense dades', style: quiet)
            else ...[
              if (onPressed != null) ...[
                Text(scoreLabel(score).toLowerCase(), style: quiet),
                const SizedBox(width: 10),
              ],
              Text(
                '${score.round()}',
                style: appText(16, 500, color: c.textPrimary)
                    .copyWith(fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()]),
              ),
            ],
          ],
        ),
        if (score != null) ...[
          const SizedBox(height: kS8),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 4,
              backgroundColor: c.track,
              color: c.mark,
              borderRadius: BorderRadius.circular(kRadius4),
            ),
          ),
        ],
        if (description != null) ...[
          const SizedBox(height: kS8),
          Text(description!, textAlign: TextAlign.start, style: appText(14, 500, height: 1.4, color: c.textSecondary)),
        ],
      ],
    );
  }
}
