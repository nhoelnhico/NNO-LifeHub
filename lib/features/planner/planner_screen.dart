import 'package:flutter/material.dart';

import '../../core/theme/matrix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/crt_frame.dart';
import '../../data/models/lifehub_models.dart';
import '../../data/store/lifehub_store.dart';

enum _PlannerMode { daily, weekly, monthly, sheet, freetype }

/// [03] PERSONAL PLANNER — Daily, Weekly, Monthly calendars, Priorities,
/// Recurring tasks, Excel-style spreadsheet grid & Freetyping terminal mode
/// with strict Date & Time column alignment.
class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key, required this.store});

  final LifeHubStore store;

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  _PlannerMode _mode = _PlannerMode.daily;
  DateTime _selectedDate = DateTime.now();
  TaskPriority? _priorityFilter;
  bool _sheetSortByPriority = false;
  late TextEditingController _freeCtrl;

  @override
  void initState() {
    super.initState();
    _freeCtrl = TextEditingController(text: widget.store.settings.freetypingText);
  }

  @override
  void dispose() {
    _freeCtrl.dispose();
    super.dispose();
  }

  Future<void> _openTaskEditor({TaskItem? existing, DateTime? defaultDate}) async {
    final mx = context.mx;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    DateTime date = existing?.date ?? defaultDate ?? _selectedDate;
    TimeOfDay time = TimeOfDay(
      hour: existing?.hour ?? 9,
      minute: existing?.minute ?? 0,
    );
    TaskPriority priority = existing?.priority ?? TaskPriority.medium;
    TaskRecurrence recurrence = existing?.recurrence ?? TaskRecurrence.none;
    String category = existing?.category ?? 'PERSONAL';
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
                      existing == null
                          ? '> NEW PLANNER ENTRY'
                          : '> EDIT PLANNER ENTRY',
                      style: MatrixTypography.mono(
                        size: 13,
                        weight: FontWeight.w800,
                        color: mx.primaryBright,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      autofocus: existing == null,
                      decoration: const InputDecoration(
                        labelText: 'TASK / ITEM TITLE',
                        hintText: 'e.g. Finish monthly report',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: CrtButton(
                            label: 'DATE: ${HubFormat.dateIso(date)}',
                            icon: Icons.calendar_today,
                            compact: true,
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: date,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2035),
                              );
                              if (picked != null) {
                                setModalState(() => date = picked);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: CrtButton(
                            label:
                                'TIME: ${HubFormat.hmAligned(time.hour, time.minute, use24h: use24h)}',
                            icon: Icons.schedule,
                            compact: true,
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: ctx,
                                initialTime: time,
                              );
                              if (picked != null) {
                                setModalState(() => time = picked);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'PRIORITY:',
                      style: MatrixTypography.mono(
                        size: 10.5,
                        color: mx.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    CrtSegmentedBar<TaskPriority>(
                      selected: priority,
                      onSelected: (v) => setModalState(() => priority = v),
                      items: const <(TaskPriority, String)>[
                        (TaskPriority.high, 'HIGH [HI!]'),
                        (TaskPriority.medium, 'MED'),
                        (TaskPriority.low, 'LOW'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'RECURRING SCHEDULE:',
                      style: MatrixTypography.mono(
                        size: 10.5,
                        color: mx.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    CrtSegmentedBar<TaskRecurrence>(
                      selected: recurrence,
                      onSelected: (v) => setModalState(() => recurrence = v),
                      items: const <(TaskRecurrence, String)>[
                        (TaskRecurrence.none, 'ONCE'),
                        (TaskRecurrence.daily, 'DAILY'),
                        (TaskRecurrence.weekly, 'WEEKLY'),
                        (TaskRecurrence.monthly, 'MONTHLY'),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: LifeHubStore.taskCategories.map((cat) {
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
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'NOTES (OPTIONAL)',
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        if (existing != null) ...<Widget>[
                          CrtButton(
                            label: 'DELETE',
                            danger: true,
                            onTap: () async {
                              await widget.store.deleteTask(existing.id);
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: CrtButton(
                            label: existing == null ? 'SAVE ENTRY' : 'UPDATE ENTRY',
                            filled: true,
                            onTap: () async {
                              final title = titleCtrl.text.trim();
                              if (title.isEmpty) return;
                              final item = TaskItem(
                                id: existing?.id ?? '',
                                title: title,
                                notes: notesCtrl.text.trim(),
                                date: DateTime(date.year, date.month, date.day),
                                hour: time.hour,
                                minute: time.minute,
                                priority: priority,
                                recurrence: recurrence,
                                category: category,
                                isCompleted: existing?.isCompleted ?? false,
                              );
                              if (existing == null) {
                                await widget.store.addTask(item);
                              } else {
                                await widget.store.updateTask(item);
                              }
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;

    return Column(
      children: <Widget>[
        // Mode switcher bar: DAILY | WEEKLY | MONTHLY | EXCEL SHEET | FREETYPE
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: mx.surface,
            border: Border(bottom: BorderSide(color: mx.border, width: 1)),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: CrtSegmentedBar<_PlannerMode>(
                  scrollable: true,
                  selected: _mode,
                  onSelected: (v) => setState(() => _mode = v),
                  items: const <(_PlannerMode, String)>[
                    (_PlannerMode.daily, 'DAILY'),
                    (_PlannerMode.weekly, 'WEEKLY'),
                    (_PlannerMode.monthly, 'MONTHLY'),
                    (_PlannerMode.sheet, 'EXCEL SHEET'),
                    (_PlannerMode.freetype, 'FREETYPE'),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              CrtButton(
                label: '+ ADD',
                filled: true,
                compact: true,
                onTap: () => _openTaskEditor(),
              ),
            ],
          ),
        ),
        Expanded(
          child: switch (_mode) {
            _PlannerMode.daily => _buildDailyView(context),
            _PlannerMode.weekly => _buildWeeklyView(context),
            _PlannerMode.monthly => _buildMonthlyView(context),
            _PlannerMode.sheet => _buildExcelSheetView(context),
            _PlannerMode.freetype => _buildFreetypeView(context),
          },
        ),
      ],
    );
  }

  Widget _buildDailyView(BuildContext context) {
    final mx = context.mx;
    final store = widget.store;
    final use24h = store.settings.use24HourTime;
    var tasks = store.tasksForDay(_selectedDate);
    if (_priorityFilter != null) {
      tasks = tasks.where((t) => t.priority == _priorityFilter).toList();
    }

    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        // Aligned Date Navigation Header
        CrtFrame(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: <Widget>[
              CrtButton(
                label: '< PREV',
                compact: true,
                onTap: () => setState(
                  () => _selectedDate =
                      _selectedDate.subtract(const Duration(days: 1)),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _selectedDate = DateTime.now()),
                  child: Column(
                    children: <Widget>[
                      Text(
                        '${HubFormat.weekdayShort(_selectedDate)} // ${HubFormat.dateIso(_selectedDate)}',
                        style: MatrixTypography.mono(
                          size: 13,
                          weight: FontWeight.w800,
                          color: mx.primaryBright,
                        ),
                      ),
                      Text(
                        'TAP TO JUMP TODAY',
                        style: MatrixTypography.mono(size: 9, color: mx.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
              CrtButton(
                label: 'NEXT >',
                compact: true,
                onTap: () => setState(
                  () => _selectedDate = _selectedDate.add(const Duration(days: 1)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // Priority Filter Bar
        Row(
          children: <Widget>[
            Text(
              'FILTER: ',
              style: MatrixTypography.mono(size: 10.5, color: mx.textSecondary),
            ),
            for (final opt in <(TaskPriority?, String)>[
              (null, 'ALL'),
              (TaskPriority.high, 'HI!'),
              (TaskPriority.medium, 'MED'),
              (TaskPriority.low, 'LOW'),
            ])
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: InkWell(
                  onTap: () => setState(() => _priorityFilter = opt.$1),
                  child: CrtTag(
                    label: opt.$2,
                    filled: _priorityFilter == opt.$1,
                    color: opt.$1 == TaskPriority.high
                        ? mx.danger
                        : opt.$1 == TaskPriority.medium
                            ? mx.warning
                            : mx.primary,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        // Strictly aligned tabular Daily Timeline
        CrtFrame(
          title: 'ALIGNED TIMELINE (${tasks.length} ITEMS)',
          invertedHeader: true,
          padding: const EdgeInsets.all(8),
          child: tasks.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: Column(
                      children: <Widget>[
                        Text(
                          '> NO SCHEDULED ITEMS FOR ${HubFormat.dateIso(_selectedDate)}',
                          style: MatrixTypography.mono(
                            size: 11.5,
                            color: mx.textMuted,
                          ),
                        ),
                        const SizedBox(height: 10),
                        CrtButton(
                          label: '+ ADD TASK FOR THIS DAY',
                          compact: true,
                          onTap: () => _openTaskEditor(defaultDate: _selectedDate),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: <Widget>[
                    // Column headers aligned with rows below
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 5,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: mx.borderBright, width: 1.2),
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          SizedBox(
                            width: 30,
                            child: Text(
                              'CHK',
                              style: MatrixTypography.mono(
                                size: 9.5,
                                color: mx.textMuted,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: use24h ? 48 : 68,
                            child: Text(
                              'TIME',
                              style: MatrixTypography.mono(
                                size: 9.5,
                                color: mx.textMuted,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          SizedBox(
                            width: 38,
                            child: Text(
                              'PRI',
                              style: MatrixTypography.mono(
                                size: 9.5,
                                color: mx.textMuted,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'TASK / RECUR',
                              style: MatrixTypography.mono(
                                size: 9.5,
                                color: mx.textMuted,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ...tasks.map((t) => _alignedTaskRow(context, t, use24h)),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _alignedTaskRow(BuildContext context, TaskItem t, bool use24h) {
    final mx = context.mx;
    final priColor = switch (t.priority) {
      TaskPriority.high => mx.danger,
      TaskPriority.medium => mx.warning,
      TaskPriority.low => mx.info,
    };

    return InkWell(
      onTap: () => _openTaskEditor(existing: t),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: mx.border.withValues(alpha: 0.45)),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            GestureDetector(
              onTap: () => widget.store.toggleTaskComplete(t.id),
              child: SizedBox(
                width: 30,
                child: Text(
                  t.isCompleted ? '[X]' : '[ ]',
                  style: MatrixTypography.mono(
                    size: 12,
                    weight: FontWeight.w800,
                    color: t.isCompleted ? mx.primary : mx.textSecondary,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: use24h ? 48 : 68,
              child: Text(
                HubFormat.hmAligned(t.hour, t.minute, use24h: use24h),
                style: MatrixTypography.mono(
                  size: 11.5,
                  weight: FontWeight.w800,
                  color: mx.primaryBright,
                ),
              ),
            ),
            const SizedBox(width: 4),
            SizedBox(
              width: 38,
              child: Text(
                t.priority.shortTag,
                style: MatrixTypography.mono(
                  size: 10.5,
                  weight: FontWeight.w800,
                  color: priColor,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    t.title,
                    style: MatrixTypography.mono(
                      size: 12,
                      weight: FontWeight.w600,
                      color: t.isCompleted ? mx.textMuted : mx.textPrimary,
                    ).copyWith(
                      decoration:
                          t.isCompleted ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: <Widget>[
                      CrtTag(label: t.category, color: mx.textSecondary),
                      if (t.recurrence != TaskRecurrence.none)
                        CrtTag(
                          label: t.recurrence.shortTag.trim(),
                          color: mx.info,
                        ),
                      if (t.notes.isNotEmpty)
                        Text(
                          t.notes,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MatrixTypography.mono(
                            size: 10,
                            color: mx.textMuted,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyView(BuildContext context) {
    final mx = context.mx;
    final store = widget.store;
    final use24h = store.settings.use24HourTime;
    final monday = _selectedDate.subtract(
      Duration(days: _selectedDate.weekday - 1),
    );
    final weekDays = List<DateTime>.generate(
      7,
      (i) => DateTime(monday.year, monday.month, monday.day + i),
    );

    final dayTasks = store.tasksForDay(_selectedDate);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        CrtFrame(
          title:
              'WEEK OF ${HubFormat.dateIso(weekDays.first)} -> ${HubFormat.dateIso(weekDays.last)}',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              InkWell(
                onTap: () => setState(
                  () => _selectedDate =
                      _selectedDate.subtract(const Duration(days: 7)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text('<', style: MatrixTypography.mono(size: 14)),
                ),
              ),
              InkWell(
                onTap: () => setState(
                  () => _selectedDate = _selectedDate.add(const Duration(days: 7)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text('>', style: MatrixTypography.mono(size: 14)),
                ),
              ),
            ],
          ),
          padding: const EdgeInsets.all(8),
          child: Row(
            children: weekDays.map((day) {
              final isSelected =
                  HubFormat.dayKey(day) == HubFormat.dayKey(_selectedDate);
              final isToday = HubFormat.dayKey(day) == HubFormat.dayKey(DateTime.now());
              final count = store.tasksForDay(day).length;
              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _selectedDate = day),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? mx.primary : mx.canvas,
                      border: Border.all(
                        color: isSelected
                            ? mx.primaryBright
                            : isToday
                                ? mx.primary
                                : mx.border,
                        width: isToday || isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        Text(
                          HubFormat.weekdayShort(day),
                          style: MatrixTypography.mono(
                            size: 9.5,
                            weight: FontWeight.w700,
                            color: isSelected
                                ? mx.invertedText
                                : mx.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          day.day.toString().padLeft(2, '0'),
                          style: MatrixTypography.mono(
                            size: 13,
                            weight: FontWeight.w800,
                            color: isSelected
                                ? mx.invertedText
                                : mx.primaryBright,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          count == 0 ? '--' : '${count}T',
                          style: MatrixTypography.mono(
                            size: 9.5,
                            color: isSelected ? mx.invertedText : mx.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        CrtFrame(
          title:
              'AGENDA // ${HubFormat.weekdayShort(_selectedDate)} ${HubFormat.dateIso(_selectedDate)}',
          child: dayTasks.isEmpty
              ? Text(
                  '> NO ITEMS ON THIS DAY.',
                  style: MatrixTypography.mono(size: 11.5, color: mx.textMuted),
                )
              : Column(
                  children: dayTasks
                      .map((t) => _alignedTaskRow(context, t, use24h))
                      .toList(),
                ),
        ),
      ],
    );
  }

  Widget _buildMonthlyView(BuildContext context) {
    final mx = context.mx;
    final store = widget.store;
    final use24h = store.settings.use24HourTime;
    final firstOfMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
    final daysInMonth =
        DateTime(_selectedDate.year, _selectedDate.month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday % 7; // Sunday = 0

    final cells = <DateTime?>[
      ...List<DateTime?>.filled(leadingBlanks, null),
      for (int d = 1; d <= daysInMonth; d++)
        DateTime(_selectedDate.year, _selectedDate.month, d),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    final selectedTasks = store.tasksForDay(_selectedDate);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        CrtFrame(
          title: HubFormat.monthLabel(_selectedDate),
          invertedHeader: true,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              InkWell(
                onTap: () => setState(
                  () => _selectedDate =
                      DateTime(_selectedDate.year, _selectedDate.month - 1, 1),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    '< PREV',
                    style: MatrixTypography.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: mx.invertedText,
                    ),
                  ),
                ),
              ),
              InkWell(
                onTap: () => setState(
                  () => _selectedDate =
                      DateTime(_selectedDate.year, _selectedDate.month + 1, 1),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    'NEXT >',
                    style: MatrixTypography.mono(
                      size: 10.5,
                      weight: FontWeight.w800,
                      color: mx.invertedText,
                    ),
                  ),
                ),
              ),
            ],
          ),
          padding: const EdgeInsets.all(8),
          child: Column(
            children: <Widget>[
              Row(
                children: const <String>['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT']
                    .map(
                      (d) => Expanded(
                        child: Center(
                          child: Text(
                            d,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: cells.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                  childAspectRatio: 1.05,
                ),
                itemBuilder: (context, idx) {
                  final day = cells[idx];
                  if (day == null) return const SizedBox.shrink();
                  final isSel =
                      HubFormat.dayKey(day) == HubFormat.dayKey(_selectedDate);
                  final isToday =
                      HubFormat.dayKey(day) == HubFormat.dayKey(DateTime.now());
                  final count = store.tasksForDay(day).length;
                  return InkWell(
                    onTap: () => setState(() => _selectedDate = day),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSel
                            ? mx.primary
                            : count > 0
                                ? mx.surfaceAlt
                                : mx.canvas,
                        border: Border.all(
                          color: isSel
                              ? mx.primaryBright
                              : isToday
                                  ? mx.primary
                                  : mx.border,
                          width: isToday || isSel ? 1.4 : 0.9,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          Text(
                            day.day.toString().padLeft(2, '0'),
                            style: MatrixTypography.mono(
                              size: 11,
                              weight: FontWeight.w700,
                              color: isSel ? mx.invertedText : mx.textPrimary,
                            ),
                          ),
                          if (count > 0)
                            Text(
                              '*' * count.clamp(1, 3),
                              style: MatrixTypography.mono(
                                size: 9,
                                color: isSel ? mx.invertedText : mx.primary,
                                height: 0.9,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        CrtFrame(
          title: 'DAY AGENDA // ${HubFormat.dateIso(_selectedDate)}',
          child: selectedTasks.isEmpty
              ? Text(
                  '> NO ITEMS SCHEDULED.',
                  style: MatrixTypography.mono(size: 11, color: mx.textMuted),
                )
              : Column(
                  children: selectedTasks
                      .map((t) => _alignedTaskRow(context, t, use24h))
                      .toList(),
                ),
        ),
      ],
    );
  }

  /// Excel-like Spreadsheet Planner Grid with strictly aligned Date & Time columns
  /// and tap-to-edit inline cells!
  Widget _buildExcelSheetView(BuildContext context) {
    final mx = context.mx;
    final store = widget.store;
    final use24h = store.settings.use24HourTime;

    final rows = List<TaskItem>.from(store.tasks);
    if (_sheetSortByPriority) {
      rows.sort((a, b) {
        final p = a.priority.index.compareTo(b.priority.index);
        if (p != 0) return p;
        return a.scheduledDateTime.compareTo(b.scheduledDateTime);
      });
    } else {
      rows.sort((a, b) => a.scheduledDateTime.compareTo(b.scheduledDateTime));
    }

    Widget cell(
      String text,
      double width, {
      bool header = false,
      Color? color,
      Alignment alignment = Alignment.centerLeft,
      VoidCallback? onTap,
    }) {
      return InkWell(
        onTap: onTap,
        child: Container(
          width: width,
          height: header ? 30 : 38,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          alignment: alignment,
          decoration: BoxDecoration(
            color: header ? mx.primary : Colors.transparent,
            border: Border(
              right: BorderSide(color: mx.border, width: 1),
              bottom: BorderSide(color: mx.border, width: 1),
            ),
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MatrixTypography.mono(
              size: header ? 10 : 11,
              weight: header ? FontWeight.w800 : FontWeight.w600,
              color: header ? mx.invertedText : (color ?? mx.textPrimary),
            ),
          ),
        ),
      );
    }

    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '> EXCEL PLANNER SHEET (${rows.length} ROWS) — TAP ANY CELL TO EDIT',
                  style: MatrixTypography.mono(size: 10, color: mx.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              CrtButton(
                label: _sheetSortByPriority ? 'SORT: PRI' : 'SORT: DATE/TIME',
                compact: true,
                onTap: () =>
                    setState(() => _sheetSortByPriority = !_sheetSortByPriority),
              ),
            ],
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Container(
              decoration: BoxDecoration(
                color: mx.canvas,
                border: Border.all(color: mx.borderBright, width: 1.4),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: 44 + 98 + (use24h ? 68 : 88) + 56 + 70 + 90 + 200 + 62,
                  child: Column(
                    children: <Widget>[
                      // Spreadsheet column header row (A..H)
                      Row(
                        children: <Widget>[
                          cell('#', 44, header: true, alignment: Alignment.center),
                          cell('A: DATE', 98, header: true),
                          cell('B: TIME', use24h ? 68 : 88, header: true),
                          cell('C: PRI', 56, header: true, alignment: Alignment.center),
                          cell('D: RECUR', 70, header: true),
                          cell('E: CAT', 90, header: true),
                          cell('F: TASK / DESCRIPTION', 200, header: true),
                          cell('G: OK', 62, header: true, alignment: Alignment.center),
                        ],
                      ),
                      Expanded(
                        child: ListView.builder(
                          itemCount: rows.length + 1,
                          itemBuilder: (context, idx) {
                            if (idx == rows.length) {
                              return InkWell(
                                onTap: () => _openTaskEditor(),
                                child: Container(
                                  height: 38,
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  alignment: Alignment.centerLeft,
                                  color: mx.surfaceAlt,
                                  child: Text(
                                    '+ APPEND NEW SPREADSHEET ROW...',
                                    style: MatrixTypography.mono(
                                      size: 11,
                                      weight: FontWeight.w800,
                                      color: mx.primary,
                                    ),
                                  ),
                                ),
                              );
                            }

                            final t = rows[idx];
                            final priColor = switch (t.priority) {
                              TaskPriority.high => mx.danger,
                              TaskPriority.medium => mx.warning,
                              TaskPriority.low => mx.info,
                            };

                            return Container(
                              color: idx.isEven ? mx.canvas : mx.surface,
                              child: Row(
                                children: <Widget>[
                                  cell(
                                    (idx + 1).toString().padLeft(2, '0'),
                                    44,
                                    color: mx.textMuted,
                                    alignment: Alignment.center,
                                    onTap: () => _openTaskEditor(existing: t),
                                  ),
                                  // Column A: Aligned Date (tap to pick date inline)
                                  cell(
                                    HubFormat.dateIso(t.date),
                                    98,
                                    color: mx.primaryBright,
                                    onTap: () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate: t.date,
                                        firstDate: DateTime(2020),
                                        lastDate: DateTime(2035),
                                      );
                                      if (picked != null) {
                                        await store.updateTask(t.copyWith(date: picked));
                                      }
                                    },
                                  ),
                                  // Column B: Aligned Time (tap to pick time inline)
                                  cell(
                                    HubFormat.hmAligned(t.hour, t.minute, use24h: use24h),
                                    use24h ? 68 : 88,
                                    color: mx.primaryBright,
                                    onTap: () async {
                                      final picked = await showTimePicker(
                                        context: context,
                                        initialTime: TimeOfDay(
                                          hour: t.hour,
                                          minute: t.minute,
                                        ),
                                      );
                                      if (picked != null) {
                                        await store.updateTask(
                                          t.copyWith(
                                            hour: picked.hour,
                                            minute: picked.minute,
                                          ),
                                        );
                                      }
                                    },
                                  ),
                                  // Column C: Priority (tap to cycle HI -> MED -> LOW)
                                  cell(
                                    t.priority.shortTag,
                                    56,
                                    color: priColor,
                                    alignment: Alignment.center,
                                    onTap: () {
                                      final next = TaskPriority.values[
                                          (t.priority.index + 1) %
                                              TaskPriority.values.length];
                                      store.updateTask(t.copyWith(priority: next));
                                    },
                                  ),
                                  // Column D: Recurrence (tap to cycle)
                                  cell(
                                    t.recurrence.shortTag.trim(),
                                    70,
                                    color: mx.info,
                                    onTap: () {
                                      final next = TaskRecurrence.values[
                                          (t.recurrence.index + 1) %
                                              TaskRecurrence.values.length];
                                      store.updateTask(t.copyWith(recurrence: next));
                                    },
                                  ),
                                  // Column E: Category
                                  cell(
                                    t.category,
                                    90,
                                    color: mx.textSecondary,
                                    onTap: () => _openTaskEditor(existing: t),
                                  ),
                                  // Column F: Task title
                                  cell(
                                    t.title,
                                    200,
                                    color: t.isCompleted ? mx.textMuted : mx.textPrimary,
                                    onTap: () => _openTaskEditor(existing: t),
                                  ),
                                  // Column G: Done status
                                  cell(
                                    t.isCompleted ? '[DONE]' : '[OPEN]',
                                    62,
                                    color: t.isCompleted ? mx.primary : mx.textSecondary,
                                    alignment: Alignment.center,
                                    onTap: () => store.toggleTaskComplete(t.id),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Free-Typing Terminal Planner Scratchpad with one-tap Date/Time Auto-Alignment & Sync!
  Widget _buildFreetypeView(BuildContext context) {
    final mx = context.mx;
    final store = widget.store;

    void insertSnippet(String snippet) {
      final sel = _freeCtrl.selection;
      final text = _freeCtrl.text;
      final pos = sel.isValid ? sel.start : text.length;
      final updated = '${text.substring(0, pos)}$snippet${text.substring(pos)}';
      _freeCtrl.value = TextEditingValue(
        text: updated,
        selection: TextSelection.collapsed(offset: pos + snippet.length),
      );
      store.updateSettings(store.settings.copyWith(freetypingText: updated));
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          CrtFrame(
            title: 'FREE-TYPE PLANNER // AUTO-ALIGN ENGINE',
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'TYPE FREELY: "2026-12-25 14:30 [HI!] Buy laptop" OR JUST TEXT — AUTO-ALIGN FORMATS ALL DATES & TIMES!',
                  style: MatrixTypography.mono(size: 10, color: mx.textSecondary),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    CrtButton(
                      label: '+ TIMESTAMP LINE',
                      compact: true,
                      onTap: () {
                        final now = DateTime.now();
                        insertSnippet(
                          '\n[ ] ${HubFormat.dateIso(now)} ${HubFormat.timeAligned(now, use24h: true)} [MED] ',
                        );
                      },
                    ),
                    CrtButton(
                      label: '+ [HI!]',
                      compact: true,
                      onTap: () => insertSnippet('[HI!] '),
                    ),
                    CrtButton(
                      label: 'ALIGN ONLY',
                      compact: true,
                      onTap: () async {
                        final res = await store.alignAndSyncFreetype(
                          _freeCtrl.text,
                          importToTasks: false,
                        );
                        _freeCtrl.text = res.alignedText;
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('> DATES & TIMES ALIGNED CLEANLY.'),
                          ),
                        );
                      },
                    ),
                    CrtButton(
                      label: 'ALIGN & SYNC TASKS',
                      filled: true,
                      compact: true,
                      onTap: () async {
                        final res = await store.alignAndSyncFreetype(
                          _freeCtrl.text,
                          importToTasks: true,
                        );
                        _freeCtrl.text = res.alignedText;
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '> ALIGNED & IMPORTED ${res.importedCount} NEW TASK(S) INTO PLANNER.',
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: mx.canvas,
                border: Border.all(color: mx.borderBright, width: 1.4),
              ),
              padding: const EdgeInsets.all(10),
              child: TextField(
                controller: _freeCtrl,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                style: MatrixTypography.mono(
                  size: 12,
                  color: mx.primaryBright,
                  height: 1.5,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  hintText:
                      '[ ] 2026-12-25 09:00 [HI!] Type your schedule freely...',
                ),
                onChanged: (v) {
                  store.updateSettings(
                    store.settings.copyWith(freetypingText: v),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
