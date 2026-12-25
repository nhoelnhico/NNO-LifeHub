import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/matrix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/crt_frame.dart';
import '../../data/models/lifehub_models.dart';
import '../../data/store/lifehub_store.dart';

/// [08] SETTINGS — Dark/Light 1-bit Theme, CRT Scanlines, Time Format,
/// PIN/Password Lock, Payday Plan, and JSON/CSV Data Backup & Export.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.onReplayBoot,
    required this.onLockNow,
  });

  final LifeHubStore store;
  final VoidCallback onReplayBoot;
  final VoidCallback onLockNow;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<File> _backups = <File>[];

  @override
  void initState() {
    super.initState();
    _loadBackups();
  }

  Future<void> _loadBackups() async {
    final files = await widget.store.listSavedBackups();
    if (mounted) setState(() => _backups = files);
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _configureSecurityDialog() async {
    final s = widget.store.settings;
    bool isPassword = s.lockIsPassword;
    final codeCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            '> CONFIGURE APP LOCK',
            style: MatrixTypography.mono(
              size: 13,
              weight: FontWeight.w800,
              color: context.mx.primaryBright,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                CrtSegmentedBar<bool>(
                  selected: isPassword,
                  onSelected: (v) => setDialogState(() {
                    isPassword = v;
                    codeCtrl.clear();
                    confirmCtrl.clear();
                    error = null;
                  }),
                  items: const <(bool, String)>[
                    (false, 'PIN (4-6 DIGITS)'),
                    (true, 'PASSWORD'),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  obscureText: true,
                  keyboardType:
                      isPassword ? TextInputType.text : TextInputType.number,
                  maxLength: isPassword ? 32 : 6,
                  decoration: InputDecoration(
                    labelText: isPassword ? 'NEW PASSWORD' : 'NEW PIN (4-6 DIGITS)',
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: confirmCtrl,
                  obscureText: true,
                  keyboardType:
                      isPassword ? TextInputType.text : TextInputType.number,
                  maxLength: isPassword ? 32 : 6,
                  decoration: const InputDecoration(
                    labelText: 'CONFIRM CODE',
                  ),
                ),
                if (error != null) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    '! $error',
                    style: MatrixTypography.mono(
                      size: 10.5,
                      color: context.mx.danger,
                    ),
                  ),
                ],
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
              label: 'ENABLE LOCK',
              filled: true,
              compact: true,
              onTap: () async {
                final c1 = codeCtrl.text.trim();
                final c2 = confirmCtrl.text.trim();
                if (!isPassword && !RegExp(r'^\d{4,6}$').hasMatch(c1)) {
                  setDialogState(() => error = 'PIN MUST BE 4 TO 6 DIGITS');
                  return;
                }
                if (isPassword && c1.length < 4) {
                  setDialogState(() => error = 'PASSWORD MIN 4 CHARACTERS');
                  return;
                }
                if (c1 != c2) {
                  setDialogState(() => error = 'CODES DO NOT MATCH');
                  return;
                }
                await widget.store.configureLock(
                  enabled: true,
                  isPassword: isPassword,
                  newSecret: c1,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _toast('> SECURITY LOCK ARMED.');
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _importJsonDialog() async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '> RESTORE FROM JSON BACKUP',
          style: MatrixTypography.mono(size: 12.5, weight: FontWeight.w800),
        ),
        content: TextField(
          controller: ctrl,
          maxLines: 8,
          style: MatrixTypography.mono(size: 10.5),
          decoration: const InputDecoration(
            hintText: 'Paste exported NNO-LifeHub JSON here...',
          ),
        ),
        actions: <Widget>[
          CrtButton(
            label: 'CANCEL',
            compact: true,
            onTap: () => Navigator.pop(ctx),
          ),
          CrtButton(
            label: 'RESTORE',
            filled: true,
            compact: true,
            onTap: () async {
              final ok = await widget.store.importFromJsonString(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              _toast(
                ok
                    ? '> VAULT RESTORED FROM JSON.'
                    : '! INVALID BACKUP JSON FORMAT.',
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _editFinancialBaseline() async {
    final s = widget.store.settings;
    final incCtrl =
        TextEditingController(text: s.plannedMonthlyIncome.toStringAsFixed(0));
    final capCtrl =
        TextEditingController(text: s.plannedMonthlyBudget.toStringAsFixed(0));
    PaydayFrequency freq = s.paydayFrequency;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            '> PAYDAY & BUDGET BASELINE',
            style: MatrixTypography.mono(size: 12.5, weight: FontWeight.w800),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                TextField(
                  controller: incCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'MONTHLY INCOME (₱)',
                    prefixText: '₱ ',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: capCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'PLANNED MONTHLY BUDGET (₱)',
                    prefixText: '₱ ',
                  ),
                ),
                const SizedBox(height: 10),
                for (final f in PaydayFrequency.values)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: InkWell(
                      onTap: () => setDialogState(() => freq = f),
                      child: CrtTag(label: f.label, filled: freq == f),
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
              label: 'SAVE',
              filled: true,
              compact: true,
              onTap: () async {
                final inc = double.tryParse(incCtrl.text.replaceAll(',', '')) ??
                    s.plannedMonthlyIncome;
                final cap = double.tryParse(capCtrl.text.replaceAll(',', '')) ??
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

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    final store = widget.store;
    final s = store.settings;

    return Scaffold(
      backgroundColor: mx.canvas,
      appBar: AppBar(
        backgroundColor: mx.surface,
        elevation: 0,
        iconTheme: IconThemeData(color: mx.primaryBright),
        title: Text(
          '[08] SYSTEM SETTINGS // NNO-LIFEHUB',
          style: MatrixTypography.mono(
            size: 12.5,
            weight: FontWeight.w800,
            color: mx.primaryBright,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.2),
          child: Container(height: 1.2, color: mx.borderBright),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
        children: <Widget>[
          // Display & Theme
          CrtFrame(
            title: 'DISPLAY & MATRIX INTERFACE',
            invertedHeader: true,
            child: Column(
              children: <Widget>[
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'MATRIX DARK MODE',
                    style: MatrixTypography.mono(size: 12, weight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    s.darkMode
                        ? 'ACTIVE: Matrix Phosphor Green CRT'
                        : 'ACTIVE: 1-Bit Retro Paper Light',
                    style: MatrixTypography.mono(size: 10, color: mx.textSecondary),
                  ),
                  value: s.darkMode,
                  onChanged: (v) => store.updateSettings(s.copyWith(darkMode: v)),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'CRT SCANLINE OVERLAY',
                    style: MatrixTypography.mono(size: 12, weight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Subtle retro terminal scanline texture',
                    style: MatrixTypography.mono(size: 10, color: mx.textSecondary),
                  ),
                  value: s.crtScanlines,
                  onChanged: (v) =>
                      store.updateSettings(s.copyWith(crtScanlines: v)),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '24-HOUR ALIGNED CLOCK',
                    style: MatrixTypography.mono(size: 12, weight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    s.use24HourTime
                        ? 'FORMAT: 14:30 (5-CHAR FIXED WIDTH)'
                        : 'FORMAT: 02:30 PM (8-CHAR FIXED WIDTH)',
                    style: MatrixTypography.mono(size: 10, color: mx.textSecondary),
                  ),
                  value: s.use24HourTime,
                  onChanged: (v) =>
                      store.updateSettings(s.copyWith(use24HourTime: v)),
                ),
                const SizedBox(height: 6),
                CrtButton(
                  label: 'REPLAY MATRIX ASCII LOADING SCREEN',
                  icon: Icons.terminal,
                  expanded: true,
                  onTap: () {
                    Navigator.pop(context);
                    widget.onReplayBoot();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Security PIN / Password
          CrtFrame(
            title: 'SECURITY // PIN OR PASSWORD LOCK',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'STATUS:',
                      style: MatrixTypography.mono(size: 11, color: mx.textSecondary),
                    ),
                    CrtTag(
                      label: s.lockEnabled
                          ? (s.lockIsPassword ? 'PASSWORD ARMED' : 'PIN ARMED')
                          : 'UNLOCKED',
                      color: s.lockEnabled ? mx.primary : mx.textMuted,
                      filled: s.lockEnabled,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: CrtButton(
                        label: s.lockEnabled ? 'CHANGE PIN/PASS' : 'SET PIN / PASSWORD',
                        icon: Icons.lock_outline,
                        filled: !s.lockEnabled,
                        onTap: _configureSecurityDialog,
                      ),
                    ),
                    if (s.lockEnabled) ...<Widget>[
                      const SizedBox(width: 8),
                      CrtButton(
                        label: 'LOCK NOW',
                        filled: true,
                        onTap: () {
                          Navigator.pop(context);
                          widget.onLockNow();
                        },
                      ),
                    ],
                  ],
                ),
                if (s.lockEnabled) ...<Widget>[
                  const SizedBox(height: 8),
                  CrtButton(
                    label: 'DISABLE LOCK PROTECTION',
                    danger: true,
                    expanded: true,
                    compact: true,
                    onTap: () async {
                      await store.configureLock(enabled: false, isPassword: false);
                      _toast('> VAULT LOCK DISABLED.');
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Financial Baseline
          CrtFrame(
            title: 'GOAL PLANNER & PHP BUDGET BASELINE',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'MONTHLY INCOME : ${HubFormat.php(s.plannedMonthlyIncome)}',
                  style: MatrixTypography.mono(size: 11.5),
                ),
                Text(
                  'MONTHLY CAP    : ${HubFormat.php(s.plannedMonthlyBudget)}',
                  style: MatrixTypography.mono(size: 11.5),
                ),
                Text(
                  'PAYDAY CYCLE   : ${s.paydayFrequency.label}',
                  style: MatrixTypography.mono(size: 11.5),
                ),
                Text(
                  'SAVINGS ROOM   : ${HubFormat.php(store.availableSavingsPerPayday)} / PAYDAY',
                  style: MatrixTypography.mono(
                    size: 11.5,
                    weight: FontWeight.w800,
                    color: mx.primaryBright,
                  ),
                ),
                const SizedBox(height: 10),
                CrtButton(
                  label: 'EDIT PAYDAY & BUDGET BASELINE',
                  expanded: true,
                  onTap: _editFinancialBaseline,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Data Backup & Export
          CrtFrame(
            title: 'DATA BACKUP, EXPORT & RESTORE',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: CrtButton(
                        label: 'SAVE & SHARE JSON',
                        icon: Icons.backup_outlined,
                        filled: true,
                        compact: true,
                        onTap: () async {
                          final file = await store.saveBackupSnapshot();
                          await _loadBackups();
                          _toast('> SAVED: ${file.path.split(Platform.pathSeparator).last}');
                          try {
                            await Share.shareXFiles(
                              <XFile>[XFile(file.path)],
                              subject: 'NNO-LifeHub Backup JSON',
                            );
                          } catch (_) {}
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CrtButton(
                        label: 'EXPORT PHP CSV',
                        icon: Icons.table_view_outlined,
                        compact: true,
                        onTap: () async {
                          final file = await store.saveCsvExportFile();
                          _toast('> CSV EXPORTED: ${file.path.split(Platform.pathSeparator).last}');
                          try {
                            await Share.shareXFiles(
                              <XFile>[XFile(file.path)],
                              subject: 'NNO-LifeHub PHP Ledger CSV',
                            );
                          } catch (_) {}
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: CrtButton(
                        label: 'COPY JSON',
                        icon: Icons.copy,
                        compact: true,
                        onTap: () async {
                          await Clipboard.setData(
                            ClipboardData(text: store.exportJson()),
                          );
                          _toast('> FULL JSON BACKUP COPIED TO CLIPBOARD.');
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CrtButton(
                        label: 'RESTORE JSON',
                        icon: Icons.restore,
                        compact: true,
                        onTap: _importJsonDialog,
                      ),
                    ),
                  ],
                ),
                if (_backups.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Text(
                    'LOCAL SNAPSHOTS (TAP TO RESTORE):',
                    style: MatrixTypography.mono(
                      size: 10,
                      color: mx.textSecondary,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ..._backups.take(5).map((f) {
                    final name = f.path.split(Platform.pathSeparator).last;
                    return InkWell(
                      onTap: () async {
                        final raw = await f.readAsString();
                        final ok = await store.importFromJsonString(raw);
                        _toast(
                          ok
                              ? '> RESTORED SNAPSHOT $name'
                              : '! FAILED TO RESTORE SNAPSHOT',
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          '> $name',
                          style: MatrixTypography.mono(
                            size: 10.5,
                            color: mx.info,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
                Divider(color: mx.border, height: 22),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: CrtButton(
                        label: 'LOAD DEMO DATA',
                        compact: true,
                        onTap: () async {
                          await store.resetToDemoData();
                          _toast('> DEMO DATA LOADED.');
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CrtButton(
                        label: 'WIPE ALL DATA',
                        danger: true,
                        compact: true,
                        onTap: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(
                                '> CONFIRM DATA WIPE',
                                style: MatrixTypography.mono(
                                  size: 12.5,
                                  weight: FontWeight.w800,
                                  color: mx.danger,
                                ),
                              ),
                              content: Text(
                                'This clears tasks, notes, transactions, bills, and goals. Export a JSON backup first if needed.',
                                style: MatrixTypography.mono(size: 11),
                              ),
                              actions: <Widget>[
                                CrtButton(
                                  label: 'CANCEL',
                                  compact: true,
                                  onTap: () => Navigator.pop(ctx, false),
                                ),
                                CrtButton(
                                  label: 'WIPE',
                                  danger: true,
                                  compact: true,
                                  onTap: () => Navigator.pop(ctx, true),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) {
                            await store.clearAllData();
                            _toast('> VAULT CLEARED.');
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
