import 'package:flutter/material.dart';

import '../../core/theme/matrix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/crt_frame.dart';
import '../../data/models/lifehub_models.dart';
import '../../data/store/lifehub_store.dart';

/// [06] BILLS & SUBSCRIPTIONS — Due dates, recurring cycles, reminders & one-tap Mark Paid.
class BillsScreen extends StatelessWidget {
  const BillsScreen({super.key, required this.store});

  final LifeHubStore store;

  Future<void> _openBillEditor(BuildContext context, {BillItem? existing}) async {
    final mx = context.mx;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final amountCtrl = TextEditingController(
      text: existing != null ? existing.amount.toStringAsFixed(0) : '',
    );
    DateTime dueDate =
        existing?.dueDate ?? DateTime.now().add(const Duration(days: 7));
    BillCycle cycle = existing?.cycle ?? BillCycle.monthly;
    String category = existing?.category ?? 'BILLS';
    int reminderDays = existing?.reminderDaysBefore ?? 3;
    bool autoPay = existing?.autoPay ?? false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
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
                  existing == null
                      ? '> NEW BILL / SUBSCRIPTION'
                      : '> EDIT BILL',
                  style: MatrixTypography.mono(
                    size: 13,
                    weight: FontWeight.w800,
                    color: mx.primaryBright,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  autofocus: existing == null,
                  decoration: const InputDecoration(
                    labelText: 'BILL / SUBSCRIPTION NAME',
                    hintText: 'e.g. Meralco / Fiber / Netflix',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: amountCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'AMOUNT (₱)',
                          prefixText: '₱ ',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CrtButton(
                        label: 'DUE: ${HubFormat.dateIso(dueDate)}',
                        icon: Icons.calendar_today,
                        compact: true,
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: dueDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setModalState(() => dueDate = picked);
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'BILLING CYCLE:',
                  style: MatrixTypography.mono(size: 10, color: mx.textSecondary),
                ),
                const SizedBox(height: 4),
                CrtSegmentedBar<BillCycle>(
                  selected: cycle,
                  onSelected: (v) => setModalState(() => cycle = v),
                  items: const <(BillCycle, String)>[
                    (BillCycle.weekly, 'WEEKLY'),
                    (BillCycle.monthly, 'MONTHLY'),
                    (BillCycle.quarterly, 'QTRLY'),
                    (BillCycle.yearly, 'YEARLY'),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'REMINDER LEAD DAYS: $reminderDays DAY(S) BEFORE',
                      style: MatrixTypography.mono(
                        size: 10.5,
                        color: mx.textSecondary,
                      ),
                    ),
                    Row(
                      children: <Widget>[
                        CrtButton(
                          label: '-',
                          compact: true,
                          onTap: () => setModalState(
                            () => reminderDays = (reminderDays - 1).clamp(0, 14),
                          ),
                        ),
                        const SizedBox(width: 4),
                        CrtButton(
                          label: '+',
                          compact: true,
                          onTap: () => setModalState(
                            () => reminderDays = (reminderDays + 1).clamp(0, 14),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'AUTO-PAY ENABLED',
                    style: MatrixTypography.mono(size: 11.5),
                  ),
                  value: autoPay,
                  onChanged: (v) => setModalState(() => autoPay = v),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    if (existing != null) ...<Widget>[
                      CrtButton(
                        label: 'DELETE',
                        danger: true,
                        onTap: () async {
                          await store.deleteBill(existing.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: CrtButton(
                        label: 'SAVE BILL',
                        filled: true,
                        onTap: () async {
                          final name = nameCtrl.text.trim();
                          final amt = double.tryParse(
                                amountCtrl.text.replaceAll(',', ''),
                              ) ??
                              0;
                          if (name.isEmpty || amt <= 0) return;
                          await store.addOrUpdateBill(
                            BillItem(
                              id: existing?.id ?? '',
                              name: name.toUpperCase(),
                              amount: amt,
                              dueDate: dueDate,
                              cycle: cycle,
                              category: category,
                              reminderDaysBefore: reminderDays,
                              autoPay: autoPay,
                              lastPaidAt: existing?.lastPaidAt,
                            ),
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _markPaidDialog(BuildContext context, BillItem bill) async {
    bool logExpense = true;
    bool rollNext = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            '> PAY BILL: ${bill.name}',
            style: MatrixTypography.mono(
              size: 12.5,
              weight: FontWeight.w800,
              color: context.mx.primaryBright,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'AMOUNT: ${HubFormat.php(bill.amount)}',
                style: MatrixTypography.mono(
                  size: 13,
                  weight: FontWeight.w800,
                  color: context.mx.warning,
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Record expense in PHP Budget Tracker',
                  style: MatrixTypography.mono(size: 11),
                ),
                value: logExpense,
                onChanged: (v) => setDialogState(() => logExpense = v ?? true),
              ),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Advance due date to ${HubFormat.dateIso(bill.cycle.nextDueDate(bill.dueDate))}',
                  style: MatrixTypography.mono(size: 11),
                ),
                value: rollNext,
                onChanged: (v) => setDialogState(() => rollNext = v ?? true),
              ),
            ],
          ),
          actions: <Widget>[
            CrtButton(
              label: 'CANCEL',
              compact: true,
              onTap: () => Navigator.pop(ctx),
            ),
            CrtButton(
              label: 'CONFIRM PAID',
              filled: true,
              compact: true,
              onTap: () async {
                await store.markBillPaid(
                  bill.id,
                  logExpense: logExpense,
                  advanceToNextCycle: rollNext,
                );
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final use24h = store.settings.use24HourTime;

    final dueSoon = store.bills.where((b) {
      final diff = b.dueDate.difference(today).inDays;
      return diff <= b.reminderDaysBefore;
    }).toList();

    final dueNext7 = store.bills
        .where((b) => b.dueDate.difference(today).inDays <= 7)
        .fold<double>(0.0, (s, b) => s + b.amount);

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      children: <Widget>[
        CrtFrame(
          title: 'RECURRING COMMITMENTS (PHP)',
          invertedHeader: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'MONTHLY ESTIMATE:',
                    style: MatrixTypography.mono(size: 10.5, color: mx.textSecondary),
                  ),
                  Text(
                    HubFormat.php(store.monthlyBillsTotal),
                    style: MatrixTypography.mono(
                      size: 14,
                      weight: FontWeight.w800,
                      color: mx.primaryBright,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'DUE WITHIN 7 DAYS:',
                    style: MatrixTypography.mono(size: 10.5, color: mx.textSecondary),
                  ),
                  Text(
                    HubFormat.php(dueNext7),
                    style: MatrixTypography.mono(
                      size: 12.5,
                      weight: FontWeight.w800,
                      color: dueNext7 > 0 ? mx.warning : mx.info,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              CrtButton(
                label: '+ ADD BILL / SUBSCRIPTION',
                icon: Icons.add,
                filled: true,
                expanded: true,
                onTap: () => _openBillEditor(context),
              ),
            ],
          ),
        ),
        if (dueSoon.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          CrtFrame(
            title: '! ACTIVE REMINDERS (${dueSoon.length})',
            borderColor: mx.warning,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: dueSoon.map((b) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '> ${HubFormat.dateIso(b.dueDate)}  ${b.name} — ${HubFormat.php(b.amount)} (${HubFormat.countdownBadge(b.dueDate, now).trim()})',
                    style: MatrixTypography.mono(
                      size: 11,
                      weight: FontWeight.w700,
                      color: mx.warning,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        const SizedBox(height: 14),
        CrtSectionHeader(title: 'BILLS SCHEDULE (${store.bills.length})'),
        if (store.bills.isEmpty)
          CrtFrame(
            child: Text(
              '> NO BILLS OR SUBSCRIPTIONS TRACKED YET.',
              style: MatrixTypography.mono(size: 11.5, color: mx.textMuted),
            ),
          )
        else
          ...store.bills.map((bill) {
            final daysLeft = bill.dueDate.difference(today).inDays;
            final urgent = daysLeft <= bill.reminderDaysBefore;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CrtFrame(
                title: bill.name,
                borderColor: urgent ? mx.warning : mx.border,
                trailing: CrtTag(
                  label: HubFormat.countdownBadge(bill.dueDate, now).trim(),
                  color: daysLeft < 0
                      ? mx.danger
                      : urgent
                          ? mx.warning
                          : mx.primary,
                  filled: urgent,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          'DUE: ${HubFormat.dateIso(bill.dueDate)}',
                          style: MatrixTypography.mono(
                            size: 11.5,
                            weight: FontWeight.w700,
                            color: mx.primaryBright,
                          ),
                        ),
                        Text(
                          HubFormat.php(bill.amount),
                          style: MatrixTypography.mono(
                            size: 15,
                            weight: FontWeight.w800,
                            color: mx.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: <Widget>[
                        CrtTag(label: bill.cycle.label, color: mx.info),
                        CrtTag(
                          label: 'REM -${bill.reminderDaysBefore}D',
                          color: mx.textSecondary,
                        ),
                        if (bill.autoPay)
                          CrtTag(label: 'AUTO-PAY', color: mx.primary),
                      ],
                    ),
                    if (bill.lastPaidAt != null) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        'LAST PAID: ${HubFormat.dateTimeAligned(bill.lastPaidAt!, use24h: use24h)}',
                        style: MatrixTypography.mono(
                          size: 10,
                          color: mx.textMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: CrtButton(
                            label: 'MARK PAID',
                            icon: Icons.check_circle_outline,
                            filled: true,
                            compact: true,
                            onTap: () => _markPaidDialog(context, bill),
                          ),
                        ),
                        const SizedBox(width: 8),
                        CrtButton(
                          label: 'EDIT',
                          compact: true,
                          onTap: () => _openBillEditor(context, existing: bill),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
