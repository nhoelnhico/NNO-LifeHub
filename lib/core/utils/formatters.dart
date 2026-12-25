import 'package:intl/intl.dart';

/// Strict, tabular-aligned formatting utilities for PHP currency, dates, times,
/// and crisp ASCII progress gauges so columns align to the exact character.
class HubFormat {
  static final NumberFormat _phpDec = NumberFormat('#,##0.00', 'en_PH');
  static final NumberFormat _phpInt = NumberFormat('#,##0', 'en_PH');

  /// Formats Philippine Peso with consistent ₱ symbol.
  static String php(double amount, {bool decimals = false, bool showSign = false}) {
    final absVal = amount.abs();
    final formatted = decimals ? _phpDec.format(absVal) : _phpInt.format(absVal.round());
    if (amount < 0) return '-₱$formatted';
    if (showSign && amount > 0) return '+₱$formatted';
    return '₱$formatted';
  }

  /// Fixed-width right-aligned PHP string for tabular spreadsheet / ledger columns.
  static String phpAligned(double amount, {int width = 11, bool decimals = false}) {
    return php(amount, decimals: decimals).padLeft(width);
  }

  /// Fixed 10-character ISO date: YYYY-MM-DD (always aligns vertically).
  static String dateIso(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Fixed 3-char uppercase weekday: MON, TUE, WED...
  static String weekdayShort(DateTime dt) {
    const names = <String>['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
    return names[(dt.weekday - 1).clamp(0, 6)];
  }

  /// Fixed-width time string:
  /// - 24h mode: "HH:mm" (always 5 chars, e.g. "08:30", "14:05")
  /// - 12h mode: "hh:mm AM" (always 8 chars, e.g. "08:30 AM", "02:05 PM")
  static String timeAligned(DateTime dt, {bool use24h = true}) {
    final m = dt.minute.toString().padLeft(2, '0');
    if (use24h) {
      final h = dt.hour.toString().padLeft(2, '0');
      return '$h:$m';
    }
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final h12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    return '${h12.toString().padLeft(2, '0')}:$m $period';
  }

  /// Fixed-width time from hour/minute ints.
  static String hmAligned(int hour, int minute, {bool use24h = true}) {
    return timeAligned(DateTime(2026, 1, 1, hour, minute), use24h: use24h);
  }

  /// Fixed-width full timestamp: "YYYY-MM-DD HH:mm" or "YYYY-MM-DD hh:mm AM".
  static String dateTimeAligned(DateTime dt, {bool use24h = true}) {
    return '${dateIso(dt)} ${timeAligned(dt, use24h: use24h)}';
  }

  /// Live HUD clock string: "FRI 2026-12-25 // 14:19:31"
  static String hudClock(DateTime dt, {bool use24h = true}) {
    final sec = dt.second.toString().padLeft(2, '0');
    if (use24h) {
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '${weekdayShort(dt)} ${dateIso(dt)} // $h:$m:$sec';
    }
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final h12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    return '${weekdayShort(dt)} ${dateIso(dt)} // ${h12.toString().padLeft(2, '0')}:$m:$sec $period';
  }

  /// Crisp month header: "2026-12 DEC"
  static String monthLabel(DateTime dt) {
    const months = <String>[
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC',
    ];
    final m = dt.month.toString().padLeft(2, '0');
    return '${dt.year}-$m ${months[dt.month - 1]}';
  }

  /// Pure 7-bit ASCII progress bar guaranteed never to drift in width.
  /// Example: [########----]  67%
  static String asciiBar(double ratio, {int length = 12, bool showPercent = true}) {
    final clamped = ratio.isNaN ? 0.0 : ratio.clamp(0.0, 1.0);
    final filled = (clamped * length).round().clamp(0, length);
    final bar = '[${'#' * filled}${'-' * (length - filled)}]';
    if (!showPercent) return bar;
    final pct = (clamped * 100).round().toString().padLeft(3);
    return '$bar $pct%';
  }

  /// Returns a fixed-width countdown badge relative to today.
  static String countdownBadge(DateTime target, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final tDay = DateTime(target.year, target.month, target.day);
    final diff = tDay.difference(today).inDays;
    if (diff < 0) return 'OVER ${(-diff).toString().padLeft(2, '0')}D';
    if (diff == 0) return 'DUE TODAY';
    if (diff == 1) return 'TOMORROW ';
    return 'IN ${diff.toString().padLeft(2, '0')}D   ';
  }

  /// Normalizes date to midnight key: "YYYY-MM-DD".
  static String dayKey(DateTime dt) => dateIso(dt);

  /// Parses "YYYY-MM-DD" safely.
  static DateTime? tryParseIsoDate(String raw) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw.trim());
    if (match == null) return null;
    final y = int.tryParse(match.group(1)!);
    final m = int.tryParse(match.group(2)!);
    final d = int.tryParse(match.group(3)!);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    return DateTime(y, m, d);
  }
}
