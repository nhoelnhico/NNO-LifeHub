import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/ascii/ascii_art_catalog.dart';
import '../../core/utils/formatters.dart';
import '../models/lifehub_models.dart';

/// Central offline-first local vault & reactive state container for NNO-LifeHub.
class LifeHubStore extends ChangeNotifier {
  LifeHubStore({this.inMemoryOnly = false});

  final bool inMemoryOnly;

  bool _isLoading = true;
  bool get isLoading => _isLoading;

  AppSettings _settings = const AppSettings();
  AppSettings get settings => _settings;

  List<TaskItem> _tasks = <TaskItem>[];
  List<TaskItem> get tasks => List<TaskItem>.unmodifiable(_tasks);

  List<Notebook> _notebooks = <Notebook>[];
  List<Notebook> get notebooks => List<Notebook>.unmodifiable(_notebooks);

  List<DiaryNote> _notes = <DiaryNote>[];
  List<DiaryNote> get notes => List<DiaryNote>.unmodifiable(_notes);

  List<TransactionItem> _transactions = <TransactionItem>[];
  List<TransactionItem> get transactions =>
      List<TransactionItem>.unmodifiable(_transactions);

  Map<String, double> _categoryBudgets = <String, double>{};
  Map<String, double> get categoryBudgets =>
      Map<String, double>.unmodifiable(_categoryBudgets);

  List<WishlistGoal> _goals = <WishlistGoal>[];
  List<WishlistGoal> get goals => List<WishlistGoal>.unmodifiable(_goals);

  List<BillItem> _bills = <BillItem>[];
  List<BillItem> get bills => List<BillItem>.unmodifiable(_bills);

  static const List<String> expenseCategories = <String>[
    'FOOD',
    'BILLS',
    'TRANSPORT',
    'SHOPPING',
    'HEALTH',
    'ENTERTAINMENT',
    'SAVINGS',
    'OTHER',
  ];

  static const List<String> incomeCategories = <String>[
    'SALARY',
    'FREELANCE',
    'BONUS',
    'INVESTMENT',
    'OTHER',
  ];

  static const List<String> taskCategories = <String>[
    'PERSONAL',
    'WORK',
    'FINANCE',
    'HEALTH',
    'STUDY',
    'ERRAND',
  ];

  static const List<String> diaryMoods = <String>[
    'FOCUSED',
    'CALM',
    'HYPED',
    'GRATEFUL',
    'TIRED',
    'REFLECTIVE',
  ];

  String _genId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${math.Random().nextInt(999)}';

  Future<File> _vaultFile() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}nno_lifehub_vault_v1.json');
  }

  Future<Directory> _backupsDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final bDir = Directory('${dir.path}${Platform.pathSeparator}backups');
    if (!await bDir.exists()) {
      await bDir.create(recursive: true);
    }
    return bDir;
  }

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    if (inMemoryOnly) {
      _seedDemoData();
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      final file = await _vaultFile();
      if (await file.exists()) {
        final raw = await file.readAsString();
        _loadFromJsonString(raw);
      } else {
        _seedDemoData();
        await _persist();
      }
    } catch (_) {
      _seedDemoData();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _persist() async {
    if (inMemoryOnly) return;
    try {
      final file = await _vaultFile();
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(exportJson());
      await tmp.rename(file.path);
    } catch (_) {
      // Non-fatal fallback
    }
  }

  String exportJson() {
    final payload = <String, dynamic>{
      'app': 'NNO-LifeHub',
      'schemaVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': _settings.toJson(),
      'tasks': _tasks.map((e) => e.toJson()).toList(),
      'notebooks': _notebooks.map((e) => e.toJson()).toList(),
      'notes': _notes.map((e) => e.toJson()).toList(),
      'transactions': _transactions.map((e) => e.toJson()).toList(),
      'categoryBudgets': _categoryBudgets,
      'goals': _goals.map((e) => e.toJson()).toList(),
      'bills': _bills.map((e) => e.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  String exportLedgerCsv() {
    final buf = StringBuffer();
    buf.writeln('DATE,TIME,TYPE,CATEGORY,TITLE,AMOUNT_PHP,NOTE');
    final sorted = List<TransactionItem>.from(_transactions)
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    for (final t in sorted) {
      final date = HubFormat.dateIso(t.dateTime);
      final time = HubFormat.timeAligned(t.dateTime, use24h: true);
      final type = t.isIncome ? 'INCOME' : 'EXPENSE';
      final title = '"${t.title.replaceAll('"', '""')}"';
      final note = '"${t.note.replaceAll('"', '""')}"';
      buf.writeln('$date,$time,$type,${t.category},$title,${t.amount.toStringAsFixed(2)},$note');
    }
    return buf.toString();
  }

  Future<File> saveBackupSnapshot() async {
    final bDir = await _backupsDir();
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    final file = File('${bDir.path}${Platform.pathSeparator}nno_lifehub_backup_$stamp.json');
    await file.writeAsString(exportJson());
    return file;
  }

  Future<File> saveCsvExportFile() async {
    final bDir = await _backupsDir();
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
    final file = File('${bDir.path}${Platform.pathSeparator}nno_lifehub_ledger_$stamp.csv');
    await file.writeAsString(exportLedgerCsv());
    return file;
  }

  Future<List<File>> listSavedBackups() async {
    if (inMemoryOnly) return <File>[];
    final bDir = await _backupsDir();
    final files = bDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList()
      ..sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  Future<bool> importFromJsonString(String rawJson) async {
    try {
      _loadFromJsonString(rawJson);
      await _persist();
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _loadFromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    _settings = AppSettings.fromJson(
      (decoded['settings'] as Map<String, dynamic>?) ?? <String, dynamic>{},
    );
    _tasks = (decoded['tasks'] as List<dynamic>? ?? const <dynamic>[])
        .map((e) => TaskItem.fromJson(e as Map<String, dynamic>))
        .toList();
    _notebooks = (decoded['notebooks'] as List<dynamic>? ?? const <dynamic>[])
        .map((e) => Notebook.fromJson(e as Map<String, dynamic>))
        .toList();
    _notes = (decoded['notes'] as List<dynamic>? ?? const <dynamic>[])
        .map((e) => DiaryNote.fromJson(e as Map<String, dynamic>))
        .toList();
    _transactions =
        (decoded['transactions'] as List<dynamic>? ?? const <dynamic>[])
            .map((e) => TransactionItem.fromJson(e as Map<String, dynamic>))
            .toList();
    final rawBudgets =
        (decoded['categoryBudgets'] as Map<String, dynamic>?) ?? <String, dynamic>{};
    _categoryBudgets = rawBudgets.map(
      (k, v) => MapEntry(k, (v as num).toDouble()),
    );
    _goals = (decoded['goals'] as List<dynamic>? ?? const <dynamic>[])
        .map((e) => WishlistGoal.fromJson(e as Map<String, dynamic>))
        .toList();
    _bills = (decoded['bills'] as List<dynamic>? ?? const <dynamic>[])
        .map((e) => BillItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> resetToDemoData() async {
    _seedDemoData();
    await _persist();
    notifyListeners();
  }

  Future<void> clearAllData() async {
    _tasks = <TaskItem>[];
    _notebooks = <Notebook>[
      Notebook(
        id: 'nb_personal',
        name: 'PERSONAL DIARY',
        code: 'DIARY',
        description: 'Daily journal & reflections',
        createdAt: DateTime.now(),
      ),
    ];
    _notes = <DiaryNote>[];
    _transactions = <TransactionItem>[];
    _categoryBudgets = <String, double>{
      'FOOD': 8000,
      'BILLS': 7000,
      'TRANSPORT': 3500,
      'SHOPPING': 4000,
      'HEALTH': 2500,
      'ENTERTAINMENT': 2000,
      'OTHER': 1000,
    };
    _goals = <WishlistGoal>[];
    _bills = <BillItem>[];
    _settings = _settings.copyWith(freetypingText: '');
    await _persist();
    notifyListeners();
  }

  // ==================== SECURITY / PIN / PASSWORD ====================

  static String hashSecret(String raw) {
    final bytes = utf8.encode('NNO_LIFEHUB_SALT_V1::$raw');
    return sha256.convert(bytes).toString();
  }

  bool verifySecret(String attempt) {
    if (!_settings.lockEnabled || _settings.lockHash == null) return true;
    return hashSecret(attempt) == _settings.lockHash;
  }

  Future<void> configureLock({
    required bool enabled,
    required bool isPassword,
    String? newSecret,
  }) async {
    if (!enabled) {
      _settings = _settings.copyWith(
        lockEnabled: false,
        clearLockHash: true,
      );
    } else if (newSecret != null && newSecret.isNotEmpty) {
      _settings = _settings.copyWith(
        lockEnabled: true,
        lockIsPassword: isPassword,
        lockHash: hashSecret(newSecret),
      );
    }
    await _persist();
    notifyListeners();
  }

  // ==================== SETTINGS ====================

  Future<void> updateSettings(AppSettings updated) async {
    _settings = updated;
    await _persist();
    notifyListeners();
  }

  // ==================== TASKS / PLANNER ====================

  List<TaskItem> tasksForDay(DateTime day) {
    final target = DateTime(day.year, day.month, day.day);
    final result = <TaskItem>[];
    for (final t in _tasks) {
      final tDay = DateTime(t.date.year, t.date.month, t.date.day);
      final sameDay = tDay == target;
      final recursToday = !target.isBefore(tDay) &&
          ((t.recurrence == TaskRecurrence.daily) ||
              (t.recurrence == TaskRecurrence.weekly &&
                  tDay.weekday == target.weekday) ||
              (t.recurrence == TaskRecurrence.monthly &&
                  tDay.day == target.day));
      if (sameDay || recursToday) {
        result.add(t);
      }
    }
    result.sort((a, b) {
      final timeCmp = (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute);
      if (timeCmp != 0) return timeCmp;
      return a.priority.index.compareTo(b.priority.index);
    });
    return result;
  }

  Future<void> addTask(TaskItem task) async {
    _tasks = <TaskItem>[
      ..._tasks,
      task.id.isEmpty ? task.copyWith(id: _genId('tsk')) : task,
    ];
    await _persist();
    notifyListeners();
  }

  Future<void> updateTask(TaskItem task) async {
    _tasks = _tasks.map((t) => t.id == task.id ? task : t).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> toggleTaskComplete(String id) async {
    _tasks = _tasks.map((t) {
      if (t.id != id) return t;
      return t.copyWith(isCompleted: !t.isCompleted);
    }).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    _tasks = _tasks.where((t) => t.id != id).toList();
    await _persist();
    notifyListeners();
  }

  /// Parses & aligns free-typed planner text and optionally imports lines with dates/times.
  Future<({String alignedText, int importedCount})> alignAndSyncFreetype(
    String rawText, {
    required bool importToTasks,
  }) async {
    final now = DateTime.now();
    final todayIso = HubFormat.dateIso(now);
    final lines = rawText.split('\n');
    final aligned = <String>[];
    int imported = 0;

    final lineRe = RegExp(
      r'^\s*(?:[-*]\s*(?:\[([ xX])\]\s*)?)?(?:(\d{4}-\d{2}-\d{2})\s+)?(?:(\d{1,2}:\d{2})\s+)?(?:\[(HI!?|HIGH|MED|MD|LOW|LO)\]\s*)?(.+?)\s*$',
      caseSensitive: false,
    );

    for (final line in lines) {
      if (line.trim().isEmpty) {
        aligned.add('');
        continue;
      }
      if (line.trimLeft().startsWith('#') || line.trimLeft().startsWith('//')) {
        aligned.add(line.trim());
        continue;
      }

      final m = lineRe.firstMatch(line);
      if (m == null) {
        aligned.add(line);
        continue;
      }

      final check = (m.group(1) ?? ' ').toLowerCase() == 'x';
      final dateStr = m.group(2) ?? todayIso;
      final rawTime = m.group(3) ?? '09:00';
      final timeParts = rawTime.split(':');
      final hh = (int.tryParse(timeParts[0]) ?? 9).clamp(0, 23);
      final mm = (int.tryParse(timeParts[1]) ?? 0).clamp(0, 59);
      final alignedTime =
          '${hh.toString().padLeft(2, '0')}:${mm.toString().padLeft(2, '0')}';

      final priRaw = (m.group(4) ?? 'MED').toUpperCase();
      final TaskPriority pri;
      if (priRaw.startsWith('H')) {
        pri = TaskPriority.high;
      } else if (priRaw.startsWith('L')) {
        pri = TaskPriority.low;
      } else {
        pri = TaskPriority.medium;
      }

      final title = m.group(5)!.trim();
      final box = check ? '[x]' : '[ ]';
      aligned.add('$box $dateStr $alignedTime [${pri.shortTag}] $title');

      if (importToTasks && title.isNotEmpty) {
        final parsedDate = HubFormat.tryParseIsoDate(dateStr) ?? now;
        final exists = _tasks.any(
          (t) =>
              t.title.toLowerCase() == title.toLowerCase() &&
              HubFormat.dayKey(t.date) == HubFormat.dayKey(parsedDate) &&
              t.hour == hh &&
              t.minute == mm,
        );
        if (!exists) {
          _tasks = <TaskItem>[
            ..._tasks,
            TaskItem(
              id: _genId('tsk'),
              title: title,
              date: parsedDate,
              hour: hh,
              minute: mm,
              priority: pri,
              isCompleted: check,
              category: 'PERSONAL',
            ),
          ];
          imported++;
        }
      }
    }

    final resultText = aligned.join('\n');
    _settings = _settings.copyWith(freetypingText: resultText);
    await _persist();
    notifyListeners();
    return (alignedText: resultText, importedCount: imported);
  }

  // ==================== NOTEBOOKS & DIARY / NOTES ====================

  Future<Notebook> addNotebook({
    required String name,
    required String code,
    String description = '',
  }) async {
    final nb = Notebook(
      id: _genId('nb'),
      name: name.trim().toUpperCase(),
      code: code.trim().toUpperCase(),
      description: description.trim(),
      createdAt: DateTime.now(),
    );
    _notebooks = <Notebook>[..._notebooks, nb];
    await _persist();
    notifyListeners();
    return nb;
  }

  Future<void> deleteNotebook(String notebookId) async {
    if (_notebooks.length <= 1) return;
    _notebooks = _notebooks.where((n) => n.id != notebookId).toList();
    _notes = _notes.where((n) => n.notebookId != notebookId).toList();
    await _persist();
    notifyListeners();
  }

  List<DiaryNote> notesForNotebook(String notebookId) {
    final list = _notes.where((n) => n.notebookId == notebookId).toList();
    list.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return b.entryDate.compareTo(a.entryDate);
    });
    return list;
  }

  /// GitHub-style contribution heatmap map for a specific notebook:
  /// maps "YYYY-MM-DD" -> intensity level (1..4) based on entry count & words.
  Map<String, int> notebookActivityHeatmap(String notebookId) {
    final wordCountByDay = <String, int>{};
    final entryCountByDay = <String, int>{};
    for (final n in _notes.where((n) => n.notebookId == notebookId)) {
      final key = HubFormat.dayKey(n.entryDate);
      entryCountByDay[key] = (entryCountByDay[key] ?? 0) + 1;
      final words = n.content.trim().isEmpty
          ? 0
          : n.content.trim().split(RegExp(r'\s+')).length;
      wordCountByDay[key] = (wordCountByDay[key] ?? 0) + words;
    }

    final levels = <String, int>{};
    for (final entry in entryCountByDay.entries) {
      final count = entry.value;
      final words = wordCountByDay[entry.key] ?? 0;
      if (count >= 3 || words >= 120) {
        levels[entry.key] = 4;
      } else if (count >= 2 || words >= 60) {
        levels[entry.key] = 3;
      } else if (words >= 20) {
        levels[entry.key] = 2;
      } else {
        levels[entry.key] = 1;
      }
    }
    return levels;
  }

  /// Computes consecutive active diary days ending today (or yesterday) for a notebook.
  int notebookStreakDays(String notebookId, DateTime now) {
    final heatmap = notebookActivityHeatmap(notebookId);
    if (heatmap.isEmpty) return 0;
    DateTime cursor = DateTime(now.year, now.month, now.day);
    if (!heatmap.containsKey(HubFormat.dayKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    int streak = 0;
    while (heatmap.containsKey(HubFormat.dayKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Future<void> addOrUpdateNote(DiaryNote note) async {
    final idx = _notes.indexWhere((n) => n.id == note.id);
    if (idx >= 0) {
      final copy = List<DiaryNote>.from(_notes);
      copy[idx] = note;
      _notes = copy;
    } else {
      _notes = <DiaryNote>[
        note.id.isEmpty ? note.copyWith(id: _genId('note')) : note,
        ..._notes,
      ];
    }
    await _persist();
    notifyListeners();
  }

  Future<void> togglePinNote(String id) async {
    _notes = _notes.map((n) {
      if (n.id != id) return n;
      return n.copyWith(isPinned: !n.isPinned);
    }).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> deleteNote(String id) async {
    _notes = _notes.where((n) => n.id != id).toList();
    await _persist();
    notifyListeners();
  }

  // ==================== BUDGET TRACKER (PHP ₱) ====================

  List<TransactionItem> transactionsForMonth(int year, int month) {
    final list = _transactions
        .where((t) => t.dateTime.year == year && t.dateTime.month == month)
        .toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    return list;
  }

  double monthlyIncome(int year, int month) => transactionsForMonth(year, month)
      .where((t) => t.isIncome)
      .fold<double>(0.0, (sum, t) => sum + t.amount);

  double monthlyExpenses(int year, int month) =>
      transactionsForMonth(year, month)
          .where((t) => !t.isIncome)
          .fold<double>(0.0, (sum, t) => sum + t.amount);

  Map<String, double> monthlySpendByCategory(int year, int month) {
    final map = <String, double>{};
    for (final t in transactionsForMonth(year, month).where((t) => !t.isIncome)) {
      map[t.category] = (map[t.category] ?? 0.0) + t.amount;
    }
    return map;
  }

  /// Total monthly recurring bills commitment (normalized to monthly PHP).
  double get monthlyBillsTotal => _bills.fold<double>(
        0.0,
        (sum, b) => sum + b.amount * b.cycle.monthlyMultiplier,
      );

  /// Planned monthly savings room = Planned Income - Planned Monthly Budget.
  /// Used by Goal Planner to check if a goal's required per-payday savings fits!
  double get plannedMonthlySavingsCapacity => math.max(
        0.0,
        _settings.plannedMonthlyIncome - _settings.plannedMonthlyBudget,
      );

  double get availableSavingsPerPayday =>
      plannedMonthlySavingsCapacity / _settings.paydayFrequency.paydaysPerMonth;

  double totalGoalsRequiredPerPayday(DateTime now) {
    return _goals
        .where((g) => !g.isCompleted)
        .fold<double>(
          0.0,
          (sum, g) => sum + g.requiredPerPayday(_settings.paydayFrequency, now),
        );
  }

  Future<void> addTransaction(TransactionItem tx) async {
    _transactions = <TransactionItem>[
      tx.id.isEmpty
          ? TransactionItem(
              id: _genId('tx'),
              title: tx.title,
              amount: tx.amount,
              isIncome: tx.isIncome,
              category: tx.category,
              dateTime: tx.dateTime,
              note: tx.note,
            )
          : tx,
      ..._transactions,
    ];
    await _persist();
    notifyListeners();
  }

  Future<void> deleteTransaction(String id) async {
    _transactions = _transactions.where((t) => t.id != id).toList();
    await _persist();
    notifyListeners();
  }

  Future<void> setCategoryBudget(String category, double limit) async {
    _categoryBudgets = <String, double>{
      ..._categoryBudgets,
      category: limit,
    };
    await _persist();
    notifyListeners();
  }

  // ==================== WISHLIST & GOAL PLANNER ====================

  Future<void> addOrUpdateGoal(WishlistGoal goal) async {
    final idx = _goals.indexWhere((g) => g.id == goal.id);
    if (idx >= 0) {
      final copy = List<WishlistGoal>.from(_goals);
      copy[idx] = goal;
      _goals = copy;
    } else {
      _goals = <WishlistGoal>[
        goal.id.isEmpty ? goal.copyWith(id: _genId('goal')) : goal,
        ..._goals,
      ];
    }
    await _persist();
    notifyListeners();
  }

  Future<void> depositToGoal(
    String goalId,
    double amount, {
    bool logToBudget = true,
  }) async {
    if (amount <= 0) return;
    WishlistGoal? target;
    _goals = _goals.map((g) {
      if (g.id != goalId) return g;
      target = g.copyWith(savedAmount: g.savedAmount + amount);
      return target!;
    }).toList();

    if (logToBudget && target != null) {
      _transactions = <TransactionItem>[
        TransactionItem(
          id: _genId('tx'),
          title: 'SAVINGS: ${target!.name}',
          amount: amount,
          isIncome: false,
          category: 'SAVINGS',
          dateTime: DateTime.now(),
          note: 'Goal Planner deposit',
        ),
        ..._transactions,
      ];
    }
    await _persist();
    notifyListeners();
  }

  Future<void> deleteGoal(String goalId) async {
    _goals = _goals.where((g) => g.id != goalId).toList();
    await _persist();
    notifyListeners();
  }

  // ==================== BILLS & SUBSCRIPTIONS ====================

  Future<void> addOrUpdateBill(BillItem bill) async {
    final idx = _bills.indexWhere((b) => b.id == bill.id);
    if (idx >= 0) {
      final copy = List<BillItem>.from(_bills);
      copy[idx] = bill;
      _bills = copy;
    } else {
      _bills = <BillItem>[
        ..._bills,
        bill.id.isEmpty ? bill.copyWith(id: _genId('bill')) : bill,
      ];
    }
    _bills.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    await _persist();
    notifyListeners();
  }

  Future<void> markBillPaid(
    String billId, {
    bool logExpense = true,
    bool advanceToNextCycle = true,
  }) async {
    final now = DateTime.now();
    BillItem? paidBill;
    _bills = _bills.map((b) {
      if (b.id != billId) return b;
      paidBill = b;
      return b.copyWith(
        isPaid: !advanceToNextCycle,
        lastPaidAt: now,
        dueDate: advanceToNextCycle ? b.cycle.nextDueDate(b.dueDate) : b.dueDate,
      );
    }).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    if (logExpense && paidBill != null) {
      _transactions = <TransactionItem>[
        TransactionItem(
          id: _genId('tx'),
          title: 'BILL: ${paidBill!.name}',
          amount: paidBill!.amount,
          isIncome: false,
          category: paidBill!.category,
          dateTime: now,
          note: '${paidBill!.cycle.label} bill payment',
        ),
        ..._transactions,
      ];
    }
    await _persist();
    notifyListeners();
  }

  Future<void> deleteBill(String billId) async {
    _bills = _bills.where((b) => b.id != billId).toList();
    await _persist();
    notifyListeners();
  }

  // ==================== SEED DATA ====================

  void _seedDemoData() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    _settings = AppSettings(
      darkMode: true,
      crtScanlines: true,
      use24HourTime: true,
      paydayFrequency: PaydayFrequency.semiMonthly,
      plannedMonthlyIncome: 48000,
      plannedMonthlyBudget: 28000,
      freetypingText:
          '// FREE-TYPE PLANNER LOG (TAP [ALIGN & SYNC] TO FORMAT & IMPORT)\n'
          '[ ] ${HubFormat.dateIso(today)} 08:30 [HI!] Morning standup & sprint review\n'
          '[ ] ${HubFormat.dateIso(today)} 13:00 [MED] Review PHP budget & laptop fund\n'
          '[ ] ${HubFormat.dateIso(today)} 19:30 [LOW] Write diary entry & stretch',
    );

    _tasks = <TaskItem>[
      TaskItem(
        id: 'tsk_1',
        title: 'Morning planning & deep work block',
        notes: 'Focus sprint on priority deliverables',
        date: today,
        hour: 8,
        minute: 30,
        priority: TaskPriority.high,
        recurrence: TaskRecurrence.daily,
        category: 'WORK',
        isCompleted: true,
      ),
      TaskItem(
        id: 'tsk_2',
        title: 'Transfer ₱7,500 to Laptop Goal vault',
        notes: 'Payday allocation check',
        date: today,
        hour: 13,
        minute: 0,
        priority: TaskPriority.high,
        recurrence: TaskRecurrence.none,
        category: 'FINANCE',
      ),
      TaskItem(
        id: 'tsk_3',
        title: 'Workout & mobility session',
        notes: '45 mins strength + core',
        date: today,
        hour: 18,
        minute: 0,
        priority: TaskPriority.medium,
        recurrence: TaskRecurrence.weekly,
        category: 'HEALTH',
      ),
      TaskItem(
        id: 'tsk_4',
        title: 'Evening diary reflection log',
        notes: 'Log wins & tomorrow priorities',
        date: today,
        hour: 21,
        minute: 30,
        priority: TaskPriority.low,
        recurrence: TaskRecurrence.daily,
        category: 'PERSONAL',
      ),
      TaskItem(
        id: 'tsk_5',
        title: 'Pay Meralco electricity bill',
        notes: 'Check meter statement before paying',
        date: today.add(const Duration(days: 2)),
        hour: 10,
        minute: 0,
        priority: TaskPriority.high,
        recurrence: TaskRecurrence.monthly,
        category: 'FINANCE',
      ),
      TaskItem(
        id: 'tsk_6',
        title: 'Weekly groceries & meal prep',
        notes: 'Budget cap ₱2,000',
        date: today.add(const Duration(days: 3)),
        hour: 15,
        minute: 0,
        priority: TaskPriority.medium,
        recurrence: TaskRecurrence.weekly,
        category: 'ERRAND',
      ),
    ];

    _notebooks = <Notebook>[
      Notebook(
        id: 'nb_personal',
        name: 'PERSONAL DIARY',
        code: 'DIARY',
        description: 'Daily journal, mood log & GitHub activity tracker',
        createdAt: today.subtract(const Duration(days: 60)),
      ),
      Notebook(
        id: 'nb_work',
        name: 'WORK & BUILDS',
        code: 'WORK',
        description: 'Project specs, meeting notes & checklists',
        createdAt: today.subtract(const Duration(days: 45)),
      ),
      Notebook(
        id: 'nb_ideas',
        name: 'IDEAS VAULT',
        code: 'IDEAS',
        description: 'Late-night concepts, quotes & ASCII sketches',
        createdAt: today.subtract(const Duration(days: 30)),
      ),
    ];

    // Seed rich GitHub-heatmap activity across the past 90 days!
    final seededNotes = <DiaryNote>[
      DiaryNote(
        id: 'note_1',
        notebookId: 'nb_personal',
        title: 'LOCKED IN ON THE LAPTOP GOAL',
        content:
            '# Daily Check-in\n'
            'Feeling **super focused** today. Checked the Goal Planner — saving **₱7,500 per payday** for the next 6 paydays gets me to ₱60,000 right on schedule.\n\n'
            '- [x] Updated monthly PHP budget\n'
            '- [x] Logged electricity & fiber bills\n'
            '- [ ] Keep coffee spend under ₱150/day\n\n'
            '> Small disciplined deposits beat random splurges.',
        entryDate: DateTime(today.year, today.month, today.day, 9, 15),
        updatedAt: now,
        tags: const <String>['goals', 'finance', 'mindset'],
        isPinned: true,
        mood: 'FOCUSED',
        asciiCutout: AsciiArtCatalog.byId('laptop').art,
      ),
      DiaryNote(
        id: 'note_2',
        notebookId: 'nb_personal',
        title: 'QUIET EVENING RESET',
        content:
            'Cleared desk, organized folders, and wrote down next week priorities. Keeping dates & times aligned makes the whole week feel calm.',
        entryDate: DateTime(today.year, today.month, today.day, 20, 40)
            .subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(days: 1)),
        tags: const <String>['routine', 'calm'],
        mood: 'CALM',
      ),
      DiaryNote(
        id: 'note_3',
        notebookId: 'nb_work',
        title: 'SPRINT ARCHITECTURE CHECKLIST',
        content:
            '# NNO-LifeHub Notes\n'
            '- [x] Offline local JSON vault\n'
            '- [x] Cutout ASCII generator for wishlist items\n'
            '- [ ] Weekly review every Sunday 19:00',
        entryDate: DateTime(today.year, today.month, today.day, 14, 0),
        updatedAt: now,
        tags: const <String>['dev', 'checklist'],
        isPinned: true,
        mood: 'HYPED',
      ),
      DiaryNote(
        id: 'note_4',
        notebookId: 'nb_ideas',
        title: 'DESK SETUP UPGRADE SPEC',
        content:
            'Minimalist dark terminal desk: aluminum laptop stand, mechanical 75% keyboard, warm bias monitor light.',
        entryDate: DateTime(today.year, today.month, today.day, 16, 20)
            .subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 3)),
        tags: const <String>['setup', 'wishlist'],
        mood: 'REFLECTIVE',
        asciiCutout: AsciiArtCatalog.byId('keyboard').art,
      ),
    ];

    // Add realistic historical diary entries so the GitHub activity grid looks alive!
    const sampleOffsets = <int>[
      2, 3, 4, 6, 7, 9, 10, 12, 13, 14, 17, 19, 21, 22, 24, 27, 28,
      31, 33, 35, 38, 40, 42, 45, 48, 52, 55, 59, 63, 68, 72, 77,
    ];
    for (int i = 0; i < sampleOffsets.length; i++) {
      final d = today.subtract(Duration(days: sampleOffsets[i]));
      final repeat = (i % 4 == 0) ? 2 : 1;
      for (int r = 0; r < repeat; r++) {
        seededNotes.add(
          DiaryNote(
            id: 'note_hist_${i}_$r',
            notebookId: 'nb_personal',
            title: r == 0 ? 'DAILY LOG // ${HubFormat.dateIso(d)}' : 'EVENING NOTE',
            content: i.isEven
                ? 'Stayed consistent with daily blocks, tracked PHP expenses accurately, and kept evening screen time low. Progress feels steady and measurable.'
                : 'Quick check-in logged. Reviewed budget categories, cleared inbox, and planned tomorrow timeline with exact timestamps.',
            entryDate: DateTime(d.year, d.month, d.day, r == 0 ? 8 : 21, 15 + (i % 30)),
            updatedAt: DateTime(d.year, d.month, d.day, 21, 30),
            tags: <String>[i.isEven ? 'daily' : 'reflection'],
            mood: diaryMoods[i % diaryMoods.length],
          ),
        );
      }
    }
    _notes = seededNotes;

    _categoryBudgets = <String, double>{
      'FOOD': 8500,
      'BILLS': 7500,
      'TRANSPORT': 3500,
      'SHOPPING': 3500,
      'HEALTH': 2000,
      'ENTERTAINMENT': 2000,
      'SAVINGS': 15000,
      'OTHER': 1000,
    };

    // Transactions across current month + last 3 months for Reports & Analytics
    _transactions = <TransactionItem>[
      TransactionItem(
        id: 'tx_1',
        title: 'Mid-Month Salary',
        amount: 24000,
        isIncome: true,
        category: 'SALARY',
        dateTime: DateTime(now.year, now.month, math.min(15, now.day), 9, 0),
        note: 'Payroll deposit',
      ),
      TransactionItem(
        id: 'tx_2',
        title: 'Freelance UI Sprint',
        amount: 12000,
        isIncome: true,
        category: 'FREELANCE',
        dateTime: DateTime(now.year, now.month, math.max(1, now.day - 4), 16, 30),
        note: 'Client milestone',
      ),
      TransactionItem(
        id: 'tx_3',
        title: 'Groceries & Market Run',
        amount: 3450,
        isIncome: false,
        category: 'FOOD',
        dateTime: DateTime(now.year, now.month, math.max(1, now.day - 2), 11, 20),
        note: 'Weekly stock',
      ),
      TransactionItem(
        id: 'tx_4',
        title: 'Fiber Internet Plan',
        amount: 1699,
        isIncome: false,
        category: 'BILLS',
        dateTime: DateTime(now.year, now.month, math.max(1, now.day - 5), 14, 10),
        note: 'Monthly home fiber',
      ),
      TransactionItem(
        id: 'tx_5',
        title: 'Commute & Grab Rides',
        amount: 1420,
        isIncome: false,
        category: 'TRANSPORT',
        dateTime: DateTime(now.year, now.month, math.max(1, now.day - 1), 18, 45),
        note: 'City transit',
      ),
      TransactionItem(
        id: 'tx_6',
        title: 'Laptop Goal Deposit',
        amount: 7500,
        isIncome: false,
        category: 'SAVINGS',
        dateTime: DateTime(now.year, now.month, math.max(1, now.day - 3), 10, 0),
        note: 'Payday savings transfer',
      ),
      TransactionItem(
        id: 'tx_7',
        title: 'Coffee & Lunch',
        amount: 580,
        isIncome: false,
        category: 'FOOD',
        dateTime: DateTime(now.year, now.month, now.day, 12, 15),
        note: 'Workday lunch',
      ),
      // Historical months for trend charts
      TransactionItem(
        id: 'tx_h1',
        title: 'Monthly Salary',
        amount: 46000,
        isIncome: true,
        category: 'SALARY',
        dateTime: DateTime(now.year, now.month - 1, 15, 9, 0),
      ),
      TransactionItem(
        id: 'tx_h2',
        title: 'Living Expenses',
        amount: 27400,
        isIncome: false,
        category: 'FOOD',
        dateTime: DateTime(now.year, now.month - 1, 20, 15, 0),
      ),
      TransactionItem(
        id: 'tx_h3',
        title: 'Monthly Salary',
        amount: 45000,
        isIncome: true,
        category: 'SALARY',
        dateTime: DateTime(now.year, now.month - 2, 15, 9, 0),
      ),
      TransactionItem(
        id: 'tx_h4',
        title: 'Living Expenses',
        amount: 29800,
        isIncome: false,
        category: 'BILLS',
        dateTime: DateTime(now.year, now.month - 2, 18, 12, 0),
      ),
      TransactionItem(
        id: 'tx_h5',
        title: 'Monthly Salary',
        amount: 44000,
        isIncome: true,
        category: 'SALARY',
        dateTime: DateTime(now.year, now.month - 3, 15, 9, 0),
      ),
      TransactionItem(
        id: 'tx_h6',
        title: 'Living Expenses',
        amount: 26200,
        isIncome: false,
        category: 'FOOD',
        dateTime: DateTime(now.year, now.month - 3, 22, 13, 0),
      ),
    ];

    // User's exact Favorite Feature example right out of the box!
    _goals = <WishlistGoal>[
      WishlistGoal(
        id: 'goal_laptop',
        name: 'WORKSTATION LAPTOP',
        targetPrice: 60000,
        savedAmount: 15000,
        targetDate: today.add(const Duration(days: 90)),
        paydaysOverride: 6,
        asciiArt: AsciiArtCatalog.byId('laptop').art,
        presetId: 'laptop',
        category: 'TECH',
        notes: '₱60,000 target | ₱15,000 saved | 6 paydays left = ₱7,500/payday',
        createdAt: today.subtract(const Duration(days: 20)),
      ),
      WishlistGoal(
        id: 'goal_audio',
        name: 'ANC STUDIO HEADPHONES',
        targetPrice: 12000,
        savedAmount: 4800,
        targetDate: today.add(const Duration(days: 120)),
        asciiArt: AsciiArtCatalog.byId('audio').art,
        presetId: 'audio',
        category: 'AUDIO',
        notes: 'Deep focus noise-cancelling headset',
        createdAt: today.subtract(const Duration(days: 12)),
      ),
    ];

    _bills = <BillItem>[
      BillItem(
        id: 'bill_1',
        name: 'MERALCO ELECTRICITY',
        amount: 3400,
        dueDate: today.add(const Duration(days: 2)),
        cycle: BillCycle.monthly,
        category: 'BILLS',
        reminderDaysBefore: 3,
      ),
      BillItem(
        id: 'bill_2',
        name: 'CONVERGE FIBER 300MBPS',
        amount: 1699,
        dueDate: today.add(const Duration(days: 6)),
        cycle: BillCycle.monthly,
        category: 'BILLS',
        reminderDaysBefore: 3,
        autoPay: true,
      ),
      BillItem(
        id: 'bill_3',
        name: 'SPOTIFY DUO',
        amount: 199,
        dueDate: today.add(const Duration(days: 11)),
        cycle: BillCycle.monthly,
        category: 'ENTERTAINMENT',
        reminderDaysBefore: 2,
        autoPay: true,
      ),
      BillItem(
        id: 'bill_4',
        name: 'MOBILE POSTPAID PLAN',
        amount: 999,
        dueDate: today.add(const Duration(days: 14)),
        cycle: BillCycle.monthly,
        category: 'BILLS',
        reminderDaysBefore: 3,
      ),
    ];
  }
}
