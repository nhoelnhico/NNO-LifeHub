import 'package:flutter/material.dart';

import '../theme/matrix_theme.dart';
import 'crt_frame.dart';

/// Matrix-styled animated ASCII Skeleton Frame used whenever views hydrate,
/// refresh, switch tabs/datasets, or process an image-to-ASCII cutout.
class AsciiSkeletonBar extends StatefulWidget {
  const AsciiSkeletonBar({
    super.key,
    this.width = double.infinity,
    this.height = 14,
    this.chars = 24,
  });

  final double width;
  final double height;
  final int chars;

  @override
  State<AsciiSkeletonBar> createState() => _AsciiSkeletonBarState();
}

class _AsciiSkeletonBarState extends State<AsciiSkeletonBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final sweepPos = (t * (widget.chars + 6)).floor() - 3;
        final buf = StringBuffer();
        for (int i = 0; i < widget.chars; i++) {
          final dist = (i - sweepPos).abs();
          if (dist == 0) {
            buf.write('#');
          } else if (dist == 1) {
            buf.write('=');
          } else if (dist == 2) {
            buf.write(':');
          } else {
            buf.write('.');
          }
        }
        return Container(
          width: widget.width,
          height: widget.height,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: mx.surfaceAlt,
            border: Border.all(color: mx.border.withValues(alpha: 0.7), width: 1),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Text(
            buf.toString(),
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: MatrixTypography.mono(
              size: 10,
              color: mx.primary.withValues(alpha: 0.65),
              letterSpacing: 1.0,
            ),
          ),
        );
      },
    );
  }
}

/// Full framed ASCII skeleton card matching CrtFrame geometry.
class AsciiSkeletonCard extends StatelessWidget {
  const AsciiSkeletonCard({
    super.key,
    this.title = 'SYNCING MODULE...',
    this.lines = 3,
    this.includeAsciiViewport = false,
  });

  final String title;
  final int lines;
  final bool includeAsciiViewport;

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    return CrtFrame(
      title: '[ $title ]',
      trailing: Text(
        'WAIT_',
        style: MatrixTypography.mono(
          size: 10,
          color: mx.textMuted,
          weight: FontWeight.w700,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (includeAsciiViewport) ...<Widget>[
            Container(
              height: 112,
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: mx.canvas,
                border: Border.all(color: mx.border, width: 1),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  AsciiSkeletonBar(chars: 28, height: 14),
                  SizedBox(height: 6),
                  AsciiSkeletonBar(chars: 22, height: 14),
                  SizedBox(height: 6),
                  AsciiSkeletonBar(chars: 26, height: 14),
                  SizedBox(height: 6),
                  AsciiSkeletonBar(chars: 18, height: 14),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          for (int i = 0; i < lines; i++) ...<Widget>[
            AsciiSkeletonBar(
              chars: i.isEven ? 30 : 20,
              height: i == 0 ? 18 : 14,
            ),
            if (i != lines - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

/// Full-page Matrix skeleton loading screen used during tab/data hydration.
class AsciiPageSkeleton extends StatelessWidget {
  const AsciiPageSkeleton({
    super.key,
    this.moduleName = 'LOADING DATA STREAM',
  });

  final String moduleName;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        AsciiSkeletonCard(
          title: moduleName,
          lines: 2,
          includeAsciiViewport: true,
        ),
        const SizedBox(height: 12),
        const Row(
          children: <Widget>[
            Expanded(child: AsciiSkeletonCard(title: 'METRIC A', lines: 2)),
            SizedBox(width: 10),
            Expanded(child: AsciiSkeletonCard(title: 'METRIC B', lines: 2)),
          ],
        ),
        const SizedBox(height: 12),
        const AsciiSkeletonCard(title: 'TIMELINE RECORDS', lines: 4),
      ],
    );
  }
}
