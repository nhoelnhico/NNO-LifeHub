import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/matrix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/ascii_skeleton.dart';
import '../../core/widgets/crt_frame.dart';
import '../../data/store/lifehub_store.dart';
import '../budget/budget_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../goals/goal_planner_screen.dart';
import '../notes/personal_matter_screen.dart';
import '../planner/planner_screen.dart';
import '../settings/settings_screen.dart';

/// Main Retro Matrix / 1-Bit HUD Shell with:
/// - Live aligned Date & Time terminal status bar (ticks every second)
/// - [≡] Quick Module Matrix jumper for all 8 features
/// - Crisp 5-tab 1-bit retro bottom dock (inspired by Reference 3)
/// - Matrix ASCII Skeleton loading state when hydrating
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.store,
    required this.onReplayBoot,
    required this.onLockNow,
  });

  final LifeHubStore store;
  final VoidCallback onReplayBoot;
  final VoidCallback onLockNow;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0; // 0=DASH, 1=PLAN, 2=DIARY, 3=CASH, 4=GOALS
  int _cashSubTab = 0; // 0=BUDGET, 1=BILLS, 2=REPORTS
  bool _switchingSkeleton = false;
  DateTime _clock = DateTime.now();
  Timer? _clockTimer;

  static const List<String> _tabTitles = <String>[
    '[01] DASHBOARD',
    '[03] PERSONAL PLANNER',
    '[02] PERSONAL MATTER // DIARY',
    '[04] PHP FINANCE & ANALYTICS',
    '[05] WISHLIST & GOAL PLANNER',
  ];

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _clock = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  void _selectTab(int idx, {bool withSkeleton = false}) {
    if (idx == _tabIndex && !withSkeleton) return;
    if (withSkeleton) {
      setState(() {
        _tabIndex = idx;
        _switchingSkeleton = true;
      });
      Future<void>.delayed(const Duration(milliseconds: 220), () {
        if (mounted) setState(() => _switchingSkeleton = false);
      });
    } else {
      setState(() => _tabIndex = idx);
    }
  }

  void _openCashSubTab(int subTab) {
    setState(() {
      _tabIndex = 3;
      _cashSubTab = subTab;
    });
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AnimatedBuilder(
          animation: widget.store,
          builder: (_, _) => SettingsScreen(
            store: widget.store,
            onReplayBoot: widget.onReplayBoot,
            onLockNow: widget.onLockNow,
          ),
        ),
      ),
    );
  }

  void _openModuleMatrixSheet() {
    final mx = context.mx;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              '> NNO-LIFEHUB // ALL 8 MODULES',
              style: MatrixTypography.mono(
                size: 12.5,
                weight: FontWeight.w800,
                color: mx.primaryBright,
              ),
            ),
            const SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 3.1,
              physics: const NeverScrollableScrollPhysics(),
              children: <Widget>[
                CrtButton(
                  label: '01 DASHBOARD',
                  compact: true,
                  onTap: () {
                    Navigator.pop(ctx);
                    _selectTab(0, withSkeleton: true);
                  },
                ),
                CrtButton(
                  label: '02 NOTES / DIARY',
                  compact: true,
                  onTap: () {
                    Navigator.pop(ctx);
                    _selectTab(2, withSkeleton: true);
                  },
                ),
                CrtButton(
                  label: '03 PLANNER',
                  compact: true,
                  onTap: () {
                    Navigator.pop(ctx);
                    _selectTab(1, withSkeleton: true);
                  },
                ),
                CrtButton(
                  label: '04 PHP BUDGET',
                  compact: true,
                  onTap: () {
                    Navigator.pop(ctx);
                    _openCashSubTab(0);
                  },
                ),
                CrtButton(
                  label: '05 GOAL PLANNER',
                  filled: true,
                  compact: true,
                  onTap: () {
                    Navigator.pop(ctx);
                    _selectTab(4, withSkeleton: true);
                  },
                ),
                CrtButton(
                  label: '06 BILLS & SUBS',
                  compact: true,
                  onTap: () {
                    Navigator.pop(ctx);
                    _openCashSubTab(1);
                  },
                ),
                CrtButton(
                  label: '07 REPORTS',
                  compact: true,
                  onTap: () {
                    Navigator.pop(ctx);
                    _openCashSubTab(2);
                  },
                ),
                CrtButton(
                  label: '08 SETTINGS',
                  compact: true,
                  onTap: () {
                    Navigator.pop(ctx);
                    _openSettings();
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    final store = widget.store;
    final use24h = store.settings.use24HourTime;

    return Stack(
      children: <Widget>[
        Scaffold(
          backgroundColor: mx.canvas,
          body: SafeArea(
            child: Column(
              children: <Widget>[
                // Top Persistent Matrix Terminal Header with Live Aligned Date/Time
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
                  decoration: BoxDecoration(
                    color: mx.surface,
                    border: Border(
                      bottom: BorderSide(color: mx.borderBright, width: 1.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          InkWell(
                            onTap: _openModuleMatrixSheet,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: mx.primary,
                                borderRadius: BorderRadius.circular(2),
                              ),
                              child: Text(
                                'NNO',
                                style: MatrixTypography.mono(
                                  size: 11,
                                  weight: FontWeight.w900,
                                  color: mx.invertedText,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              HubFormat.hudClock(_clock, use24h: use24h),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: MatrixTypography.mono(
                                size: 11,
                                weight: FontWeight.w700,
                                color: mx.primaryBright,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: _openModuleMatrixSheet,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.apps,
                                size: 18,
                                color: mx.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          InkWell(
                            onTap: _openSettings,
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Icon(
                                Icons.settings_outlined,
                                size: 18,
                                color: mx.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _tabIndex == 3
                            ? switch (_cashSubTab) {
                                1 => '[06] BILLS & SUBSCRIPTIONS',
                                2 => '[07] REPORTS & ANALYTICS',
                                _ => '[04] BUDGET TRACKER (PHP ₱)',
                              }
                            : _tabTitles[_tabIndex],
                        style: MatrixTypography.mono(
                          size: 10.5,
                          weight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: mx.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),

                // Active Body or Matrix ASCII Skeleton Loading Frame
                Expanded(
                  child: (store.isLoading || _switchingSkeleton)
                      ? AsciiPageSkeleton(
                          moduleName: _tabTitles[_tabIndex],
                        )
                      : switch (_tabIndex) {
                          0 => DashboardScreen(
                              store: store,
                              onNavigateTab: (i) => _selectTab(i),
                              onOpenCashSubTab: _openCashSubTab,
                              onOpenSettings: _openSettings,
                            ),
                          1 => PlannerScreen(store: store),
                          2 => PersonalMatterScreen(store: store),
                          3 => CashHubScreen(
                              store: store,
                              subTab: _cashSubTab,
                              onSubTabChanged: (s) =>
                                  setState(() => _cashSubTab = s),
                            ),
                          _ => GoalPlannerScreen(store: store),
                        },
                ),

                // Retro 1-Bit Framed Bottom Navigation Dock (Reference 3 inspired!)
                Container(
                  padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
                  decoration: BoxDecoration(
                    color: mx.surface,
                    border: Border(
                      top: BorderSide(color: mx.borderBright, width: 1.5),
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      _dockTab(0, Icons.dashboard_outlined, 'DASH'),
                      _dockTab(1, Icons.grid_on, 'PLAN'),
                      _dockTab(2, Icons.menu_book_outlined, 'DIARY'),
                      _dockTab(3, Icons.account_balance_wallet_outlined, 'CASH'),
                      _dockTab(4, Icons.flag_outlined, 'GOALS'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        CrtScanlineOverlay(enabled: store.settings.crtScanlines),
      ],
    );
  }

  Widget _dockTab(int index, IconData icon, String label) {
    final mx = context.mx;
    final active = _tabIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => _selectTab(index),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: active ? mx.primary : mx.canvas,
            border: Border.all(
              color: active ? mx.primaryBright : mx.border,
              width: active ? 1.5 : 1.0,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                icon,
                size: 17,
                color: active ? mx.invertedText : mx.primary,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: MatrixTypography.mono(
                  size: 9.5,
                  weight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: active ? mx.invertedText : mx.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
