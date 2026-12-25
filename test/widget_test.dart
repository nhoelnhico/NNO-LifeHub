import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nno_lifehub/core/ascii/ascii_cutout_engine.dart';
import 'package:nno_lifehub/core/utils/formatters.dart';
import 'package:nno_lifehub/data/store/lifehub_store.dart';
import 'package:nno_lifehub/main.dart';

void main() {
  group('Goal Planner & Budget Feasibility', () {
    test('Laptop ₱60,000 with ₱15,000 saved and 6 paydays = ₱7,500/payday', () async {
      final store = LifeHubStore(inMemoryOnly: true);
      await store.init();

      final laptop = store.goals.firstWhere((g) => g.id == 'goal_laptop');
      final now = DateTime.now();

      expect(laptop.targetPrice, 60000);
      expect(laptop.savedAmount, 15000);
      expect(laptop.remainingAmount, 45000);
      expect(laptop.effectivePaydaysLeft(store.settings.paydayFrequency, now), 6);
      expect(laptop.requiredPerPayday(store.settings.paydayFrequency, now), 7500);
      // Planned income 48k - budget 28k = 20k/mo => 10k/payday (semi-monthly)
      expect(store.availableSavingsPerPayday, 10000);
      expect(
        laptop.requiredPerPayday(store.settings.paydayFrequency, now) <=
            store.availableSavingsPerPayday,
        isTrue,
      );
    });
  });

  group('Cutout Photo to Matrix ASCII Engine', () {
    test('Removes white backdrop and generates readable cutout ASCII', () async {
      // Create a 64x48 synthetic white studio image with a dark laptop box in center
      final canvas = img.Image(width: 64, height: 48);
      img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
      img.fillRect(
        canvas,
        x1: 18,
        y1: 12,
        x2: 46,
        y2: 36,
        color: img.ColorRgb8(40, 60, 45),
      );
      img.fillRect(
        canvas,
        x1: 22,
        y1: 16,
        x2: 42,
        y2: 28,
        color: img.ColorRgb8(180, 230, 110),
      );
      final pngBytes = Uint8List.fromList(img.encodePng(canvas));

      final result = await AsciiCutoutEngine.convertBytes(
        pngBytes,
        config: const AsciiCutoutConfig(
          columns: 36,
          cutoutEnabled: true,
          drawOutline: true,
          style: AsciiRenderStyle.matrixAscii,
        ),
      );

      expect(result.asciiArt.trim().isNotEmpty, isTrue);
      // Cutout stripped white margins, so foregroundRatio should be < 0.55
      expect(result.foregroundRatio, lessThan(0.55));
      expect(result.foregroundRatio, greaterThan(0.15));
    });
  });

  group('Planner Freetype Alignment, Security & Backup', () {
    test('Auto-aligns dates/times and imports tasks cleanly', () async {
      final store = LifeHubStore(inMemoryOnly: true);
      await store.init();
      final beforeCount = store.tasks.length;

      final res = await store.alignAndSyncFreetype(
        '2026-12-26 8:05 [HI] Buy SSD upgrade\n'
        '2026-12-26 14:30 [LO] Backup vault',
        importToTasks: true,
      );

      expect(res.importedCount, 2);
      expect(store.tasks.length, beforeCount + 2);
      expect(res.alignedText, contains('[ ] 2026-12-26 08:05 [HI!] Buy SSD upgrade'));
      expect(res.alignedText, contains('[ ] 2026-12-26 14:30 [LOW] Backup vault'));
    });

    test('PIN lock hashing and JSON backup roundtrip work losslessly', () async {
      final store = LifeHubStore(inMemoryOnly: true);
      await store.init();

      await store.configureLock(enabled: true, isPassword: false, newSecret: '2580');
      expect(store.verifySecret('2580'), isTrue);
      expect(store.verifySecret('0000'), isFalse);

      final exported = store.exportJson();
      final restored = LifeHubStore(inMemoryOnly: true);
      final ok = await restored.importFromJsonString(exported);
      expect(ok, isTrue);
      expect(restored.goals.length, store.goals.length);
      expect(restored.notebooks.length, store.notebooks.length);
      expect(restored.verifySecret('2580'), isTrue);
    });

    test('Time formatters produce strictly fixed widths', () {
      final a = HubFormat.hmAligned(8, 5, use24h: true);
      final b = HubFormat.hmAligned(19, 45, use24h: true);
      expect(a.length, b.length);
      expect(a, '08:05');

      final c = HubFormat.hmAligned(8, 5, use24h: false);
      final d = HubFormat.hmAligned(19, 45, use24h: false);
      expect(c.length, d.length);
      expect(c, '08:05 AM');
      expect(d, '07:45 PM');
    });
  });

  group('UI Smoke Navigation across All Core Modules', () {
    testWidgets('Navigates Dash, Plan (Excel/Freetype), Diary, Cash, Goals',
        (tester) async {
      final store = LifeHubStore(inMemoryOnly: true);
      await store.init();

      await tester.pumpWidget(NnoLifeHubApp(store: store, skipSplash: true));
      await tester.pumpAndSettle();

      // Dashboard shows Goal Planner Spotlight & PHP balance
      expect(find.textContaining('WORKSTATION LAPTOP'), findsWidgets);

      // Navigate to PLANNER -> Excel Sheet -> Freetype
      await tester.tap(find.text('PLAN'));
      await tester.pumpAndSettle();
      expect(find.text('EXCEL SHEET'), findsOneWidget);
      await tester.tap(find.text('EXCEL SHEET'));
      await tester.pumpAndSettle();
      expect(find.text('A: DATE'), findsOneWidget);
      await tester.tap(find.text('FREETYPE'));
      await tester.pumpAndSettle();
      expect(find.text('ALIGN & SYNC TASKS'), findsOneWidget);

      // Navigate to DIARY -> GitHub Activity Calendar
      await tester.tap(find.text('DIARY'));
      await tester.pumpAndSettle();
      expect(find.textContaining('GITHUB ACTIVITY CALENDAR'), findsOneWidget);

      // Navigate to CASH -> Budget, Bills, Reports
      await tester.tap(find.text('CASH'));
      await tester.pumpAndSettle();
      expect(find.text('PHP (₱) BALANCE OVERVIEW'), findsOneWidget);
      await tester.tap(find.text('BILLS & SUBS'));
      await tester.pumpAndSettle();
      expect(find.text('RECURRING COMMITMENTS (PHP)'), findsOneWidget);
      await tester.tap(find.text('REPORTS'));
      await tester.pumpAndSettle();
      expect(find.textContaining('6-MONTH INCOME'), findsOneWidget);

      // Navigate to GOALS
      await tester.tap(find.text('GOALS'));
      await tester.pumpAndSettle();
      expect(find.text('GOAL PLANNER // BUDGET FIT ENGINE'), findsOneWidget);
      expect(find.textContaining('SAVE ₱7,500 / PAYDAY'), findsOneWidget);

      // Open Settings
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      expect(find.text('[08] SYSTEM SETTINGS // NNO-LIFEHUB'), findsOneWidget);
    });
  });
}
