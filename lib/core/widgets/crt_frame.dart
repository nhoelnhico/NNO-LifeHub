import 'package:flutter/material.dart';

import '../theme/matrix_theme.dart';

/// Signature framed retro CRT / 1-bit module panel combining:
/// - Reference 1: Acid-phosphor header strip & crisp 1px terminal borders
/// - Reference 2: Tactile retro hardware console panels
/// - Reference 3: 1-bit offset shadow & crisp window chrome
class CrtFrame extends StatelessWidget {
  const CrtFrame({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.invertedHeader = false,
    this.padding = const EdgeInsets.all(12),
    this.borderColor,
    this.backgroundColor,
    this.showHardShadow = true,
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final bool invertedHeader;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Color? backgroundColor;
  final bool showHardShadow;

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    final bColor = borderColor ?? mx.border;
    final bg = backgroundColor ?? mx.surface;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: bColor, width: 1.3),
        borderRadius: BorderRadius.circular(2),
        boxShadow: showHardShadow
            ? <BoxShadow>[
                BoxShadow(
                  color: mx.isDark
                      ? mx.primary.withValues(alpha: 0.14)
                      : mx.border.withValues(alpha: 0.28),
                  offset: const Offset(3, 3),
                  blurRadius: 0,
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (title != null || trailing != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: invertedHeader ? mx.primary : mx.surfaceAlt,
                border: Border(
                  bottom: BorderSide(color: bColor, width: 1.2),
                ),
              ),
              child: Row(
                children: <Widget>[
                  if (title != null)
                    Expanded(
                      child: Text(
                        title!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MatrixTypography.mono(
                          size: 11,
                          weight: FontWeight.w800,
                          letterSpacing: 0.9,
                          color: invertedHeader ? mx.invertedText : mx.primaryBright,
                        ),
                      ),
                    ),
                  if (trailing != null) ...<Widget>[
                    const SizedBox(width: 8),
                    trailing!,
                  ],
                ],
              ),
            ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// Crisp retro 1-bit terminal button.
class CrtButton extends StatelessWidget {
  const CrtButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.filled = false,
    this.danger = false,
    this.compact = false,
    this.expanded = false,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool filled;
  final bool danger;
  final bool compact;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    final accent = danger ? mx.danger : mx.primary;
    final bg = filled ? accent : mx.surfaceAlt;
    final fg = filled ? mx.invertedText : accent;

    final content = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(2),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 12,
          vertical: compact ? 6 : 9,
        ),
        decoration: BoxDecoration(
          color: onTap == null ? mx.surface : bg,
          border: Border.all(
            color: onTap == null ? mx.border : accent,
            width: 1.3,
          ),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Row(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            if (icon != null) ...<Widget>[
              Icon(icon, size: compact ? 13 : 15, color: onTap == null ? mx.textMuted : fg),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MatrixTypography.mono(
                  size: compact ? 10.5 : 11.5,
                  weight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: onTap == null ? mx.textMuted : fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return expanded ? SizedBox(width: double.infinity, child: content) : content;
  }
}

/// Compact monospace bracket badge.
class CrtTag extends StatelessWidget {
  const CrtTag({
    super.key,
    required this.label,
    this.color,
    this.filled = false,
  });

  final String label;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    final c = color ?? mx.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: filled ? c : c.withValues(alpha: 0.12),
        border: Border.all(color: c, width: 1),
        borderRadius: BorderRadius.circular(2),
      ),
      child: Text(
        label,
        style: MatrixTypography.mono(
          size: 10,
          weight: FontWeight.w700,
          letterSpacing: 0.5,
          color: filled ? mx.invertedText : c,
        ),
      ),
    );
  }
}

/// Renders Cutout-Style Matrix ASCII art cleanly without line-wrapping distortion.
/// Features dashed cutout corner guides & phosphor glow.
class CrtAsciiCutoutBox extends StatelessWidget {
  const CrtAsciiCutoutBox({
    super.key,
    required this.asciiArt,
    this.label,
    this.height = 148,
    this.accentColor,
    this.onTap,
  });

  final String asciiArt;
  final String? label;
  final double height;
  final Color? accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    final fg = accentColor ?? mx.primaryBright;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: mx.canvas,
          border: Border.all(color: mx.borderBright.withValues(alpha: 0.7), width: 1.1),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Stack(
          children: <Widget>[
            // Subtle stipple dot grid backdrop like Reference 1 & 3
            Positioned.fill(
              child: CustomPaint(
                painter: _CutoutGridPainter(
                  color: mx.primaryDim.withValues(alpha: mx.isDark ? 0.25 : 0.18),
                ),
              ),
            ),
            // Cutout corner brackets
            Positioned(
              left: 6,
              top: 4,
              child: Text(
                '+-- CUTOUT',
                style: MatrixTypography.mono(size: 9, color: mx.textMuted),
              ),
            ),
            if (label != null)
              Positioned(
                right: 6,
                top: 4,
                child: Text(
                  '[${label!.toUpperCase()}]',
                  style: MatrixTypography.mono(
                    size: 9,
                    weight: FontWeight.w700,
                    color: mx.textSecondary,
                  ),
                ),
              ),
            Positioned(
              left: 6,
              bottom: 3,
              child: Text(
                '+--',
                style: MatrixTypography.mono(size: 9, color: mx.textMuted),
              ),
            ),
            Positioned(
              right: 6,
              bottom: 3,
              child: Text(
                '--+',
                style: MatrixTypography.mono(size: 9, color: mx.textMuted),
              ),
            ),
            // Crisp auto-fitted ASCII art (never wraps!)
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 18, 10, 14),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      asciiArt,
                      softWrap: false,
                      style: MatrixTypography.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: fg,
                        height: 1.05,
                        letterSpacing: 0.0,
                        glow: mx.isDark,
                        glowColor: mx.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CutoutGridPainter extends CustomPainter {
  const _CutoutGridPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    const step = 10.0;
    for (double y = 6; y < size.height; y += step) {
      for (double x = 6; x < size.width; x += step) {
        canvas.drawRect(Rect.fromLTWH(x, y, 1.2, 1.2), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CutoutGridPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Non-interactive CRT scanline overlay for authentic Matrix terminal atmosphere.
class CrtScanlineOverlay extends StatelessWidget {
  const CrtScanlineOverlay({super.key, required this.enabled});
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return const SizedBox.shrink();
    final mx = context.mx;
    return IgnorePointer(
      child: CustomPaint(
        painter: _ScanlinePainter(
          color: (mx.isDark ? Colors.black : mx.border)
              .withValues(alpha: mx.scanlineOpacity),
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _ScanlinePainter extends CustomPainter {
  const _ScanlinePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (double y = 0; y < size.height; y += 3.5) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1.2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ScanlinePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Crisp segmented selector bar in terminal style.
class CrtSegmentedBar<T> extends StatelessWidget {
  const CrtSegmentedBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.scrollable = false,
  });

  final List<(T value, String label)> items;
  final T selected;
  final ValueChanged<T> onSelected;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;

    Widget buildChip((T value, String label) item) {
      final active = item.$1 == selected;
      return InkWell(
        onTap: () => onSelected(item.$1),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: active ? mx.primary : mx.surface,
            border: Border.all(
              color: active ? mx.primaryBright : mx.border,
              width: 1.2,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
          alignment: Alignment.center,
          child: Text(
            item.$2,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MatrixTypography.mono(
              size: 10.5,
              weight: FontWeight.w800,
              letterSpacing: 0.6,
              color: active ? mx.invertedText : mx.textSecondary,
            ),
          ),
        ),
      );
    }

    if (scrollable) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: items
              .map((item) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: buildChip(item),
                  ))
              .toList(),
        ),
      );
    }

    return Row(
      children: items.asMap().entries.map((entry) {
        final isLast = entry.key == items.length - 1;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: isLast ? 0 : 5),
            child: buildChip(entry.value),
          ),
        );
      }).toList(),
    );
  }
}

/// Prompt-style section heading: `> TODAY'S TASKS`
class CrtSectionHeader extends StatelessWidget {
  const CrtSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final mx = context.mx;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: <Widget>[
          Text(
            '> $title',
            style: MatrixTypography.mono(
              size: 12,
              weight: FontWeight.w800,
              letterSpacing: 0.9,
              color: mx.primaryBright,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 1,
              color: mx.border,
            ),
          ),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(width: 8),
            InkWell(
              onTap: onAction,
              child: Text(
                '[$actionLabel]',
                style: MatrixTypography.mono(
                  size: 10.5,
                  weight: FontWeight.w700,
                  color: mx.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
