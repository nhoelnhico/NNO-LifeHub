import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../ascii/ascii_art_catalog.dart';
import '../theme/matrix_theme.dart';
import '../utils/formatters.dart';

/// Animated Matrix Digital Rain + Crisp Readable NNO-LifeHub ASCII Boot Screen.
class MatrixSplashScreen extends StatefulWidget {
  const MatrixSplashScreen({
    super.key,
    required this.onComplete,
    this.duration = const Duration(milliseconds: 2800),
  });

  final VoidCallback onComplete;
  final Duration duration;

  @override
  State<MatrixSplashScreen> createState() => _MatrixSplashScreenState();
}

class _MatrixSplashScreenState extends State<MatrixSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _doneTimer;
  final List<_RainColumn> _columns = <_RainColumn>[];
  final math.Random _rng = math.Random(20261225);

  static const List<String> _bootLogs = <String>[
    '> BOOTING NNO-LIFEHUB KERNEL v1.0',
    '> MOUNTING LOCAL ENCRYPTED VAULT [OK]',
    '> ALIGNING PHT DATE/TIME MATRIX [OK]',
    '> LOADING PHP BUDGET & GOAL ENGINE [OK]',
    '> READY // ENTERING LIFEHUB_',
  ];

  @override
  void initState() {
    super.initState();
    for (int i = 0; i < 34; i++) {
      _columns.add(
        _RainColumn(
          offset: _rng.nextDouble(),
          speed: 0.55 + _rng.nextDouble() * 1.15,
          length: 7 + _rng.nextInt(12),
          seed: _rng.nextInt(9999),
        ),
      );
    }

    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..forward();

    _doneTimer = Timer(widget.duration + const Duration(milliseconds: 220), () {
      if (mounted) widget.onComplete();
    });
  }

  @override
  void dispose() {
    _doneTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF050905);
    const bright = Color(0xFFD2FF72);
    const primary = Color(0xFF9DF048);
    const dim = Color(0xFF284D24);

    return Scaffold(
      backgroundColor: bg,
      body: GestureDetector(
        onTap: () {
          _doneTimer?.cancel();
          widget.onComplete();
        },
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final p = _controller.value;
            final visibleLogs = ((p * (_bootLogs.length + 0.6)).floor())
                .clamp(1, _bootLogs.length);

            return Stack(
              children: <Widget>[
                // Falling Matrix digital rain layer
                Positioned.fill(
                  child: CustomPaint(
                    painter: _MatrixRainPainter(
                      progress: p,
                      columns: _columns,
                    ),
                  ),
                ),
                // Soft radial vignette so center ASCII banner is razor-sharp & readable
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        radius: 0.85,
                        colors: <Color>[
                          bg.withValues(alpha: 0.88),
                          bg.withValues(alpha: 0.55),
                          bg.withValues(alpha: 0.92),
                        ],
                      ),
                    ),
                  ),
                ),
                // Centered crisp ASCII art & boot diagnostics
                SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 18,
                              ),
                              decoration: BoxDecoration(
                                color: bg.withValues(alpha: 0.90),
                                border: Border.all(color: primary, width: 1.5),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: primary.withValues(alpha: 0.28),
                                    blurRadius: 20,
                                  ),
                                ],
                              ),
                              child: Column(
                                children: <Widget>[
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: <Widget>[
                                      Text(
                                        'SYS://NNO-OS',
                                        style: MatrixTypography.mono(
                                          size: 10,
                                          color: primary,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        'MATRIX // ASCII',
                                        style: MatrixTypography.mono(
                                          size: 10,
                                          color: dim.withValues(alpha: 0.95),
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      AsciiArtCatalog.appBanner,
                                      softWrap: false,
                                      style: MatrixTypography.mono(
                                        size: 13.5,
                                        weight: FontWeight.w800,
                                        color: bright,
                                        height: 1.12,
                                        letterSpacing: 0.5,
                                        glow: true,
                                        glowColor: primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Container(height: 1, color: dim),
                                  const SizedBox(height: 12),
                                  Text(
                                    HubFormat.asciiBar(p, length: 20),
                                    style: MatrixTypography.mono(
                                      size: 12,
                                      weight: FontWeight.w700,
                                      color: primary,
                                      glow: true,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        for (int i = 0; i < visibleLogs; i++)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(bottom: 3),
                                            child: Text(
                                              _bootLogs[i],
                                              style: MatrixTypography.mono(
                                                size: 10.5,
                                                color: i == visibleLogs - 1
                                                    ? bright
                                                    : primary.withValues(
                                                        alpha: 0.72,
                                                      ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              '[ TAP ANYWHERE TO SKIP ]',
                              style: MatrixTypography.mono(
                                size: 10,
                                color: primary.withValues(alpha: 0.65),
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RainColumn {
  const _RainColumn({
    required this.offset,
    required this.speed,
    required this.length,
    required this.seed,
  });

  final double offset;
  final double speed;
  final int length;
  final int seed;
}

class _MatrixRainPainter extends CustomPainter {
  const _MatrixRainPainter({
    required this.progress,
    required this.columns,
  });

  final double progress;
  final List<_RainColumn> columns;

  static const String _glyphs = '01NNO:#+=*/|<>[]{}7935';

  @override
  void paint(Canvas canvas, Size size) {
    final colWidth = size.width / columns.length;
    const rowHeight = 16.0;
    final rowsCount = (size.height / rowHeight).ceil() + 2;

    for (int c = 0; c < columns.length; c++) {
      final col = columns[c];
      final headRow =
          (((progress * col.speed * 1.9) + col.offset) * (rowsCount + col.length))
                  .floor() %
              (rowsCount + col.length);

      for (int t = 0; t < col.length; t++) {
        final r = headRow - t;
        if (r < 0 || r > rowsCount) continue;

        final fade = 1.0 - (t / col.length);
        final isHead = t == 0;
        final glyphIdx =
            (col.seed + r * 7 + (progress * 18).floor() + c * 3) % _glyphs.length;
        final ch = _glyphs[glyphIdx];

        final tp = TextPainter(
          text: TextSpan(
            text: ch,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              fontWeight: isHead ? FontWeight.w800 : FontWeight.w500,
              color: isHead
                  ? const Color(0xFFE0FF98).withValues(alpha: 0.92)
                  : const Color(0xFF72D944).withValues(alpha: fade * 0.42),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();

        tp.paint(canvas, Offset(c * colWidth + 2, r * rowHeight));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MatrixRainPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
