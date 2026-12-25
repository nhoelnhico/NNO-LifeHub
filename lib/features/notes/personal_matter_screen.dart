import 'package:flutter/material.dart';

import '../../core/ascii/ascii_art_catalog.dart';
import '../../core/theme/matrix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/ascii_cutout_picker_sheet.dart';
import '../../core/widgets/crt_frame.dart';
import '../../data/models/lifehub_models.dart';
import '../../data/store/lifehub_store.dart';

/// [02] PERSONAL MATTER — Create Notebooks; EVERY notebook has:
/// 1) GitHub-style Contribution Activity Calendar (Diary view)
/// 2) Rich-Text Notes with tags, full-text search, pinned notes & cutout ASCII art
class PersonalMatterScreen extends StatefulWidget {
  const PersonalMatterScreen({super.key, required this.store});

  final LifeHubStore store;

  @override
  State<PersonalMatterScreen> createState() => _PersonalMatterScreenState();
}

class _PersonalMatterScreenState extends State<PersonalMatterScreen> {
  String? _selectedNotebookId;
  int _subMode = 0; // 0 = GitHub Diary Calendar, 1 = Rich Notes List
  DateTime _selectedDay = DateTime.now();
  String _searchQuery = '';
  String? _selectedTag;

  Notebook get _activeNotebook {
    final nbs = widget.store.notebooks;
    if (nbs.isEmpty) {
      return Notebook(
        id: 'nb_personal',
        name: 'PERSONAL DIARY',
        code: 'DIARY',
        createdAt: DateTime.now(),
      );
    }
    return nbs.firstWhere(
      (n) => n.id == _selectedNotebookId,
      orElse: () => nbs.first,
    );
  }

  Future<void> _createNotebookDialog() async {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '> NEW NOTEBOOK / DIARY',
          style: MatrixTypography.mono(
            size: 13,
            weight: FontWeight.w800,
            color: context.mx.primaryBright,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'NOTEBOOK NAME',
                  hintText: 'e.g. FITNESS LOG',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: codeCtrl,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'SHORT CODE (TAB LABEL)',
                  hintText: 'e.g. FIT',
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'DESCRIPTION',
                  hintText: 'Daily thoughts, goals, etc.',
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
            label: 'CREATE',
            filled: true,
            compact: true,
            onTap: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final code = codeCtrl.text.trim().isEmpty
                  ? name.substring(0, name.length >= 5 ? 5 : name.length)
                  : codeCtrl.text.trim();
              final nb = await widget.store.addNotebook(
                name: name,
                code: code,
                description: descCtrl.text.trim(),
              );
              setState(() => _selectedNotebookId = nb.id);
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openNoteEditor({
    DiaryNote? existing,
    DateTime? defaultDate,
  }) async {
    final mx = context.mx;
    final nb = _activeNotebook;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final contentCtrl = TextEditingController(text: existing?.content ?? '');
    final tagsCtrl = TextEditingController(
      text: existing?.tags.join(', ') ?? '',
    );
    DateTime entryDate = existing?.entryDate ??
        DateTime(
          (defaultDate ?? _selectedDay).year,
          (defaultDate ?? _selectedDay).month,
          (defaultDate ?? _selectedDay).day,
          DateTime.now().hour,
          DateTime.now().minute,
        );
    String mood = existing?.mood ?? 'FOCUSED';
    bool pinned = existing?.isPinned ?? false;
    String? asciiCutout = existing?.asciiCutout;
    bool previewMode = false;
    final use24h = widget.store.settings.use24HourTime;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            void wrapSelection(String prefix, [String suffix = '']) {
              final sel = contentCtrl.selection;
              final txt = contentCtrl.text;
              final start = sel.isValid ? sel.start : txt.length;
              final end = sel.isValid ? sel.end : txt.length;
              final selected = txt.substring(start, end);
              final inserted = '$prefix$selected$suffix';
              final next = txt.replaceRange(start, end, inserted);
              contentCtrl.value = TextEditingValue(
                text: next,
                selection: TextSelection.collapsed(
                  offset: start + prefix.length + selected.length,
                ),
              );
            }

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
                          horizontal: 12,
                          vertical: 9,
                        ),
                        color: mx.primary,
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                '${nb.code} // ${existing == null ? "NEW ENTRY" : "EDIT ENTRY"}',
                                style: MatrixTypography.mono(
                                  size: 11.5,
                                  weight: FontWeight.w800,
                                  color: mx.invertedText,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () =>
                                  setModalState(() => pinned = !pinned),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                child: Icon(
                                  pinned
                                      ? Icons.push_pin
                                      : Icons.push_pin_outlined,
                                  size: 18,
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
                            // Exact Aligned Date & Time bar
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: CrtButton(
                                    label: 'DATE: ${HubFormat.dateIso(entryDate)}',
                                    icon: Icons.calendar_today,
                                    compact: true,
                                    onTap: () async {
                                      final d = await showDatePicker(
                                        context: ctx,
                                        initialDate: entryDate,
                                        firstDate: DateTime(2020),
                                        lastDate: DateTime(2035),
                                      );
                                      if (d != null) {
                                        setModalState(() {
                                          entryDate = DateTime(
                                            d.year,
                                            d.month,
                                            d.day,
                                            entryDate.hour,
                                            entryDate.minute,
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
                                        'TIME: ${HubFormat.timeAligned(entryDate, use24h: use24h)}',
                                    icon: Icons.schedule,
                                    compact: true,
                                    onTap: () async {
                                      final t = await showTimePicker(
                                        context: ctx,
                                        initialTime: TimeOfDay.fromDateTime(entryDate),
                                      );
                                      if (t != null) {
                                        setModalState(() {
                                          entryDate = DateTime(
                                            entryDate.year,
                                            entryDate.month,
                                            entryDate.day,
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
                            TextField(
                              controller: titleCtrl,
                              decoration: const InputDecoration(
                                labelText: 'TITLE',
                                hintText: 'e.g. Daily reflection or project spec',
                              ),
                            ),
                            const SizedBox(height: 8),
                            // Mood selector
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: <Widget>[
                                  Text(
                                    'MOOD: ',
                                    style: MatrixTypography.mono(
                                      size: 10,
                                      color: mx.textSecondary,
                                    ),
                                  ),
                                  ...LifeHubStore.diaryMoods.map(
                                    (m) => Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: InkWell(
                                        onTap: () =>
                                            setModalState(() => mood = m),
                                        child: CrtTag(
                                          label: m,
                                          filled: mood == m,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            // Rich-Text Formatting Toolbar + Preview toggle
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: <Widget>[
                                        _fmtBtn(ctx, 'B', () => wrapSelection('**', '**')),
                                        _fmtBtn(ctx, 'I', () => wrapSelection('_', '_')),
                                        _fmtBtn(ctx, 'H1', () => wrapSelection('\n# ')),
                                        _fmtBtn(ctx, '[ ]', () => wrapSelection('\n- [ ] ')),
                                        _fmtBtn(ctx, '>', () => wrapSelection('\n> ')),
                                        _fmtBtn(
                                          ctx,
                                          'NOW',
                                          () => wrapSelection(
                                            '[${HubFormat.dateTimeAligned(DateTime.now(), use24h: use24h)}] ',
                                          ),
                                        ),
                                        _fmtBtn(ctx, 'ASCII+', () async {
                                          final picked =
                                              await AsciiCutoutPickerSheet.show(
                                            ctx,
                                            initialAscii: asciiCutout ??
                                                AsciiArtCatalog.byId('laptop').art,
                                          );
                                          if (picked != null) {
                                            setModalState(
                                              () => asciiCutout = picked.asciiArt,
                                            );
                                          }
                                        }),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                CrtButton(
                                  label: previewMode ? 'EDIT' : 'PREVIEW',
                                  compact: true,
                                  onTap: () => setModalState(
                                    () => previewMode = !previewMode,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (previewMode)
                              Container(
                                constraints: const BoxConstraints(minHeight: 160),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: mx.canvas,
                                  border: Border.all(color: mx.borderBright),
                                ),
                                child: _RichTerminalMarkdownView(
                                  content: contentCtrl.text,
                                ),
                              )
                            else
                              TextField(
                                controller: contentCtrl,
                                maxLines: 8,
                                style: MatrixTypography.mono(
                                  size: 12.5,
                                  height: 1.45,
                                  color: mx.textPrimary,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'RICH NOTE / DIARY BODY',
                                  alignLabelWithHint: true,
                                  hintText:
                                      '# Heading, **bold**, _italic_, - [ ] task, > quote...',
                                ),
                              ),
                            if (asciiCutout != null) ...<Widget>[
                              const SizedBox(height: 10),
                              Stack(
                                children: <Widget>[
                                  CrtAsciiCutoutBox(
                                    asciiArt: asciiCutout!,
                                    label: 'ATTACHED CUTOUT',
                                    height: 130,
                                  ),
                                  Positioned(
                                    right: 6,
                                    bottom: 6,
                                    child: CrtButton(
                                      label: 'REMOVE',
                                      danger: true,
                                      compact: true,
                                      onTap: () => setModalState(
                                        () => asciiCutout = null,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 10),
                            TextField(
                              controller: tagsCtrl,
                              decoration: const InputDecoration(
                                labelText: 'TAGS (COMMA SEPARATED)',
                                hintText: 'goals, diary, work',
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
                                  await widget.store.deleteNote(existing.id);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                },
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: CrtButton(
                                label: 'SAVE ENTRY',
                                icon: Icons.save_outlined,
                                filled: true,
                                onTap: () async {
                                  final title = titleCtrl.text.trim();
                                  final body = contentCtrl.text.trim();
                                  if (title.isEmpty && body.isEmpty) return;
                                  final tags = tagsCtrl.text
                                      .split(',')
                                      .map((e) => e.trim().toLowerCase())
                                      .where((e) => e.isNotEmpty)
                                      .toSet()
                                      .toList();
                                  final note = DiaryNote(
                                    id: existing?.id ?? '',
                                    notebookId: nb.id,
                                    title: title.isEmpty
                                        ? 'LOG // ${HubFormat.dateIso(entryDate)}'
                                        : title.toUpperCase(),
                                    content: body,
                                    entryDate: entryDate,
                                    updatedAt: DateTime.now(),
                                    tags: tags,
                                    isPinned: pinned,
                                    mood: mood,
                                    asciiCutout: asciiCutout,
                                  );
                                  await widget.store.addOrUpdateNote(note);
                                  setState(() => _selectedDay = entryDate);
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

  Widget _fmtBtn(BuildContext context, String label, VoidCallback onTap) {
    final mx = context.mx;
    return Padding(
      padding: const EdgeInsets.only(right: 5),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: mx.canvas,
            border: Border.all(color: mx.border),
          ),
          child: Text(
            label,
            style: MatrixTypography.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: mx.primaryBright,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    final store = widget.store;
    final nb = _activeNotebook;
    final nbNotes = store.notesForNotebook(nb.id);

    return Column(
      children: <Widget>[
        // Notebook Folder Shelf
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: mx.surface,
            border: Border(bottom: BorderSide(color: mx.border)),
          ),
          child: Column(
            children: <Widget>[
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: <Widget>[
                    ...store.notebooks.map((item) {
                      final active = item.id == nb.id;
                      final count = store.notesForNotebook(item.id).length;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: GestureDetector(
                          onTap: () => setState(() {
                            _selectedNotebookId = item.id;
                            _selectedTag = null;
                          }),
                          onLongPress: store.notebooks.length > 1
                              ? () => _confirmDeleteNotebook(item)
                              : null,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: active ? mx.primary : mx.canvas,
                              border: Border.all(
                                color: active ? mx.primaryBright : mx.border,
                                width: 1.3,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '[${item.code}] ($count)',
                              style: MatrixTypography.mono(
                                size: 10.5,
                                weight: FontWeight.w800,
                                color: active ? mx.invertedText : mx.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                    CrtButton(
                      label: '+ NOTEBOOK',
                      compact: true,
                      onTap: _createNotebookDialog,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CrtSegmentedBar<int>(
                      selected: _subMode,
                      onSelected: (v) => setState(() => _subMode = v),
                      items: const <(int, String)>[
                        (0, 'DIARY HEATMAP'),
                        (1, 'RICH NOTES'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  CrtButton(
                    label: '+ WRITE',
                    filled: true,
                    compact: true,
                    onTap: () => _openNoteEditor(defaultDate: _selectedDay),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: _subMode == 0
              ? _buildGitHubDiaryCalendar(context, nb, nbNotes)
              : _buildRichNotesList(context, nb, nbNotes),
        ),
      ],
    );
  }

  Future<void> _confirmDeleteNotebook(Notebook nb) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '> DELETE NOTEBOOK "${nb.name}"?',
          style: MatrixTypography.mono(size: 13, weight: FontWeight.w800),
        ),
        content: Text(
          'All diary entries & notes inside this notebook will be removed.',
          style: MatrixTypography.mono(size: 11.5),
        ),
        actions: <Widget>[
          CrtButton(
            label: 'CANCEL',
            compact: true,
            onTap: () => Navigator.pop(ctx, false),
          ),
          CrtButton(
            label: 'DELETE',
            danger: true,
            compact: true,
            onTap: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.store.deleteNotebook(nb.id);
      setState(() => _selectedNotebookId = null);
    }
  }

  /// Authentic GitHub-Style Activity Contribution Grid inside EACH Notebook!
  Widget _buildGitHubDiaryCalendar(
    BuildContext context,
    Notebook nb,
    List<DiaryNote> allNotes,
  ) {
    final mx = context.mx;
    final store = widget.store;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final heatmap = store.notebookActivityHeatmap(nb.id);
    final streak = store.notebookStreakDays(nb.id, now);
    final use24h = store.settings.use24HourTime;

    // Build 18 weeks ending at the current week's Sunday so grid aligns cleanly (Mon..Sun rows)
    const totalWeeks = 18;
    final endOfThisWeek = today.add(Duration(days: 7 - today.weekday));
    final gridStart =
        endOfThisWeek.subtract(const Duration(days: totalWeeks * 7 - 1));

    final selectedKey = HubFormat.dayKey(_selectedDay);
    final selectedDayNotes = allNotes
        .where((n) => HubFormat.dayKey(n.entryDate) == selectedKey)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        CrtFrame(
          title: '${nb.name} // GITHUB ACTIVITY CALENDAR',
          invertedHeader: true,
          trailing: Text(
            'STREAK: ${streak.toString().padLeft(2, '0')}D',
            style: MatrixTypography.mono(
              size: 10.5,
              weight: FontWeight.w800,
              color: mx.invertedText,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (nb.description.isNotEmpty) ...<Widget>[
                Text(
                  '> ${nb.description}',
                  style: MatrixTypography.mono(size: 10.5, color: mx.textSecondary),
                ),
                const SizedBox(height: 8),
              ],
              // GitHub Contribution Matrix Grid
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Left weekday labels (aligned with 7 rows)
                  Padding(
                    padding: const EdgeInsets.only(top: 16, right: 6),
                    child: Column(
                      children: const <String>['M', 'T', 'W', 'T', 'F', 'S', 'S']
                          .asMap()
                          .entries
                          .map((e) {
                        final show = e.key == 0 || e.key == 2 || e.key == 4 || e.key == 6;
                        return SizedBox(
                          height: 16,
                          child: Center(
                            child: Text(
                              show ? e.value : '',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  // Horizontally scrollable week columns
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      reverse: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          // Month labels row
                          Row(
                            children: List<Widget>.generate(totalWeeks, (w) {
                              final weekStart =
                                  gridStart.add(Duration(days: w * 7));
                              final prevWeekStart = w > 0
                                  ? gridStart.add(Duration(days: (w - 1) * 7))
                                  : null;
                              final showMonth = prevWeekStart == null ||
                                  weekStart.month != prevWeekStart.month;
                              const months = <String>[
                                'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
                                'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
                              ];
                              return SizedBox(
                                width: 16,
                                height: 14,
                                child: showMonth
                                    ? OverflowBox(
                                        maxWidth: 32,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          months[weekStart.month - 1],
                                          style: MatrixTypography.mono(
                                            size: 8.5,
                                            color: mx.textSecondary,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                      )
                                    : null,
                              );
                            }),
                          ),
                          const SizedBox(height: 2),
                          // 7 rows x totalWeeks columns of GitHub activity boxes!
                          Row(
                            children: List<Widget>.generate(totalWeeks, (w) {
                              return Column(
                                children: List<Widget>.generate(7, (d) {
                                  final cellDate =
                                      gridStart.add(Duration(days: w * 7 + d));
                                  final isFuture = cellDate.isAfter(today);
                                  final key = HubFormat.dayKey(cellDate);
                                  final level = isFuture ? 0 : (heatmap[key] ?? 0);
                                  final isSelected = key == selectedKey;
                                  return GestureDetector(
                                    onTap: isFuture
                                        ? null
                                        : () => setState(
                                              () => _selectedDay = cellDate,
                                            ),
                                    child: Container(
                                      width: 13,
                                      height: 13,
                                      margin: const EdgeInsets.all(1.5),
                                      decoration: BoxDecoration(
                                        color: isFuture
                                            ? Colors.transparent
                                            : mx.heatmapLevels[level.clamp(0, 4)],
                                        borderRadius: BorderRadius.circular(2),
                                        border: Border.all(
                                          color: isSelected
                                              ? mx.primaryBright
                                              : isFuture
                                                  ? mx.border.withValues(alpha: 0.25)
                                                  : mx.border.withValues(alpha: 0.7),
                                          width: isSelected ? 1.8 : 0.8,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              );
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Legend + stats footer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'TOTAL: ${allNotes.length} LOGS  |  ACTIVE DAYS: ${heatmap.length}',
                    style: MatrixTypography.mono(size: 9.5, color: mx.textSecondary),
                  ),
                  Row(
                    children: <Widget>[
                      Text(
                        'LESS ',
                        style: MatrixTypography.mono(size: 8.5, color: mx.textMuted),
                      ),
                      for (final c in mx.heatmapLevels)
                        Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.symmetric(horizontal: 1.5),
                          decoration: BoxDecoration(
                            color: c,
                            border: Border.all(color: mx.border, width: 0.6),
                            borderRadius: BorderRadius.circular(1.5),
                          ),
                        ),
                      Text(
                        ' MORE',
                        style: MatrixTypography.mono(size: 8.5, color: mx.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Selected Day Diary Inspector
        CrtSectionHeader(
          title:
              'DIARY // ${HubFormat.weekdayShort(_selectedDay)} ${HubFormat.dateIso(_selectedDay)}',
          actionLabel: '+ LOG THIS DAY',
          onAction: () => _openNoteEditor(defaultDate: _selectedDay),
        ),
        if (selectedDayNotes.isEmpty)
          CrtFrame(
            child: Column(
              children: <Widget>[
                Text(
                  '> NO DIARY ENTRIES RECORDED FOR ${HubFormat.dateIso(_selectedDay)}.',
                  style: MatrixTypography.mono(size: 11.5, color: mx.textMuted),
                ),
                const SizedBox(height: 10),
                CrtButton(
                  label: '+ WRITE ENTRY FOR ${HubFormat.dateIso(_selectedDay)}',
                  filled: true,
                  onTap: () => _openNoteEditor(defaultDate: _selectedDay),
                ),
              ],
            ),
          )
        else
          ...selectedDayNotes.map(
            (n) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _noteCard(context, n, use24h),
            ),
          ),
      ],
    );
  }

  Widget _buildRichNotesList(
    BuildContext context,
    Notebook nb,
    List<DiaryNote> allNotes,
  ) {
    final mx = context.mx;
    final use24h = widget.store.settings.use24HourTime;

    final allTags = <String>{
      for (final n in allNotes) ...n.tags,
    }.toList()
      ..sort();

    final filtered = allNotes.where((n) {
      if (_selectedTag != null && !n.tags.contains(_selectedTag)) return false;
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        return n.title.toLowerCase().contains(q) ||
            n.content.toLowerCase().contains(q) ||
            n.tags.any((t) => t.toLowerCase().contains(q));
      }
      return true;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        TextField(
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search, size: 18),
            hintText: 'SEARCH TITLE, BODY OR #TAG...',
          ),
        ),
        if (allTags.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: () => setState(() => _selectedTag = null),
                    child: CrtTag(
                      label: 'ALL (${allNotes.length})',
                      filled: _selectedTag == null,
                    ),
                  ),
                ),
                ...allTags.map(
                  (tag) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      onTap: () => setState(
                        () => _selectedTag = _selectedTag == tag ? null : tag,
                      ),
                      child: CrtTag(
                        label: '#$tag',
                        filled: _selectedTag == tag,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 10),
        if (filtered.isEmpty)
          CrtFrame(
            child: Text(
              '> NO NOTES MATCH YOUR FILTER.',
              style: MatrixTypography.mono(size: 11.5, color: mx.textMuted),
            ),
          )
        else
          ...filtered.map(
            (n) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _noteCard(context, n, use24h),
            ),
          ),
      ],
    );
  }

  Widget _noteCard(BuildContext context, DiaryNote note, bool use24h) {
    final mx = context.mx;
    return InkWell(
      onTap: () => _openNoteEditor(existing: note),
      child: CrtFrame(
        title: note.title,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (note.isPinned)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: CrtTag(label: 'PIN', filled: true, color: mx.primary),
              ),
            CrtTag(label: note.mood, color: mx.info),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  HubFormat.dateTimeAligned(note.entryDate, use24h: use24h),
                  style: MatrixTypography.mono(
                    size: 10.5,
                    weight: FontWeight.w700,
                    color: mx.primaryBright,
                  ),
                ),
                InkWell(
                  onTap: () => widget.store.togglePinNote(note.id),
                  child: Text(
                    note.isPinned ? '[UNPIN]' : '[PIN]',
                    style: MatrixTypography.mono(size: 10, color: mx.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _RichTerminalMarkdownView(content: note.content, maxLines: 6),
            if (note.asciiCutout != null) ...<Widget>[
              const SizedBox(height: 8),
              CrtAsciiCutoutBox(
                asciiArt: note.asciiCutout!,
                label: 'ASCII CUTOUT',
                height: 115,
              ),
            ],
            if (note.tags.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: note.tags
                    .map((t) => CrtTag(label: '#$t', color: mx.textSecondary))
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Clean rich-text terminal renderer supporting `# Headings`, `- [x]` checklists,
/// `> quotes`, `**bold**`, and `_italic_`.
class _RichTerminalMarkdownView extends StatelessWidget {
  const _RichTerminalMarkdownView({
    required this.content,
    this.maxLines,
  });

  final String content;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    var lines = content.split('\n');
    final truncated = maxLines != null && lines.length > maxLines!;
    if (truncated) {
      lines = lines.take(maxLines!).toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (final line in lines) _renderLine(context, line, mx),
        if (truncated)
          Text(
            '... [TAP TO READ FULL ENTRY]',
            style: MatrixTypography.mono(size: 10, color: mx.primary),
          ),
      ],
    );
  }

  Widget _renderLine(BuildContext context, String raw, MatrixPalette mx) {
    final trimmed = raw.trimLeft();
    if (trimmed.isEmpty) return const SizedBox(height: 5);

    if (trimmed.startsWith('# ')) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4, top: 2),
        child: Text(
          trimmed.substring(2).toUpperCase(),
          style: MatrixTypography.mono(
            size: 13.5,
            weight: FontWeight.w800,
            color: mx.primaryBright,
          ),
        ),
      );
    }

    if (trimmed.startsWith('> ')) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.only(left: 8, top: 2, bottom: 2),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: mx.primary, width: 2.5)),
        ),
        child: Text(
          trimmed.substring(2),
          style: MatrixTypography.mono(
            size: 11.5,
            color: mx.info,
          ).copyWith(fontStyle: FontStyle.italic),
        ),
      );
    }

    if (trimmed.startsWith('- [x] ') || trimmed.startsWith('- [X] ')) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Text(
          '[X] ${trimmed.substring(6)}',
          style: MatrixTypography.mono(
            size: 11.5,
            color: mx.textMuted,
          ).copyWith(decoration: TextDecoration.lineThrough),
        ),
      );
    }

    if (trimmed.startsWith('- [ ] ')) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Text(
          '[ ] ${trimmed.substring(6)}',
          style: MatrixTypography.mono(
            size: 11.5,
            color: mx.primaryBright,
          ),
        ),
      );
    }

    // Inline **bold** and _italic_ spans
    final spans = <TextSpan>[];
    final tokenRe = RegExp(r'(\*\*[^*]+\*\*|_[^_]+_)');
    int last = 0;
    for (final m in tokenRe.allMatches(raw)) {
      if (m.start > last) {
        spans.add(TextSpan(text: raw.substring(last, m.start)));
      }
      final tok = m.group(0)!;
      if (tok.startsWith('**')) {
        spans.add(
          TextSpan(
            text: tok.substring(2, tok.length - 2),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: mx.primaryBright,
            ),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: tok.substring(1, tok.length - 1),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      }
      last = m.end;
    }
    if (last < raw.length) {
      spans.add(TextSpan(text: raw.substring(last)));
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: RichText(
        text: TextSpan(
          style: MatrixTypography.mono(size: 12, color: mx.textPrimary),
          children: spans,
        ),
      ),
    );
  }
}
