import 'package:flutter/material.dart';

import '../../core/theme/matrix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/ascii_skeleton.dart';
import '../../core/widgets/crt_frame.dart';
import '../../data/models/lifehub_models.dart';
import '../../data/store/lifehub_store.dart';

/// [01] DASHBOARD — Today's tasks, upcoming deadlines, available PHP budget,
/// Goal Planner cutout spotlight & quick terminal commands.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.store,
    required this.onNavigateTab,
    required this.onOpenCashSubTab,
    required this.onOpenSettings,
  });

  final LifeHubStore store;
  final ValueChanged<int> onNavigateTab;
  final ValueChanged<int> onOpenCashSubTab; // 0=Budget, 1=Bills, 2=Reports
  final VoidCallback onOpenSettings;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _refreshing = false;

  Future<void> _handleRefresh() async {
    setState(() => _refreshing = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (mounted) setState(() => _refreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_refreshing) {
      return const AsciiPageSkeleton(moduleName: 'SYNCING DASHBOARD FEED');
    }

    final mx = context.mx;
    final store = widget.store;
    final now = DateTime.now();
    final use24h = store.settings.use24HourTime;

    final todayTasks = store.tasksForDay(now);
    final completedToday = todayTasks.where((t) => t.isCompleted).length;

    final monthIncome = store.monthlyIncome(now.year, now.month);
    final monthExpenses = store.monthlyExpenses(now.year, now.month);
    final budgetCap = store.settings.plannedMonthlyBudget;
    final remainingBudget = budgetCap - monthExpenses;
    final budgetRatio = budgetCap <= 0 ? 0.0 : (monthExpenses / budgetCap);

    // Combine upcoming deadlines: pending tasks (next 14d), bills (next 14d), goals
    final deadlines = <_DeadlineEntry>[];
    final todayStart = DateTime(now.year, now.month, now.day);
    for (final b in store.bills) {
      final diff = b.dueDate.difference(todayStart).inDays;
      if (diff <= 14) {
        deadlines.add(
          _DeadlineEntry(
            date: b.dueDate,
            type: 'BILL',
            title: '${b.name} (${HubFormat.php(b.amount)})',
            urgent: diff <= b.reminderDaysBefore,
            onTap: () => widget.onOpenCashSubTab(1),
          ),
        );
      }
    }
    for (final t in store.tasks.where((t) => !t.isCompleted)) {
      final tDay = DateTime(t.date.year, t.date.month, t.date.day);
      final diff = tDay.difference(todayStart).inDays;
      if (diff >= 0 && diff <= 10) {
        deadlines.add(
          _DeadlineEntry(
            date: t.scheduledDateTime,
            type: 'TASK',
            title: t.title,
            urgent: t.priority == TaskPriority.high || diff == 0,
            onTap: () => widget.onNavigateTab(1),
          ),
        );
      }
    }
    for (final g in store.goals.where((g) => !g.isCompleted)) {
      deadlines.add(
        _DeadlineEntry(
          date: g.targetDate,
          type: 'GOAL',
          title: '${g.name} (${HubFormat.php(g.remainingAmount)} left)',
          urgent: false,
          onTap: () => widget.onNavigateTab(4),
        ),
      );
    }
    deadlines.sort((a, b) => a.date.compareTo(b.date));

    final spotlightGoal = store.goals.isNotEmpty ? store.goals.first : null;
    final availablePerPayday = store.availableSavingsPerPayday;

    return RefreshIndicator(
      color: mx.primary,
      backgroundColor: mx.surface,
      onRefresh: _handleRefresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
        children: <Widget>[
          // Top compact stats row
          Row(
            children: <Widget>[
              Expanded(
                child: CrtFrame(
                  title: 'AVAILABLE BUDGET',
                  invertedHeader: true,
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        HubFormat.php(remainingBudget),
                        style: MatrixTypography.mono(
                          size: 18,
                          weight: FontWeight.w800,
                          color: remainingBudget < 0 ? mx.danger : mx.primaryBright,
                          glow: mx.isDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'SPENT ${HubFormat.php(monthExpenses)} / ${HubFormat.php(budgetCap)}',
                        style: MatrixTypography.mono(
                          size: 9.5,
                          color: mx.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        HubFormat.asciiBar(budgetRatio, length: 10),
                        style: MatrixTypography.mono(
                          size: 10,
                          color: budgetRatio > 1.0 ? mx.danger : mx.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: CrtFrame(
                  title: 'MONTHLY FLOW',
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _kvLine(context, 'IN :', HubFormat.php(monthIncome), mx.primaryBright),
                      const SizedBox(height: 3),
                      _kvLine(context, 'OUT:', HubFormat.php(monthExpenses), mx.warning),
                      const SizedBox(height: 3),
                      _kvLine(
                        context,
                        'NET:',
                        HubFormat.php(monthIncome - monthExpenses, showSign: true),
                        (monthIncome - monthExpenses) >= 0 ? mx.info : mx.danger,
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        onTap: () => widget.onOpenCashSubTab(0),
                        child: Text(
                          '> OPEN PHP LEDGER',
                          style: MatrixTypography.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: mx.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Quick command dock
          Row(
            children: <Widget>[
              Expanded(
                child: CrtButton(
                  label: 'PLANNER',
                  icon: Icons.grid_on,
                  compact: true,
                  onTap: () => widget.onNavigateTab(1),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: CrtButton(
                  label: 'DIARY',
                  icon: Icons.menu_book_outlined,
                  compact: true,
                  onTap: () => widget.onNavigateTab(2),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: CrtButton(
                  label: 'BILLS',
                  icon: Icons.receipt_long_outlined,
                  compact: true,
                  onTap: () => widget.onOpenCashSubTab(1),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: CrtButton(
                  label: 'REPORTS',
                  icon: Icons.show_chart,
                  compact: true,
                  onTap: () => widget.onOpenCashSubTab(2),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Goal Planner Cutout Spotlight (Favorite Feature!)
          CrtSectionHeader(
            title: 'GOAL PLANNER SPOTLIGHT',
            actionLabel: 'ALL GOALS',
            onAction: () => widget.onNavigateTab(4),
          ),
          if (spotlightGoal != null)
            _GoalSpotlightCard(
              goal: spotlightGoal,
              paydayFrequency: store.settings.paydayFrequency,
              availablePerPayday: availablePerPayday,
              now: now,
              onOpenGoals: () => widget.onNavigateTab(4),
            )
          else
            CrtFrame(
              title: 'NO ACTIVE GOALS',
              child: CrtButton(
                label: '+ CREATE FIRST GOAL PLANNER',
                filled: true,
                expanded: true,
                onTap: () => widget.onNavigateTab(4),
              ),
            ),
          const SizedBox(height: 14),

          // Today's Tasks (Strictly aligned times!)
          CrtSectionHeader(
            title: "TODAY'S TASKS ($completedToday/${todayTasks.length})",
            actionLabel: 'OPEN PLANNER',
            onAction: () => widget.onNavigateTab(1),
          ),
          CrtFrame(
            title: 'DATE: ${HubFormat.dateIso(now)} (${HubFormat.weekdayShort(now)})',
            trailing: Text(
              HubFormat.asciiBar(
                todayTasks.isEmpty ? 0 : completedToday / todayTasks.length,
                length: 8,
              ),
              style: MatrixTypography.mono(size: 10, color: mx.primary),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: todayTasks.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      '> NO TASKS SCHEDULED FOR TODAY.',
                      style: MatrixTypography.mono(size: 11.5, color: mx.textMuted),
                    ),
                  )
                : Column(
                    children: todayTasks.map((task) {
                      final priColor = switch (task.priority) {
                        TaskPriority.high => mx.danger,
                        TaskPriority.medium => mx.warning,
                        TaskPriority.low => mx.info,
                      };
                      return InkWell(
                        onTap: () => store.toggleTaskComplete(task.id),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 7,
                            horizontal: 4,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: mx.border.withValues(alpha: 0.45),
                              ),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Text(
                                task.isCompleted ? '[X]' : '[ ]',
                                style: MatrixTypography.mono(
                                  size: 12,
                                  weight: FontWeight.w800,
                                  color: task.isCompleted
                                      ? mx.primary
                                      : mx.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Strictly fixed-width aligned time column!
                              Text(
                                HubFormat.hmAligned(
                                  task.hour,
                                  task.minute,
                                  use24h: use24h,
                                ),
                                style: MatrixTypography.mono(
                                  size: 11.5,
                                  weight: FontWeight.w700,
                                  color: mx.primaryBright,
                                ),
                              ),
                              const SizedBox(width: 8),
                              CrtTag(
                                label: task.priority.shortTag,
                                color: priColor,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  task.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: MatrixTypography.mono(
                                    size: 12,
                                    color: task.isCompleted
                                        ? mx.textMuted
                                        : mx.textPrimary,
                                  ).copyWith(
                                    decoration: task.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
          const SizedBox(height: 14),

          // Upcoming Deadlines (aligned dates!)
          CrtSectionHeader(
            title: 'UPCOMING DEADLINES',
            actionLabel: 'BILLS',
            onAction: () => widget.onOpenCashSubTab(1),
          ),
          CrtFrame(
            title: 'CHRONOLOGICAL QUEUE',
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: deadlines.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      '> CLEAR HORIZON // NO IMMINENT DEADLINES.',
                      style: MatrixTypography.mono(size: 11, color: mx.textMuted),
                    ),
                  )
                : Column(
                    children: deadlines.take(6).map((item) {
                      return InkWell(
                        onTap: item.onTap,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: mx.border.withValues(alpha: 0.45),
                              ),
                            ),
                          ),
                          child: Row(
                            children: <Widget>[
                              Text(
                                HubFormat.dateIso(item.date),
                                style: MatrixTypography.mono(
                                  size: 11,
                                  weight: FontWeight.w700,
                                  color: item.urgent ? mx.danger : mx.primaryBright,
                                ),
                              ),
                              const SizedBox(width: 8),
                              CrtTag(
                                label: item.type,
                                color: item.type == 'BILL'
                                    ? mx.warning
                                    : item.type == 'GOAL'
                                        ? mx.info
                                        : mx.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: MatrixTypography.mono(size: 11.5),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                HubFormat.countdownBadge(item.date, now).trim(),
                                style: MatrixTypography.mono(
                                  size: 10,
                                  weight: FontWeight.w700,
                                  color: item.urgent ? mx.danger : mx.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _kvLine(BuildContext context, String k, String v, Color color) {
    final mx = context.mx;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(k, style: MatrixTypography.mono(size: 10.5, color: mx.textSecondary)),
        Text(
          v,
          style: MatrixTypography.mono(
            size: 11.5,
            weight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _GoalSpotlightCard extends StatelessWidget {
  const _GoalSpotlightCard({
    required this.goal,
    required this.paydayFrequency,
    required this.availablePerPayday,
    required this.now,
    required this.onOpenGoals,
  });

  final WishlistGoal goal;
  final PaydayFrequency paydayFrequency;
  final double availablePerPayday;
  final DateTime now;
  final VoidCallback onOpenGoals;

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    final paydaysLeft = goal.effectivePaydaysLeft(paydayFrequency, now);
    final perPayday = goal.requiredPerPayday(paydayFrequency, now);
    final fits = perPayday <= availablePerPayday;

    return CrtFrame(
      title: '${goal.name} // ${HubFormat.php(goal.targetPrice)}',
      trailing: CrtTag(
        label: fits ? 'FITS BUDGET' : 'OVER BUDGET',
        color: fits ? mx.primary : mx.danger,
        filled: true,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CrtAsciiCutoutBox(
            asciiArt: goal.asciiArt,
            label: goal.category,
            height: 132,
            onTap: onOpenGoals,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'SAVED: ${HubFormat.php(goal.savedAmount)}',
                style: MatrixTypography.mono(
                  size: 11.5,
                  weight: FontWeight.w700,
                  color: mx.primaryBright,
                ),
              ),
              Text(
                'LEFT: ${HubFormat.php(goal.remainingAmount)}',
                style: MatrixTypography.mono(
                  size: 11.5,
                  color: mx.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            HubFormat.asciiBar(goal.progress, length: 22),
            style: MatrixTypography.mono(
              size: 11.5,
              weight: FontWeight.w700,
              color: mx.primary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: mx.canvas,
              border: Border.all(
                color: fits ? mx.primary : mx.danger,
                width: 1.1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '> SAVE ${HubFormat.php(perPayday)} / PAYDAY ($paydaysLeft PAYDAYS LEFT)',
                  style: MatrixTypography.mono(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: fits ? mx.primaryBright : mx.danger,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '  PLANNED CAPACITY: ${HubFormat.php(availablePerPayday)}/PAYDAY  '
                  '(${fits ? "SURPLUS " : "SHORT "}${HubFormat.php((availablePerPayday - perPayday).abs())})',
                  style: MatrixTypography.mono(
                    size: 10,
                    color: mx.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeadlineEntry {
  const _DeadlineEntry({
    required this.date,
    required this.type,
    required this.title,
    required this.urgent,
    required this.onTap,
  });

  final DateTime date;
  final String type;
  final String title;
  final bool urgent;
  final VoidCallback onTap;
}
