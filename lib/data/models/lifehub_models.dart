import 'dart:math' as math;

enum TaskPriority { high, medium, low }

enum TaskRecurrence { none, daily, weekly, monthly }

enum PaydayFrequency { semiMonthly, biWeekly, weekly, monthly }

enum BillCycle { weekly, monthly, quarterly, yearly }

extension PaydayFrequencyX on PaydayFrequency {
  String get label {
    switch (this) {
      case PaydayFrequency.semiMonthly:
        return 'SEMI-MONTHLY (15/30)';
      case PaydayFrequency.biWeekly:
        return 'BI-WEEKLY (14D)';
      case PaydayFrequency.weekly:
        return 'WEEKLY (7D)';
      case PaydayFrequency.monthly:
        return 'MONTHLY (30D)';
    }
  }

  double get paydaysPerMonth {
    switch (this) {
      case PaydayFrequency.semiMonthly:
        return 2.0;
      case PaydayFrequency.biWeekly:
        return 2.167;
      case PaydayFrequency.weekly:
        return 4.333;
      case PaydayFrequency.monthly:
        return 1.0;
    }
  }

  int estimatePaydaysUntil(DateTime targetDate, DateTime fromDate) {
    final start = DateTime(fromDate.year, fromDate.month, fromDate.day);
    final end = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final days = end.difference(start).inDays;
    if (days <= 0) return 1;

    switch (this) {
      case PaydayFrequency.weekly:
        return math.max(1, (days / 7).ceil());
      case PaydayFrequency.biWeekly:
        return math.max(1, (days / 14).ceil());
      case PaydayFrequency.semiMonthly:
        // Count actual 15th & end-of-month dates between start and end
        int count = 0;
        DateTime cursor = start.add(const Duration(days: 1));
        while (!cursor.isAfter(end)) {
          final lastDayOfMonth = DateTime(cursor.year, cursor.month + 1, 0).day;
          if (cursor.day == 15 || cursor.day == lastDayOfMonth) {
            count++;
          }
          cursor = cursor.add(const Duration(days: 1));
        }
        return math.max(1, count);
      case PaydayFrequency.monthly:
        return math.max(1, (days / 30).ceil());
    }
  }
}

extension BillCycleX on BillCycle {
  String get label {
    switch (this) {
      case BillCycle.weekly:
        return 'WEEKLY';
      case BillCycle.monthly:
        return 'MONTHLY';
      case BillCycle.quarterly:
        return 'QUARTERLY';
      case BillCycle.yearly:
        return 'YEARLY';
    }
  }

  double get monthlyMultiplier {
    switch (this) {
      case BillCycle.weekly:
        return 4.333;
      case BillCycle.monthly:
        return 1.0;
      case BillCycle.quarterly:
        return 1.0 / 3.0;
      case BillCycle.yearly:
        return 1.0 / 12.0;
    }
  }

  DateTime nextDueDate(DateTime current) {
    switch (this) {
      case BillCycle.weekly:
        return current.add(const Duration(days: 7));
      case BillCycle.monthly:
        final nextMonth = DateTime(current.year, current.month + 1, 1);
        final lastDay = DateTime(nextMonth.year, nextMonth.month + 1, 0).day;
        return DateTime(nextMonth.year, nextMonth.month, math.min(current.day, lastDay));
      case BillCycle.quarterly:
        final nextQ = DateTime(current.year, current.month + 3, 1);
        final lastDay = DateTime(nextQ.year, nextQ.month + 1, 0).day;
        return DateTime(nextQ.year, nextQ.month, math.min(current.day, lastDay));
      case BillCycle.yearly:
        final lastDay = DateTime(current.year + 1, current.month + 1, 0).day;
        return DateTime(current.year + 1, current.month, math.min(current.day, lastDay));
    }
  }
}

extension TaskPriorityX on TaskPriority {
  String get shortTag {
    switch (this) {
      case TaskPriority.high:
        return 'HI!';
      case TaskPriority.medium:
        return 'MED';
      case TaskPriority.low:
        return 'LOW';
    }
  }
}

extension TaskRecurrenceX on TaskRecurrence {
  String get shortTag {
    switch (this) {
      case TaskRecurrence.none:
        return 'ONCE ';
      case TaskRecurrence.daily:
        return 'DAILY';
      case TaskRecurrence.weekly:
        return 'WKLY ';
      case TaskRecurrence.monthly:
        return 'MTHLY';
    }
  }
}

class TaskItem {
  const TaskItem({
    required this.id,
    required this.title,
    required this.date,
    required this.hour,
    required this.minute,
    this.notes = '',
    this.priority = TaskPriority.medium,
    this.recurrence = TaskRecurrence.none,
    this.category = 'PERSONAL',
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final String notes;
  final DateTime date;
  final int hour;
  final int minute;
  final TaskPriority priority;
  final TaskRecurrence recurrence;
  final String category;
  final bool isCompleted;

  DateTime get scheduledDateTime =>
      DateTime(date.year, date.month, date.day, hour, minute);

  TaskItem copyWith({
    String? id,
    String? title,
    String? notes,
    DateTime? date,
    int? hour,
    int? minute,
    TaskPriority? priority,
    TaskRecurrence? recurrence,
    String? category,
    bool? isCompleted,
  }) {
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      date: date ?? this.date,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      priority: priority ?? this.priority,
      recurrence: recurrence ?? this.recurrence,
      category: category ?? this.category,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'notes': notes,
        'date': date.toIso8601String(),
        'hour': hour,
        'minute': minute,
        'priority': priority.name,
        'recurrence': recurrence.name,
        'category': category,
        'isCompleted': isCompleted,
      };

  factory TaskItem.fromJson(Map<String, dynamic> json) => TaskItem(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        notes: json['notes'] as String? ?? '',
        date: DateTime.parse(json['date'] as String),
        hour: (json['hour'] as num?)?.toInt() ?? 9,
        minute: (json['minute'] as num?)?.toInt() ?? 0,
        priority: TaskPriority.values.firstWhere(
          (e) => e.name == json['priority'],
          orElse: () => TaskPriority.medium,
        ),
        recurrence: TaskRecurrence.values.firstWhere(
          (e) => e.name == json['recurrence'],
          orElse: () => TaskRecurrence.none,
        ),
        category: json['category'] as String? ?? 'PERSONAL',
        isCompleted: json['isCompleted'] as bool? ?? false,
      );
}

class Notebook {
  const Notebook({
    required this.id,
    required this.name,
    required this.code,
    this.description = '',
    required this.createdAt,
  });

  final String id;
  final String name;
  final String code;
  final String description;
  final DateTime createdAt;

  Notebook copyWith({
    String? id,
    String? name,
    String? code,
    String? description,
    DateTime? createdAt,
  }) {
    return Notebook(
      id: id ?? this.id,
      name: name ?? this.name,
      code: code ?? this.code,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'code': code,
        'description': description,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Notebook.fromJson(Map<String, dynamic> json) => Notebook(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'NOTEBOOK',
        code: json['code'] as String? ?? 'NB',
        description: json['description'] as String? ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class DiaryNote {
  const DiaryNote({
    required this.id,
    required this.notebookId,
    required this.title,
    required this.content,
    required this.entryDate,
    required this.updatedAt,
    this.tags = const <String>[],
    this.isPinned = false,
    this.mood = 'FOCUSED',
    this.asciiCutout,
  });

  final String id;
  final String notebookId;
  final String title;
  final String content;
  final DateTime entryDate;
  final DateTime updatedAt;
  final List<String> tags;
  final bool isPinned;
  final String mood;
  final String? asciiCutout;

  DiaryNote copyWith({
    String? id,
    String? notebookId,
    String? title,
    String? content,
    DateTime? entryDate,
    DateTime? updatedAt,
    List<String>? tags,
    bool? isPinned,
    String? mood,
    String? asciiCutout,
    bool clearAsciiCutout = false,
  }) {
    return DiaryNote(
      id: id ?? this.id,
      notebookId: notebookId ?? this.notebookId,
      title: title ?? this.title,
      content: content ?? this.content,
      entryDate: entryDate ?? this.entryDate,
      updatedAt: updatedAt ?? this.updatedAt,
      tags: tags ?? this.tags,
      isPinned: isPinned ?? this.isPinned,
      mood: mood ?? this.mood,
      asciiCutout: clearAsciiCutout ? null : (asciiCutout ?? this.asciiCutout),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'notebookId': notebookId,
        'title': title,
        'content': content,
        'entryDate': entryDate.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'tags': tags,
        'isPinned': isPinned,
        'mood': mood,
        'asciiCutout': asciiCutout,
      };

  factory DiaryNote.fromJson(Map<String, dynamic> json) => DiaryNote(
        id: json['id'] as String,
        notebookId: json['notebookId'] as String,
        title: json['title'] as String? ?? '',
        content: json['content'] as String? ?? '',
        entryDate: DateTime.parse(json['entryDate'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        tags: (json['tags'] as List<dynamic>? ?? const <dynamic>[])
            .map((e) => e.toString())
            .toList(),
        isPinned: json['isPinned'] as bool? ?? false,
        mood: json['mood'] as String? ?? 'FOCUSED',
        asciiCutout: json['asciiCutout'] as String?,
      );
}

class TransactionItem {
  const TransactionItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.category,
    required this.dateTime,
    this.note = '',
  });

  final String id;
  final String title;
  final double amount;
  final bool isIncome;
  final String category;
  final DateTime dateTime;
  final String note;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'amount': amount,
        'isIncome': isIncome,
        'category': category,
        'dateTime': dateTime.toIso8601String(),
        'note': note,
      };

  factory TransactionItem.fromJson(Map<String, dynamic> json) => TransactionItem(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        isIncome: json['isIncome'] as bool? ?? false,
        category: json['category'] as String? ?? 'OTHER',
        dateTime: DateTime.parse(json['dateTime'] as String),
        note: json['note'] as String? ?? '',
      );
}

class WishlistGoal {
  const WishlistGoal({
    required this.id,
    required this.name,
    required this.targetPrice,
    required this.savedAmount,
    required this.targetDate,
    required this.asciiArt,
    this.presetId = 'laptop',
    this.paydaysOverride,
    this.category = 'TECH',
    this.notes = '',
    required this.createdAt,
  });

  final String id;
  final String name;
  final double targetPrice;
  final double savedAmount;
  final DateTime targetDate;
  final String asciiArt;
  final String presetId;
  final int? paydaysOverride;
  final String category;
  final String notes;
  final DateTime createdAt;

  double get remainingAmount => math.max(0.0, targetPrice - savedAmount);

  double get progress =>
      targetPrice <= 0 ? 0.0 : (savedAmount / targetPrice).clamp(0.0, 1.0);

  bool get isCompleted => savedAmount >= targetPrice && targetPrice > 0;

  int effectivePaydaysLeft(PaydayFrequency freq, DateTime now) {
    if (paydaysOverride != null && paydaysOverride! > 0) {
      return paydaysOverride!;
    }
    return freq.estimatePaydaysUntil(targetDate, now);
  }

  double requiredPerPayday(PaydayFrequency freq, DateTime now) {
    if (remainingAmount <= 0) return 0.0;
    final p = effectivePaydaysLeft(freq, now);
    return remainingAmount / math.max(1, p);
  }

  WishlistGoal copyWith({
    String? id,
    String? name,
    double? targetPrice,
    double? savedAmount,
    DateTime? targetDate,
    String? asciiArt,
    String? presetId,
    int? paydaysOverride,
    bool clearPaydaysOverride = false,
    String? category,
    String? notes,
    DateTime? createdAt,
  }) {
    return WishlistGoal(
      id: id ?? this.id,
      name: name ?? this.name,
      targetPrice: targetPrice ?? this.targetPrice,
      savedAmount: savedAmount ?? this.savedAmount,
      targetDate: targetDate ?? this.targetDate,
      asciiArt: asciiArt ?? this.asciiArt,
      presetId: presetId ?? this.presetId,
      paydaysOverride:
          clearPaydaysOverride ? null : (paydaysOverride ?? this.paydaysOverride),
      category: category ?? this.category,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'targetPrice': targetPrice,
        'savedAmount': savedAmount,
        'targetDate': targetDate.toIso8601String(),
        'asciiArt': asciiArt,
        'presetId': presetId,
        'paydaysOverride': paydaysOverride,
        'category': category,
        'notes': notes,
        'createdAt': createdAt.toIso8601String(),
      };

  factory WishlistGoal.fromJson(Map<String, dynamic> json) => WishlistGoal(
        id: json['id'] as String,
        name: json['name'] as String? ?? 'GOAL',
        targetPrice: (json['targetPrice'] as num?)?.toDouble() ?? 0,
        savedAmount: (json['savedAmount'] as num?)?.toDouble() ?? 0,
        targetDate: DateTime.parse(json['targetDate'] as String),
        asciiArt: json['asciiArt'] as String? ?? '',
        presetId: json['presetId'] as String? ?? 'laptop',
        paydaysOverride: (json['paydaysOverride'] as num?)?.toInt(),
        category: json['category'] as String? ?? 'TECH',
        notes: json['notes'] as String? ?? '',
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}

class BillItem {
  const BillItem({
    required this.id,
    required this.name,
    required this.amount,
    required this.dueDate,
    this.cycle = BillCycle.monthly,
    this.category = 'BILLS',
    this.reminderDaysBefore = 3,
    this.autoPay = false,
    this.isPaid = false,
    this.lastPaidAt,
  });

  final String id;
  final String name;
  final double amount;
  final DateTime dueDate;
  final BillCycle cycle;
  final String category;
  final int reminderDaysBefore;
  final bool autoPay;
  final bool isPaid;
  final DateTime? lastPaidAt;

  BillItem copyWith({
    String? id,
    String? name,
    double? amount,
    DateTime? dueDate,
    BillCycle? cycle,
    String? category,
    int? reminderDaysBefore,
    bool? autoPay,
    bool? isPaid,
    DateTime? lastPaidAt,
  }) {
    return BillItem(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      cycle: cycle ?? this.cycle,
      category: category ?? this.category,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      autoPay: autoPay ?? this.autoPay,
      isPaid: isPaid ?? this.isPaid,
      lastPaidAt: lastPaidAt ?? this.lastPaidAt,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'amount': amount,
        'dueDate': dueDate.toIso8601String(),
        'cycle': cycle.name,
        'category': category,
        'reminderDaysBefore': reminderDaysBefore,
        'autoPay': autoPay,
        'isPaid': isPaid,
        'lastPaidAt': lastPaidAt?.toIso8601String(),
      };

  factory BillItem.fromJson(Map<String, dynamic> json) => BillItem(
        id: json['id'] as String,
        name: json['name'] as String? ?? '',
        amount: (json['amount'] as num?)?.toDouble() ?? 0,
        dueDate: DateTime.parse(json['dueDate'] as String),
        cycle: BillCycle.values.firstWhere(
          (e) => e.name == json['cycle'],
          orElse: () => BillCycle.monthly,
        ),
        category: json['category'] as String? ?? 'BILLS',
        reminderDaysBefore: (json['reminderDaysBefore'] as num?)?.toInt() ?? 3,
        autoPay: json['autoPay'] as bool? ?? false,
        isPaid: json['isPaid'] as bool? ?? false,
        lastPaidAt: json['lastPaidAt'] != null
            ? DateTime.parse(json['lastPaidAt'] as String)
            : null,
      );
}

class AppSettings {
  const AppSettings({
    this.darkMode = true,
    this.crtScanlines = true,
    this.use24HourTime = true,
    this.paydayFrequency = PaydayFrequency.semiMonthly,
    this.plannedMonthlyIncome = 48000.0,
    this.plannedMonthlyBudget = 28000.0,
    this.lockEnabled = false,
    this.lockIsPassword = false,
    this.lockHash,
    this.freetypingText = '',
  });

  final bool darkMode;
  final bool crtScanlines;
  final bool use24HourTime;
  final PaydayFrequency paydayFrequency;
  final double plannedMonthlyIncome;
  final double plannedMonthlyBudget;
  final bool lockEnabled;
  final bool lockIsPassword;
  final String? lockHash;
  final String freetypingText;

  AppSettings copyWith({
    bool? darkMode,
    bool? crtScanlines,
    bool? use24HourTime,
    PaydayFrequency? paydayFrequency,
    double? plannedMonthlyIncome,
    double? plannedMonthlyBudget,
    bool? lockEnabled,
    bool? lockIsPassword,
    String? lockHash,
    bool clearLockHash = false,
    String? freetypingText,
  }) {
    return AppSettings(
      darkMode: darkMode ?? this.darkMode,
      crtScanlines: crtScanlines ?? this.crtScanlines,
      use24HourTime: use24HourTime ?? this.use24HourTime,
      paydayFrequency: paydayFrequency ?? this.paydayFrequency,
      plannedMonthlyIncome: plannedMonthlyIncome ?? this.plannedMonthlyIncome,
      plannedMonthlyBudget: plannedMonthlyBudget ?? this.plannedMonthlyBudget,
      lockEnabled: lockEnabled ?? this.lockEnabled,
      lockIsPassword: lockIsPassword ?? this.lockIsPassword,
      lockHash: clearLockHash ? null : (lockHash ?? this.lockHash),
      freetypingText: freetypingText ?? this.freetypingText,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'darkMode': darkMode,
        'crtScanlines': crtScanlines,
        'use24HourTime': use24HourTime,
        'paydayFrequency': paydayFrequency.name,
        'plannedMonthlyIncome': plannedMonthlyIncome,
        'plannedMonthlyBudget': plannedMonthlyBudget,
        'lockEnabled': lockEnabled,
        'lockIsPassword': lockIsPassword,
        'lockHash': lockHash,
        'freetypingText': freetypingText,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        darkMode: json['darkMode'] as bool? ?? true,
        crtScanlines: json['crtScanlines'] as bool? ?? true,
        use24HourTime: json['use24HourTime'] as bool? ?? true,
        paydayFrequency: PaydayFrequency.values.firstWhere(
          (e) => e.name == json['paydayFrequency'],
          orElse: () => PaydayFrequency.semiMonthly,
        ),
        plannedMonthlyIncome:
            (json['plannedMonthlyIncome'] as num?)?.toDouble() ?? 48000.0,
        plannedMonthlyBudget:
            (json['plannedMonthlyBudget'] as num?)?.toDouble() ?? 28000.0,
        lockEnabled: json['lockEnabled'] as bool? ?? false,
        lockIsPassword: json['lockIsPassword'] as bool? ?? false,
        lockHash: json['lockHash'] as String?,
        freetypingText: json['freetypingText'] as String? ?? '',
      );
}
