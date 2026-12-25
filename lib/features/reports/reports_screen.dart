import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/matrix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/crt_frame.dart';
import '../../data/store/lifehub_store.dart';

/// [07] REPORTS & ANALYTICS — Custom CRT Phosphor Matrix Charts:
/// Monthly Spending Breakdown, 6-Month Income vs Expenses & Savings Trends,
/// Goal Completion Rate & Productivity Metrics.
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key, required this.store});

  final LifeHubStore store;

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    final now = DateTime.now();

    // Build 6-month trend points
    final trendPoints = <_MonthTrend>[];
    for (int i = 5; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      final inc = store.monthlyIncome(d.year, d.month);
      final exp = store.monthlyExpenses(d.year, d.month);
      trendPoints.add(
        _MonthTrend(
          label: HubFormat.monthLabel(d).split(' ').last,
          income: inc,
          expenses: exp,
        ),
      );
    }

    // Current month category spending
    final catMap = store.monthlySpendByCategory(now.year, now.month);
    final totalExp = catMap.values.fold<double>(0.0, (a, b) => a + b);
    final sortedCats = catMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Goal completion metrics
    final totalTarget =
        store.goals.fold<double>(0.0, (s, g) => s + g.targetPrice);
    final totalSaved =
        store.goals.fold<double>(0.0, (s, g) => s + g.savedAmount);
    final overallGoalRatio =
        totalTarget <= 0 ? 0.0 : (totalSaved / totalTarget).clamp(0.0, 1.0);
    final completedGoals = store.goals.where((g) => g.isCompleted).length;

    // Task & Diary stats
    final totalTasks = store.tasks.length;
    final doneTasks = store.tasks.where((t) => t.isCompleted).length;
    final taskRate = totalTasks == 0 ? 0.0 : doneTasks / totalTasks;
    final totalNotes = store.notes.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      children: <Widget>[
        // 6-Month CRT Bar & Savings Trend Chart
        CrtFrame(
          title: '6-MONTH INCOME vs EXPENSE & SAVINGS TREND',
          invertedHeader: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                height: 185,
                width: double.infinity,
                child: CustomPaint(
                  painter: _CrtTrendChartPainter(
                    points: trendPoints,
                    mx: mx,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  _legendDot(context, 'INCOME', mx.primary),
                  _legendDot(context, 'EXPENSE', mx.warning),
                  _legendDot(context, 'NET SAVINGS', mx.info),
                ],
              ),
              const SizedBox(height: 10),
              // Exact aligned numeric table
              Container(
                padding: const EdgeInsets.all(8),
                color: mx.canvas,
                child: Column(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        SizedBox(
                          width: 44,
                          child: Text(
                            'MTH',
                            style: MatrixTypography.mono(
                              size: 9.5,
                              color: mx.textMuted,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'INCOME',
                            textAlign: TextAlign.right,
                            style: MatrixTypography.mono(
                              size: 9.5,
                              color: mx.textMuted,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'SPENT',
                            textAlign: TextAlign.right,
                            style: MatrixTypography.mono(
                              size: 9.5,
                              color: mx.textMuted,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'SAVED',
                            textAlign: TextAlign.right,
                            style: MatrixTypography.mono(
                              size: 9.5,
                              color: mx.textMuted,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Divider(color: mx.border, height: 8),
                    ...trendPoints.reversed.take(4).map((p) {
                      final net = p.income - p.expenses;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: <Widget>[
                            SizedBox(
                              width: 44,
                              child: Text(
                                p.label,
                                style: MatrixTypography.mono(
                                  size: 10.5,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                HubFormat.php(p.income),
                                textAlign: TextAlign.right,
                                style: MatrixTypography.mono(
                                  size: 10.5,
                                  color: mx.primaryBright,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                HubFormat.php(p.expenses),
                                textAlign: TextAlign.right,
                                style: MatrixTypography.mono(
                                  size: 10.5,
                                  color: mx.warning,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                HubFormat.php(net, showSign: true),
                                textAlign: TextAlign.right,
                                style: MatrixTypography.mono(
                                  size: 10.5,
                                  weight: FontWeight.w700,
                                  color: net >= 0 ? mx.info : mx.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Monthly Spending Breakdown
        CrtFrame(
          title: 'SPENDING BREAKDOWN // ${HubFormat.monthLabel(now)}',
          child: sortedCats.isEmpty
              ? Text(
                  '> NO EXPENSES LOGGED THIS MONTH.',
                  style: MatrixTypography.mono(size: 11, color: mx.textMuted),
                )
              : Column(
                  children: sortedCats.map((entry) {
                    final share = totalExp <= 0 ? 0.0 : entry.value / totalExp;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(
                                entry.key,
                                style: MatrixTypography.mono(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: mx.primaryBright,
                                ),
                              ),
                              Text(
                                '${HubFormat.php(entry.value)}  (${(share * 100).round()}%)',
                                style: MatrixTypography.mono(size: 11),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            HubFormat.asciiBar(share, length: 24, showPercent: false),
                            style: MatrixTypography.mono(
                              size: 10,
                              color: mx.primary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 14),

        // Goal Completion Overview
        CrtFrame(
          title: 'GOAL COMPLETION ANALYTICS',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'TOTAL FUNDED: ${HubFormat.php(totalSaved)}',
                    style: MatrixTypography.mono(
                      size: 11.5,
                      weight: FontWeight.w800,
                      color: mx.primaryBright,
                    ),
                  ),
                  Text(
                    'DONE: $completedGoals / ${store.goals.length}',
                    style: MatrixTypography.mono(size: 11, color: mx.info),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'OVERALL: ${HubFormat.asciiBar(overallGoalRatio, length: 18)}',
                style: MatrixTypography.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: mx.primary,
                ),
              ),
              if (store.goals.isNotEmpty) ...<Widget>[
                Divider(color: mx.border, height: 16),
                ...store.goals.map(
                  (g) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            g.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: MatrixTypography.mono(size: 11),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          HubFormat.asciiBar(g.progress, length: 10),
                          style: MatrixTypography.mono(
                            size: 10.5,
                            color: g.isCompleted ? mx.info : mx.primaryBright,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Productivity & Diary Summary
        CrtFrame(
          title: 'PRODUCTIVITY & DIARY TELEMETRY',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'PLANNER COMPLETION: $doneTasks / $totalTasks  ${HubFormat.asciiBar(taskRate, length: 10)}',
                style: MatrixTypography.mono(size: 11, color: mx.primaryBright),
              ),
              const SizedBox(height: 6),
              Text(
                'NOTEBOOKS: ${store.notebooks.length}  |  DIARY & NOTES: $totalNotes LOGS',
                style: MatrixTypography.mono(size: 11, color: mx.textSecondary),
              ),
              const SizedBox(height: 4),
              ...store.notebooks.map((nb) {
                final streak = store.notebookStreakDays(nb.id, now);
                final activeDays = store.notebookActivityHeatmap(nb.id).length;
                return Text(
                  '  > [${nb.code}] STREAK: ${streak}D  |  ACTIVE DAYS: $activeDays',
                  style: MatrixTypography.mono(size: 10.5, color: mx.info),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _legendDot(BuildContext context, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(width: 9, height: 9, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: MatrixTypography.mono(size: 9.5, color: color, weight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _MonthTrend {
  const _MonthTrend({
    required this.label,
    required this.income,
    required this.expenses,
  });

  final String label;
  final double income;
  final double expenses;
}

class _CrtTrendChartPainter extends CustomPainter {
  const _CrtTrendChartPainter({
    required this.points,
    required this.mx,
  });

  final List<_MonthTrend> points;
  final MatrixPalette mx;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = mx.canvas;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final gridPaint = Paint()
      ..color = mx.border.withValues(alpha: 0.5)
      ..strokeWidth = 0.8;

    const topPad = 14.0;
    const bottomPad = 24.0;
    const leftPad = 8.0;
    const rightPad = 8.0;
    final chartH = size.height - topPad - bottomPad;
    final chartW = size.width - leftPad - rightPad;

    // Horizontal CRT gridlines
    for (int i = 0; i <= 4; i++) {
      final y = topPad + (chartH / 4) * i;
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - rightPad, y), gridPaint);
    }

    if (points.isEmpty) return;

    double maxVal = 10000;
    for (final p in points) {
      maxVal = math.max(maxVal, math.max(p.income, p.expenses));
    }

    final slotW = chartW / points.length;
    final barW = math.max(6.0, slotW * 0.28);

    final incPaint = Paint()..color = mx.primary;
    final expPaint = Paint()..color = mx.warning;
    final netLinePaint = Paint()
      ..color = mx.info
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final netPath = Path();

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final cx = leftPad + slotW * (i + 0.5);

      final incH = (p.income / maxVal) * chartH;
      final expH = (p.expenses / maxVal) * chartH;
      final baseY = topPad + chartH;

      // Income bar
      canvas.drawRect(
        Rect.fromLTWH(cx - barW - 1.5, baseY - incH, barW, incH),
        incPaint,
      );
      // Expense bar
      canvas.drawRect(
        Rect.fromLTWH(cx + 1.5, baseY - expH, barW, expH),
        expPaint,
      );

      // Net savings oscilloscope line point
      final net = math.max(0.0, p.income - p.expenses);
      final netY = baseY - (net / maxVal) * chartH;
      if (i == 0) {
        netPath.moveTo(cx, netY);
      } else {
        netPath.lineTo(cx, netY);
      }
      canvas.drawCircle(Offset(cx, netY), 3.0, Paint()..color = mx.info);

      // Month label
      final tp = TextPainter(
        text: TextSpan(
          text: p.label,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            color: mx.textSecondary,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, baseY + 6));
    }

    canvas.drawPath(netPath, netLinePaint);
  }

  @override
  bool shouldRepaint(covariant _CrtTrendChartPainter oldDelegate) => true;
}
