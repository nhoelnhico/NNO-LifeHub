import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/ascii/ascii_art_catalog.dart';
import '../../core/theme/matrix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/ascii_cutout_picker_sheet.dart';
import '../../core/widgets/crt_frame.dart';
import '../../data/models/lifehub_models.dart';
import '../../data/store/lifehub_store.dart';

/// [05] SAVINGS & WISHLIST + FAVORITE FEATURE: GOAL PLANNER
/// - Cutout-style Matrix ASCII art (built-in presets OR real photo cutout -> ASCII!)
/// - Exact PHP per-payday savings calculation
/// - Real-time planned budget feasibility check + What-If simulator
class GoalPlannerScreen extends StatefulWidget {
  const GoalPlannerScreen({super.key, required this.store});

  final LifeHubStore store;

  @override
  State<GoalPlannerScreen> createState() => _GoalPlannerScreenState();
}

class _GoalPlannerScreenState extends State<GoalPlannerScreen> {
  bool _showSimulator = false;
  double _simTarget = 60000;
  double _simSaved = 15000;
  int _simPaydays = 6;

  Future<void> _openGoalEditor({WishlistGoal? existing}) async {
    final mx = context.mx;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final targetCtrl = TextEditingController(
      text: existing != null ? existing.targetPrice.toStringAsFixed(0) : '60000',
    );
    final savedCtrl = TextEditingController(
      text: existing != null ? existing.savedAmount.toStringAsFixed(0) : '0',
    );
    final paydaysCtrl = TextEditingController(
      text: existing?.paydaysOverride?.toString() ?? '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    DateTime targetDate =
        existing?.targetDate ?? DateTime.now().add(const Duration(days: 90));
    String asciiArt = existing?.asciiArt ?? AsciiArtCatalog.byId('laptop').art;
    String presetId = existing?.presetId ?? 'laptop';
    String category = existing?.category ?? 'TECH';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final tPrice =
                double.tryParse(targetCtrl.text.replaceAll(',', '')) ?? 0;
            final sAmt =
                double.tryParse(savedCtrl.text.replaceAll(',', '')) ?? 0;
            final pOverride = int.tryParse(paydaysCtrl.text.trim());
            final paydaysLeft = (pOverride != null && pOverride > 0)
                ? pOverride
                : widget.store.settings.paydayFrequency
                    .estimatePaydaysUntil(targetDate, DateTime.now());
            final rem = math.max(0.0, tPrice - sAmt);
            final perPayday = rem / math.max(1, paydaysLeft);
            final cap = widget.store.availableSavingsPerPayday;
            final fits = perPayday <= cap;

            return DraggableScrollableSheet(
              initialChildSize: 0.92,
              minChildSize: 0.65,
              maxChildSize: 0.96,
              expand: false,
              builder: (_, scrollCtrl) {
                return Container(
                  color: mx.surface,
                  child: Column(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        color: mx.primary,
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                existing == null
                                    ? 'NEW WISHLIST GOAL // PLANNER'
                                    : 'EDIT GOAL // ${existing.name}',
                                style: MatrixTypography.mono(
                                  size: 11.5,
                                  weight: FontWeight.w800,
                                  color: mx.invertedText,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => Navigator.pop(ctx),
                              child: Icon(
                                Icons.close,
                                size: 18,
                                color: mx.invertedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.all(12),
                          children: <Widget>[
                            // Cutout ASCII Visual Preview + Studio Trigger
                            CrtAsciiCutoutBox(
                              asciiArt: asciiArt,
                              label: presetId == 'custom_photo'
                                  ? 'PHOTO CUTOUT'
                                  : presetId,
                              height: 150,
                              onTap: () async {
                                final picked = await AsciiCutoutPickerSheet.show(
                                  ctx,
                                  initialAscii: asciiArt,
                                  initialPresetId: presetId,
                                );
                                if (picked != null) {
                                  setModalState(() {
                                    asciiArt = picked.asciiArt;
                                    presetId = picked.presetId;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 8),
                            CrtButton(
                              label: 'CUSTOMIZE CUTOUT / PHOTO -> MATRIX ASCII',
                              icon: Icons.auto_awesome,
                              expanded: true,
                              onTap: () async {
                                final picked = await AsciiCutoutPickerSheet.show(
                                  ctx,
                                  initialAscii: asciiArt,
                                  initialPresetId: presetId,
                                );
                                if (picked != null) {
                                  setModalState(() {
                                    asciiArt = picked.asciiArt;
                                    presetId = picked.presetId;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: nameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'ITEM NAME (e.g. LAPTOP)',
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: TextField(
                                    controller: targetCtrl,
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) => setModalState(() {}),
                                    decoration: const InputDecoration(
                                      labelText: 'TARGET PRICE (₱)',
                                      prefixText: '₱ ',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: savedCtrl,
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) => setModalState(() {}),
                                    decoration: const InputDecoration(
                                      labelText: 'SAVED SO FAR (₱)',
                                      prefixText: '₱ ',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: CrtButton(
                                    label: 'TARGET: ${HubFormat.dateIso(targetDate)}',
                                    icon: Icons.calendar_today,
                                    compact: true,
                                    onTap: () async {
                                      final picked = await showDatePicker(
                                        context: ctx,
                                        initialDate: targetDate,
                                        firstDate: DateTime.now(),
                                        lastDate: DateTime(2035),
                                      );
                                      if (picked != null) {
                                        setModalState(() => targetDate = picked);
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: paydaysCtrl,
                                    keyboardType: TextInputType.number,
                                    onChanged: (_) => setModalState(() {}),
                                    decoration: InputDecoration(
                                      labelText: 'PAYDAYS (AUTO=$paydaysLeft)',
                                      hintText: 'e.g. 6',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            // Live Feasibility Diagnostic Preview!
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: mx.canvas,
                                border: Border.all(
                                  color: fits ? mx.primary : mx.danger,
                                  width: 1.4,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    '> LIVE GOAL PLANNER CHECK:',
                                    style: MatrixTypography.mono(
                                      size: 10.5,
                                      weight: FontWeight.w800,
                                      color: mx.primaryBright,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'REMAINING: ${HubFormat.php(rem)}  /  $paydaysLeft PAYDAYS',
                                    style: MatrixTypography.mono(size: 11),
                                  ),
                                  Text(
                                    'NEEDED: ${HubFormat.php(perPayday)} / PAYDAY',
                                    style: MatrixTypography.mono(
                                      size: 13,
                                      weight: FontWeight.w800,
                                      color: fits ? mx.primaryBright : mx.danger,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    fits
                                        ? '[OK] FITS PLANNED BUDGET (${HubFormat.php(cap)}/PAYDAY CAP)'
                                        : '[!] EXCEEDS BUDGET BY ${HubFormat.php(perPayday - cap)}/PAYDAY',
                                    style: MatrixTypography.mono(
                                      size: 10.5,
                                      weight: FontWeight.w700,
                                      color: fits ? mx.primary : mx.danger,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: notesCtrl,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'NOTES / SPECS',
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
                        child: Row(
                          children: <Widget>[
                            if (existing != null) ...<Widget>[
                              CrtButton(
                                label: 'DELETE',
                                danger: true,
                                onTap: () async {
                                  await widget.store.deleteGoal(existing.id);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                },
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: CrtButton(
                                label: 'SAVE GOAL',
                                icon: Icons.check,
                                filled: true,
                                onTap: () async {
                                  final name = nameCtrl.text.trim();
                                  final target = double.tryParse(
                                        targetCtrl.text.replaceAll(',', ''),
                                      ) ??
                                      0;
                                  final saved = double.tryParse(
                                        savedCtrl.text.replaceAll(',', ''),
                                      ) ??
                                      0;
                                  if (name.isEmpty || target <= 0) return;
                                  final override =
                                      int.tryParse(paydaysCtrl.text.trim());
                                  await widget.store.addOrUpdateGoal(
                                    WishlistGoal(
                                      id: existing?.id ?? '',
                                      name: name.toUpperCase(),
                                      targetPrice: target,
                                      savedAmount: saved,
                                      targetDate: targetDate,
                                      paydaysOverride:
                                          (override != null && override > 0)
                                              ? override
                                              : null,
                                      asciiArt: asciiArt,
                                      presetId: presetId,
                                      category: category,
                                      notes: notesCtrl.text.trim(),
                                      createdAt:
                                          existing?.createdAt ?? DateTime.now(),
                                    ),
                                  );
                                  if (ctx.mounted) Navigator.pop(ctx);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _openDepositDialog(WishlistGoal goal) async {
    final now = DateTime.now();
    final suggested = goal.requiredPerPayday(
      widget.store.settings.paydayFrequency,
      now,
    );
    final ctrl = TextEditingController(
      text: suggested > 0 ? suggested.toStringAsFixed(0) : '1000',
    );
    bool logToBudget = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            '> ADD SAVINGS // ${goal.name}',
            style: MatrixTypography.mono(
              size: 12.5,
              weight: FontWeight.w800,
              color: context.mx.primaryBright,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'DEPOSIT AMOUNT (₱)',
                  prefixText: '₱ ',
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Also record as SAVINGS in Budget Tracker',
                  style: MatrixTypography.mono(size: 11),
                ),
                value: logToBudget,
                onChanged: (v) =>
                    setDialogState(() => logToBudget = v ?? true),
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
              label: '+ DEPOSIT',
              filled: true,
              compact: true,
              onTap: () async {
                final amt =
                    double.tryParse(ctrl.text.replaceAll(',', '')) ?? 0;
                if (amt <= 0) return;
                await widget.store.depositToGoal(
                  goal.id,
                  amt,
                  logToBudget: logToBudget,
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
    final store = widget.store;
    final now = DateTime.now();
    final freq = store.settings.paydayFrequency;
    final availablePerPayday = store.availableSavingsPerPayday;
    final combinedRequired = store.totalGoalsRequiredPerPayday(now);
    final allFit = combinedRequired <= availablePerPayday;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      children: <Widget>[
        // Planned Budget Feasibility Header
        CrtFrame(
          title: 'GOAL PLANNER // BUDGET FIT ENGINE',
          invertedHeader: true,
          trailing: CrtTag(
            label: allFit ? 'FITS PLAN' : 'TIGHT PLAN',
            color: allFit ? mx.invertedText : mx.danger,
            filled: !allFit,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'CAPACITY / PAYDAY:',
                    style: MatrixTypography.mono(size: 10.5, color: mx.textSecondary),
                  ),
                  Text(
                    HubFormat.php(availablePerPayday),
                    style: MatrixTypography.mono(
                      size: 13.5,
                      weight: FontWeight.w800,
                      color: mx.primaryBright,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'ALL ACTIVE GOALS NEED:',
                    style: MatrixTypography.mono(size: 10.5, color: mx.textSecondary),
                  ),
                  Text(
                    '${HubFormat.php(combinedRequired)} / PAYDAY',
                    style: MatrixTypography.mono(
                      size: 12,
                      weight: FontWeight.w800,
                      color: allFit ? mx.info : mx.danger,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'SCHEDULE: ${freq.label}  |  SURPLUS: ${HubFormat.php(availablePerPayday - combinedRequired, showSign: true)}',
                style: MatrixTypography.mono(size: 10, color: mx.textMuted),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CrtButton(
                      label: '+ ADD WISHLIST GOAL',
                      icon: Icons.add,
                      filled: true,
                      onTap: () => _openGoalEditor(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CrtButton(
                    label: _showSimulator ? 'HIDE CALC' : 'WHAT-IF CALC',
                    icon: Icons.calculate_outlined,
                    onTap: () =>
                        setState(() => _showSimulator = !_showSimulator),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Interactive What-If Goal Planner Simulator
        if (_showSimulator) ...<Widget>[
          const SizedBox(height: 12),
          _buildWhatIfSimulator(context, availablePerPayday),
        ],

        const SizedBox(height: 14),
        CrtSectionHeader(
          title: 'SAVINGS & WISHLIST (${store.goals.length})',
        ),

        if (store.goals.isEmpty)
          CrtFrame(
            child: Column(
              children: <Widget>[
                Text(
                  '> NO WISHLIST GOALS YET. ADD AN ITEM LIKE A ₱60,000 LAPTOP WITH CUTOUT ASCII ART!',
                  style: MatrixTypography.mono(size: 11.5, color: mx.textMuted),
                ),
                const SizedBox(height: 10),
                CrtButton(
                  label: '+ CREATE GOAL',
                  filled: true,
                  onTap: () => _openGoalEditor(),
                ),
              ],
            ),
          )
        else
          ...store.goals.map((goal) {
            final paydaysLeft = goal.effectivePaydaysLeft(freq, now);
            final perPayday = goal.requiredPerPayday(freq, now);
            final fits = perPayday <= availablePerPayday;
            final minPaydaysNeeded = availablePerPayday <= 0
                ? 99
                : (goal.remainingAmount / availablePerPayday).ceil();

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: CrtFrame(
                title: '${goal.name}  //  ${HubFormat.php(goal.targetPrice)}',
                trailing: CrtTag(
                  label: goal.isCompleted
                      ? 'FUNDED!'
                      : fits
                          ? 'FITS BUDGET'
                          : 'OVER BUDGET',
                  color: goal.isCompleted
                      ? mx.info
                      : fits
                          ? mx.primary
                          : mx.danger,
                  filled: true,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Cutout-style Matrix ASCII preview!
                    CrtAsciiCutoutBox(
                      asciiArt: goal.asciiArt.isEmpty
                          ? AsciiArtCatalog.byId(goal.presetId).art
                          : goal.asciiArt,
                      label: goal.presetId == 'custom_photo'
                          ? 'PHOTO CUTOUT'
                          : goal.category,
                      height: 142,
                      onTap: () async {
                        final picked = await AsciiCutoutPickerSheet.show(
                          context,
                          initialAscii: goal.asciiArt,
                          initialPresetId: goal.presetId,
                        );
                        if (picked != null) {
                          await store.addOrUpdateGoal(
                            goal.copyWith(
                              asciiArt: picked.asciiArt,
                              presetId: picked.presetId,
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          'SAVED: ${HubFormat.php(goal.savedAmount)}',
                          style: MatrixTypography.mono(
                            size: 12,
                            weight: FontWeight.w800,
                            color: mx.primaryBright,
                          ),
                        ),
                        Text(
                          'REMAINING: ${HubFormat.php(goal.remainingAmount)}',
                          style: MatrixTypography.mono(
                            size: 11.5,
                            color: mx.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      HubFormat.asciiBar(goal.progress, length: 24),
                      style: MatrixTypography.mono(
                        size: 11.5,
                        weight: FontWeight.w700,
                        color: mx.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Payday Plan Breakdown Box
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: mx.canvas,
                        border: Border.all(
                          color: goal.isCompleted
                              ? mx.info
                              : fits
                                  ? mx.primary
                                  : mx.danger,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: <Widget>[
                              Text(
                                'TARGET DATE: ${HubFormat.dateIso(goal.targetDate)}',
                                style: MatrixTypography.mono(
                                  size: 10.5,
                                  color: mx.textSecondary,
                                ),
                              ),
                              Text(
                                '$paydaysLeft PAYDAYS LEFT',
                                style: MatrixTypography.mono(
                                  size: 10.5,
                                  weight: FontWeight.w800,
                                  color: mx.primaryBright,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          if (goal.isCompleted)
                            Text(
                              '> TARGET REACHED! READY TO PURCHASE.',
                              style: MatrixTypography.mono(
                                size: 12,
                                weight: FontWeight.w800,
                                color: mx.info,
                              ),
                            )
                          else ...<Widget>[
                            Text(
                              '> SAVE ${HubFormat.php(perPayday)} / PAYDAY',
                              style: MatrixTypography.mono(
                                size: 13,
                                weight: FontWeight.w800,
                                color: fits ? mx.primaryBright : mx.danger,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              fits
                                  ? '  BUDGET CHECK: OK (+${HubFormat.php(availablePerPayday - perPayday)} buffer/payday)'
                                  : '  BUDGET CHECK: SHORT ${HubFormat.php(perPayday - availablePerPayday)}/payday -> TRY $minPaydaysNeeded PAYDAYS',
                              style: MatrixTypography.mono(
                                size: 10,
                                color: fits ? mx.textSecondary : mx.danger,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (goal.notes.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        'NOTE: ${goal.notes}',
                        style: MatrixTypography.mono(
                          size: 10.5,
                          color: mx.textMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: CrtButton(
                            label: '+ DEPOSIT',
                            icon: Icons.savings_outlined,
                            filled: true,
                            compact: true,
                            onTap: () => _openDepositDialog(goal),
                          ),
                        ),
                        const SizedBox(width: 6),
                        CrtButton(
                          label: 'CUTOUT',
                          icon: Icons.image_outlined,
                          compact: true,
                          onTap: () async {
                            final picked = await AsciiCutoutPickerSheet.show(
                              context,
                              initialAscii: goal.asciiArt,
                              initialPresetId: goal.presetId,
                            );
                            if (picked != null) {
                              await store.addOrUpdateGoal(
                                goal.copyWith(
                                  asciiArt: picked.asciiArt,
                                  presetId: picked.presetId,
                                ),
                              );
                            }
                          },
                        ),
                        const SizedBox(width: 6),
                        CrtButton(
                          label: 'EDIT',
                          compact: true,
                          onTap: () => _openGoalEditor(existing: goal),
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

  Widget _buildWhatIfSimulator(BuildContext context, double capacityPerPayday) {
    final mx = context.mx;
    final remaining = math.max(0.0, _simTarget - _simSaved);
    final perPayday = remaining / math.max(1, _simPaydays);
    final fits = perPayday <= capacityPerPayday;
    final recPaydays = capacityPerPayday <= 0
        ? 0
        : (remaining / capacityPerPayday).ceil();

    return CrtFrame(
      title: 'WHAT-IF GOAL SIMULATOR',
      borderColor: mx.info,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text('TARGET PRICE:', style: MatrixTypography.mono(size: 10.5)),
              Text(
                HubFormat.php(_simTarget),
                style: MatrixTypography.mono(
                  size: 12,
                  weight: FontWeight.w800,
                  color: mx.primaryBright,
                ),
              ),
            ],
          ),
          Slider(
            value: _simTarget,
            min: 5000,
            max: 150000,
            divisions: 29,
            activeColor: mx.primary,
            onChanged: (v) => setState(() {
              _simTarget = v;
              if (_simSaved > _simTarget) _simSaved = _simTarget;
            }),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text('ALREADY SAVED:', style: MatrixTypography.mono(size: 10.5)),
              Text(
                HubFormat.php(_simSaved),
                style: MatrixTypography.mono(size: 12, weight: FontWeight.w800),
              ),
            ],
          ),
          Slider(
            value: _simSaved.clamp(0, _simTarget),
            min: 0,
            max: _simTarget,
            divisions: 20,
            activeColor: mx.info,
            onChanged: (v) => setState(() => _simSaved = v),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text('PAYDAYS LEFT:', style: MatrixTypography.mono(size: 10.5)),
              Text(
                '$_simPaydays PAYDAYS',
                style: MatrixTypography.mono(size: 12, weight: FontWeight.w800),
              ),
            ],
          ),
          Slider(
            value: _simPaydays.toDouble(),
            min: 1,
            max: 24,
            divisions: 23,
            activeColor: mx.warning,
            onChanged: (v) => setState(() => _simPaydays = v.round()),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: mx.canvas,
              border: Border.all(color: fits ? mx.primary : mx.danger),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '> NEED ${HubFormat.php(perPayday)} / PAYDAY  (${HubFormat.php(remaining)} LEFT)',
                  style: MatrixTypography.mono(
                    size: 12,
                    weight: FontWeight.w800,
                    color: fits ? mx.primaryBright : mx.danger,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  fits
                      ? '  FITS YOUR ${HubFormat.php(capacityPerPayday)}/PAYDAY BUDGET!'
                      : '  EXCEEDS ${HubFormat.php(capacityPerPayday)}/PAYDAY CAP -> NEED AT LEAST $recPaydays PAYDAYS.',
                  style: MatrixTypography.mono(
                    size: 10,
                    color: fits ? mx.primary : mx.danger,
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
