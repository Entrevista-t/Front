import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/interview_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text.dart';

typedef ScorePoint = ({InterviewSession session, double score});

/// The chronological series of analysed sessions, labelled in full for assistive technology.
class ScoreChart extends StatelessWidget {
  final List<ScorePoint> points;
  final double height;

  const ScoreChart({super.key, required this.points, required this.height})
      : assert(points.length > 0);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final first = shortDate(points.first.session.date);
    final last = shortDate(points.last.session.date);
    final score = points.last.score;
    final axis = appText(13, 500, height: 1, color: c.textSecondary);
    final label = appText(15, 600, height: 1, color: c.textPrimary);
    final scale = MediaQuery.textScalerOf(context);
    // The margins of the design: the scale left of the lines, and the points 8 px inside them.
    final left = scale.scale(28);
    final right = scale.scale(30);
    final top = scale.scale(14);
    final bottom = scale.scale(26);
    final plotHeight = height - top - bottom;
    final single = points.length == 1;
    return Semantics(
      image: true,
      excludeSemantics: true,
      label: 'Puntuació global de les sessions amb informe: '
          '${points.map((point) => '${shortDate(point.session.date)} ${point.score.round()}').join(', ')}',
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (_, constraints) {
            final startX = left + kS8;
            final endX = constraints.maxWidth - right;
            final middleX = (startX + endX) / 2;
            final dateWidth = scale.scale(60);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (final value in [0, 50, 100])
                  Positioned(
                    left: left,
                    right: 0,
                    top: top + plotHeight * (1 - value / 100) - .5,
                    height: 1,
                    child: ColoredBox(color: c.borderSubtle),
                  ),
                Positioned.fill(
                  left: left + kS8,
                  right: right,
                  top: top,
                  bottom: bottom,
                  child: _buildPlot(context, single),
                ),
                for (final value in [0, 50, 100])
                  Positioned(
                    right: constraints.maxWidth - left + kS6,
                    top:
                        top + plotHeight * (1 - value / 100) - scale.scale(6.5),
                    child: Text('$value', style: axis),
                  ),
                Positioned(
                  left: (single ? middleX : startX) - dateWidth / 2,
                  bottom: 0,
                  width: dateWidth,
                  child: Text(first, textAlign: TextAlign.center, style: axis),
                ),
                if (!single)
                  Positioned(
                    left: endX - dateWidth / 2,
                    bottom: 0,
                    width: dateWidth,
                    child: Text(last, textAlign: TextAlign.center, style: axis),
                  ),
                Positioned(
                  left: (single ? middleX : endX) - dateWidth / 2,
                  top: top + plotHeight * (1 - score / 100) - scale.scale(26),
                  width: dateWidth,
                  child: IgnorePointer(
                      child: Text('${score.round()}', textAlign: TextAlign.center, style: label)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPlot(BuildContext context, bool single) {
    final c = context.colors;
    return LineChart(
      LineChartData(
        minX: 0,
        maxX: single ? 1 : (points.length - 1).toDouble(),
        minY: 0,
        maxY: 100,
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
        gridData: const FlGridData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (final (i, point) in points.indexed)
                FlSpot(single ? .5 : i.toDouble(), point.score)
            ],
            color: c.mark,
            barWidth: 2,
            dotData: FlDotData(
                getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                    radius: 4.5, color: c.mark, strokeWidth: 0)),
          ),
        ],
        lineTouchData: LineTouchData(
          touchSpotThreshold: 26,
          getTouchedSpotIndicator: (_, indices) =>
              [for (final _ in indices) null],
          touchTooltipData: LineTouchTooltipData(
            tooltipRoundedRadius: kRadiusSm,
            tooltipPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: kS6),
            maxContentWidth: 160,
            fitInsideHorizontally: true,
            fitInsideVertically: true,
            getTooltipColor: (_) => c.textPrimary,
            getTooltipItems: (spots) => [
              for (final spot in spots)
                LineTooltipItem(
                  '${points[spot.spotIndex].session.categoryName ?? 'Entrevista'}, '
                  '${shortDate(points[spot.spotIndex].session.date)}: ${spot.y.round()}',
                  appText(13, 500, color: c.bgBase),
                ),
            ],
          ),
        ),
      ),
      duration: Duration.zero,
    );
  }
}
