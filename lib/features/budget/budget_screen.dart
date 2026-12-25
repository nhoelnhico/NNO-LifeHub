import 'package:flutter/material.dart';

import '../../core/theme/matrix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/crt_frame.dart';
import '../../data/models/lifehub_models.dart';
import '../../data/store/lifehub_store.dart';
import '../bills/bills_screen.dart';
import '../reports/reports_screen.dart';

/// Combined Finance & Analytics Shell for the `CASH` tab:
/// Switch cleanly between [BUDGET] | [BILLS] | [REPORTS].
class CashHubScreen extends StatelessWidget {
  const CashHubScreen({
    super.key,
    required this.store,
    required this.subTab,
    required this.onSubTabChanged,
  });

  final LifeHubStore store;
  final int subTab; // 0 = Budget, 1 = Bills, 2 = Reports
  final ValueChanged<int> onSubTabChanged;

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    return Column(
      children: <Widget>[
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: mx.surface,
            border: Border(bottom: BorderSide(color: mx.border)),
          ),
          child: CrtSegmentedBar<int>(
            selected: subTab,
            onSelected: onSubTabChanged,
            items: const <(int, String)>[
              (0, 'BUDGET (PHP)'),
              (1, 'BILLS & SUBS'),
              (2, 'REPORTS'),
            ],
          ),
        ),
        Expanded(
          child: switch (subTab) {
            1 => BillsScreen(store: store),
            2 => ReportsScreen(store: store),
            _ => BudgetScreen(store: store),
          },
        ),
      ],
    );
  }
}

/// [04] BUDGET TRACKER — PHP (₱) Income, Expenses, Category Caps & Aligned Ledger.
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key, required this.store});

  final LifeHubStore store;

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  DateTime _activeMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);

  Future<void> _openAddTransaction({required bool isIncome}) async {
    final mx = context.mx;
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final categories =
        isIncome ? LifeHubStore.incomeCategories : LifeHubStore.expenseCategories;
    String category = categories.first;
    DateTime dt = DateTime.now();
    final use24h = widget.store.settings.use24HourTime;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                14,
                14,
                14,
                MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      isIncome
                          ? '> LOG PHP INCOME (+₱)'
                          : '> LOG PHP EXPENSE (-₱)',
                      style: MatrixTypography.mono(
                        size: 13,
                        weight: FontWeight.w800,
                        color: isIncome ? mx.primaryBright : mx.warning,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      autofocus: true,
                      decoration: InputDecoration(
                        labelText: 'DESCRIPTION',
                        hintText: isIncome
                            ? 'e.g. 15th Payday Salary'
                            : 'e.g. Groceries / Coffee',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amountCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'AMOUNT IN PHP (₱)',
                        prefixText: '₱ ',
                        hintText: '0.00',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: CrtButton(
                            label: 'DATE: ${HubFormat.dateIso(dt)}',
                            icon: Icons.calendar_today,
                            compact: true,
                            onTap: () async {
                              final d = await showDatePicker(
                                context: ctx,
                                initialDate: dt,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2035),
                              );
                              if (d != null) {
                                setModalState(() {
                                  dt = DateTime(
                                    d.year,
                                    d.month,
                                    d.day,
                                    dt.hour,
                                    dt.minute,
                                  );
                                });
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: CrtButton(
                            label:
                                'TIME: ${HubFormat.timeAligned(dt, use24h: use24h)}',
                            icon: Icons.schedule,
                            compact: true,
                            onTap: () async {
                              final t = await showTimePicker(
                                context: ctx,
                                initialTime: TimeOfDay.fromDateTime(dt),
                              );
                              if (t != null) {
                                setModalState(() {
                                  dt = DateTime(
                                    dt.year,
                                    dt.month,
                                    dt.day,
                                    t.hour,
                                    t.minute,
                                  );
                                });
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: categories.map((cat) {
                        final active = category == cat;
                        return InkWell(
                          onTap: () => setModalState(() => category = cat),
                          child: CrtTag(
                            label: cat,
                            filled: active,
                            color: active ? mx.primary : mx.textSecondary,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(
                        labelText: 'NOTE (OPTIONAL)',
                      ),
                    ),
                    const SizedBox(height: 14),
                    CrtButton(
                      label: isIncome ? 'RECORD INCOME' : 'RECORD EXPENSE',
                      filled: true,
                      onTap: () async {
                        final title = titleCtrl.text.trim();
                        final amount = double.tryParse(
                              amountCtrl.text.replaceAll(',', '').trim(),
                            ) ??
                            0;
                        if (title.isEmpty || amount <= 0) return;
                        await widget.store.addTransaction(
                          TransactionItem(
                            id: '',
                            title: title,
                            amount: amount,
                            isIncome: isIncome,
                            category: category,
                            dateTime: dt,
                            note: noteCtrl.text.trim(),
                          ),
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _editPlannedBudgetDialog() async {
    final s = widget.store.settings;
    final incomeCtrl = TextEditingController(
      text: s.plannedMonthlyIncome.toStringAsFixed(0),
    );
    final budgetCtrl = TextEditingController(
      text: s.plannedMonthlyBudget.toStringAsFixed(0),
    );
    PaydayFrequency freq = s.paydayFrequency;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            '> MONTHLY BUDGET & PAYDAY PLAN',
            style: MatrixTypography.mono(
              size: 12.5,
              weight: FontWeight.w800,
              color: context.mx.primaryBright,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextField(
                  controller: incomeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'PLANNED MONTHLY INCOME (₱)',
                    prefixText: '₱ ',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: budgetCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'PLANNED MONTHLY SPEND CAP (₱)',
                    prefixText: '₱ ',
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'PAYDAY SCHEDULE:',
                  style: MatrixTypography.mono(
                    size: 10,
                    color: context.mx.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                for (final f in PaydayFrequency.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: InkWell(
                      onTap: () => setDialogState(() => freq = f),
                      child: CrtTag(
                        label: f.label,
                        filled: freq == f,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          actions: <Widget>[
            CrtButton(
              label: 'CANCEL',
              compact: true,
              onTap: () => Navigator.pop(ctx),
            ),
            CrtButton(
              label: 'SAVE PLAN',
              filled: true,
              compact: true,
              onTap: () async {
                final inc = double.tryParse(incomeCtrl.text.replaceAll(',', '')) ??
                    s.plannedMonthlyIncome;
                final cap = double.tryParse(budgetCtrl.text.replaceAll(',', '')) ??
                    s.plannedMonthlyBudget;
                await widget.store.updateSettings(
                  s.copyWith(
                    plannedMonthlyIncome: inc,
                    plannedMonthlyBudget: cap,
                    paydayFrequency: freq,
                  ),
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editCategoryLimitDialog(String category, double current) async {
    final ctrl = TextEditingController(text: current.toStringAsFixed(0));
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '> SET $category BUDGET CAP',
          style: MatrixTypography.mono(size: 12.5, weight: FontWeight.w800),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'MONTHLY LIMIT (₱)',
            prefixText: '₱ ',
          ),
        ),
        actions: <Widget>[
          CrtButton(
            label: 'CANCEL',
            compact: true,
            onTap: () => Navigator.pop(ctx),
          ),
          CrtButton(
            label: 'SAVE',
            filled: true,
            compact: true,
            onTap: () async {
              final v = double.tryParse(ctrl.text.replaceAll(',', '')) ?? current;
              await widget.store.setCategoryBudget(category, v);
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    final store = widget.store;
    final use24h = store.settings.use24HourTime;

    final txList = store.transactionsForMonth(_activeMonth.year, _activeMonth.month);
    final income = store.monthlyIncome(_activeMonth.year, _activeMonth.month);
    final expenses = store.monthlyExpenses(_activeMonth.year, _activeMonth.month);
    final netBalance = income - expenses;
    final budgetCap = store.settings.plannedMonthlyBudget;
    final remainingBudget = budgetCap - expenses;
    final spendByCat =
        store.monthlySpendByCategory(_activeMonth.year, _activeMonth.month);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      children: <Widget>[
        // Month Switcher
        CrtFrame(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          child: Row(
            children: <Widget>[
              CrtButton(
                label: '< PREV',
                compact: true,
                onTap: () => setState(
                  () => _activeMonth =
                      DateTime(_activeMonth.year, _activeMonth.month - 1, 1),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    HubFormat.monthLabel(_activeMonth),
                    style: MatrixTypography.mono(
                      size: 13.5,
                      weight: FontWeight.w800,
                      color: mx.primaryBright,
                    ),
                  ),
                ),
              ),
              CrtButton(
                label: 'NEXT >',
                compact: true,
                onTap: () => setState(
                  () => _activeMonth =
                      DateTime(_activeMonth.year, _activeMonth.month + 1, 1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // PHP Ledger Summary Card
        CrtFrame(
          title: 'PHP (₱) BALANCE OVERVIEW',
          invertedHeader: true,
          trailing: InkWell(
            onTap: _editPlannedBudgetDialog,
            child: Text(
              '[EDIT PLAN]',
              style: MatrixTypography.mono(
                size: 10,
                weight: FontWeight.w800,
                color: mx.invertedText,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: _metricBox(
                      context,
                      'INCOME',
                      HubFormat.php(income),
                      mx.primaryBright,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _metricBox(
                      context,
                      'EXPENSES',
                      HubFormat.php(expenses),
                      mx.warning,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _metricBox(
                      context,
                      'NET BAL',
                      HubFormat.php(netBalance, showSign: true),
                      netBalance >= 0 ? mx.info : mx.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'BUDGET LEFT: ${HubFormat.php(remainingBudget)} / ${HubFormat.php(budgetCap)} CAP',
                style: MatrixTypography.mono(
                  size: 11,
                  weight: FontWeight.w700,
                  color: remainingBudget < 0 ? mx.danger : mx.primaryBright,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                HubFormat.asciiBar(
                  budgetCap <= 0 ? 0 : expenses / budgetCap,
                  length: 22,
                ),
                style: MatrixTypography.mono(
                  size: 11.5,
                  color: expenses > budgetCap ? mx.danger : mx.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '> GOAL PLANNER CAPACITY: ${HubFormat.php(store.availableSavingsPerPayday)} / PAYDAY (${store.settings.paydayFrequency.label})',
                style: MatrixTypography.mono(size: 10, color: mx.textSecondary),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CrtButton(
                      label: '+ EXPENSE (-₱)',
                      filled: true,
                      onTap: () => _openAddTransaction(isIncome: false),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CrtButton(
                      label: '+ INCOME (+₱)',
                      onTap: () => _openAddTransaction(isIncome: true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Category Budgets
        CrtSectionHeader(title: 'CATEGORY BUDGETS (TAP TO EDIT CAP)'),
        CrtFrame(
          padding: const EdgeInsets.all(10),
          child: Column(
            children: LifeHubStore.expenseCategories.map((cat) {
              final spent = spendByCat[cat] ?? 0.0;
              final limit = store.categoryBudgets[cat] ?? 2000.0;
              final ratio = limit <= 0 ? 0.0 : spent / limit;
              final over = spent > limit;
              return InkWell(
                onTap: () => _editCategoryLimitDialog(cat, limit),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          SizedBox(
                            width: 112,
                            child: Text(
                              cat,
                              style: MatrixTypography.mono(
                                size: 11,
                                weight: FontWeight.w700,
                                color: over ? mx.danger : mx.primaryBright,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '${HubFormat.php(spent)} / ${HubFormat.php(limit)}',
                              textAlign: TextAlign.right,
                              style: MatrixTypography.mono(
                                size: 11,
                                color: over ? mx.danger : mx.textPrimary,
                              ),
                            ),
                          ),
                          if (over) ...<Widget>[
                            const SizedBox(width: 6),
                            CrtTag(label: 'OVER', color: mx.danger, filled: true),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        HubFormat.asciiBar(ratio, length: 24),
                        style: MatrixTypography.mono(
                          size: 10,
                          color: over ? mx.danger : mx.primary,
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

        // Aligned Transaction Ledger
        CrtSectionHeader(title: 'TRANSACTIONS LEDGER (${txList.length})'),
        CrtFrame(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: txList.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    '> NO TRANSACTIONS RECORDED FOR THIS MONTH.',
                    style: MatrixTypography.mono(size: 11, color: mx.textMuted),
                  ),
                )
              : Column(
                  children: txList.map((tx) {
                    return Container(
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
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  HubFormat.dateTimeAligned(
                                    tx.dateTime,
                                    use24h: use24h,
                                  ),
                                  style: MatrixTypography.mono(
                                    size: 10,
                                    color: mx.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: <Widget>[
                                    CrtTag(
                                      label: tx.category,
                                      color: tx.isIncome
                                          ? mx.primary
                                          : mx.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        tx.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: MatrixTypography.mono(
                                          size: 12,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            tx.isIncome
                                ? '+${HubFormat.php(tx.amount)}'
                                : '-${HubFormat.php(tx.amount)}',
                            style: MatrixTypography.mono(
                              size: 12,
                              weight: FontWeight.w800,
                              color: tx.isIncome ? mx.primaryBright : mx.warning,
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => store.deleteTransaction(tx.id),
                            child: Icon(
                              Icons.delete_outline,
                              size: 16,
                              color: mx.textMuted,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _metricBox(
    BuildContext context,
    String label,
    String value,
    Color color,
  ) {
    final mx = context.mx;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: mx.canvas,
        border: Border.all(color: mx.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: MatrixTypography.mono(size: 9.5, color: mx.textMuted),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: MatrixTypography.mono(
                size: 13,
                weight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
