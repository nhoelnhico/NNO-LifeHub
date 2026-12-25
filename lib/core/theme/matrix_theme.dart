import 'package:flutter/material.dart';

/// NNO-LifeHub Retro Matrix & 1-Bit CRT Palette Extension.
/// Synthesizes all three visual references:
/// - Matrix Phosphor Dark (acid-lime phosphor on deep CRT obsidian + hardware HUD frames)
/// - 1-Bit Retro Paper Light (warm vintage Macintosh / World of Horror parchment & ink)
@immutable
class MatrixPalette extends ThemeExtension<MatrixPalette> {
  const MatrixPalette({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.primary,
    required this.primaryBright,
    required this.primaryDim,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.invertedText,
    required this.border,
    required this.borderBright,
    required this.warning,
    required this.danger,
    required this.info,
    required this.heatmapLevels,
    required this.scanlineOpacity,
  });

  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color surfaceAlt;
  final Color primary;
  final Color primaryBright;
  final Color primaryDim;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color invertedText;
  final Color border;
  final Color borderBright;
  final Color warning;
  final Color danger;
  final Color info;
  final List<Color> heatmapLevels;
  final double scanlineOpacity;

  static const MatrixPalette dark = MatrixPalette(
    isDark: true,
    canvas: Color(0xFF060A06),
    surface: Color(0xFF0C140C),
    surfaceAlt: Color(0xFF111D11),
    primary: Color(0xFFB8F25A),
    primaryBright: Color(0xFFD6FF80),
    primaryDim: Color(0xFF3E6B2E),
    textPrimary: Color(0xFFC8F776),
    textSecondary: Color(0xFF83B85A),
    textMuted: Color(0xFF4F7340),
    invertedText: Color(0xFF070C07),
    border: Color(0xFF284725),
    borderBright: Color(0xFFB8F25A),
    warning: Color(0xFFEBD95A),
    danger: Color(0xFFFF6B5B),
    info: Color(0xFF6CF0C2),
    heatmapLevels: <Color>[
      Color(0xFF111B11), // 0 entries
      Color(0xFF1E3E1C), // level 1
      Color(0xFF367328), // level 2
      Color(0xFF6AB83C), // level 3
      Color(0xFFC5F467), // level 4 peak
    ],
    scanlineOpacity: 0.06,
  );

  static const MatrixPalette light = MatrixPalette(
    isDark: false,
    canvas: Color(0xFFF3EFE0),
    surface: Color(0xFFEBE6D2),
    surfaceAlt: Color(0xFFE1DBC3),
    primary: Color(0xFF1F2B38),
    primaryBright: Color(0xFF111922),
    primaryDim: Color(0xFF576473),
    textPrimary: Color(0xFF1A222E),
    textSecondary: Color(0xFF3B4856),
    textMuted: Color(0xFF6B747E),
    invertedText: Color(0xFFF3EFE0),
    border: Color(0xFF283442),
    borderBright: Color(0xFF111922),
    warning: Color(0xFF9C6600),
    danger: Color(0xFFB52B27),
    info: Color(0xFF1E6B52),
    heatmapLevels: <Color>[
      Color(0xFFE0DAC5), // 0 entries
      Color(0xFFAEC5A0), // level 1
      Color(0xFF6C9A65), // level 2
      Color(0xFF34673A), // level 3
      Color(0xFF1B3A24), // level 4 peak
    ],
    scanlineOpacity: 0.03,
  );

  @override
  MatrixPalette copyWith({
    bool? isDark,
    Color? canvas,
    Color? surface,
    Color? surfaceAlt,
    Color? primary,
    Color? primaryBright,
    Color? primaryDim,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? invertedText,
    Color? border,
    Color? borderBright,
    Color? warning,
    Color? danger,
    Color? info,
    List<Color>? heatmapLevels,
    double? scanlineOpacity,
  }) {
    return MatrixPalette(
      isDark: isDark ?? this.isDark,
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      primary: primary ?? this.primary,
      primaryBright: primaryBright ?? this.primaryBright,
      primaryDim: primaryDim ?? this.primaryDim,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      invertedText: invertedText ?? this.invertedText,
      border: border ?? this.border,
      borderBright: borderBright ?? this.borderBright,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      info: info ?? this.info,
      heatmapLevels: heatmapLevels ?? this.heatmapLevels,
      scanlineOpacity: scanlineOpacity ?? this.scanlineOpacity,
    );
  }

  @override
  MatrixPalette lerp(ThemeExtension<MatrixPalette>? other, double t) {
    if (other is! MatrixPalette) return this;
    return MatrixPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryBright: Color.lerp(primaryBright, other.primaryBright, t)!,
      primaryDim: Color.lerp(primaryDim, other.primaryDim, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      invertedText: Color.lerp(invertedText, other.invertedText, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderBright: Color.lerp(borderBright, other.borderBright, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      info: Color.lerp(info, other.info, t)!,
      heatmapLevels: List<Color>.generate(
        heatmapLevels.length,
        (i) => Color.lerp(heatmapLevels[i], other.heatmapLevels[i], t)!,
      ),
      scanlineOpacity: scanlineOpacity + (other.scanlineOpacity - scanlineOpacity) * t,
    );
  }
}

extension MatrixContextX on BuildContext {
  MatrixPalette get mx =>
      Theme.of(this).extension<MatrixPalette>() ?? MatrixPalette.dark;
}

class MatrixTypography {
  static const String monoFamily = 'monospace';
  static const List<String> fallbackFamilies = <String>[
    'Roboto',
    'Noto Sans',
    'sans-serif',
  ];

  static TextStyle mono({
    double size = 13,
    FontWeight weight = FontWeight.w500,
    Color? color,
    double? height,
    double letterSpacing = 0.2,
    bool glow = false,
    Color? glowColor,
  }) {
    return TextStyle(
      fontFamily: monoFamily,
      fontFamilyFallback: fallbackFamilies,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
      shadows: glow && (glowColor ?? color) != null
          ? <Shadow>[
              Shadow(
                color: (glowColor ?? color)!.withValues(alpha: 0.55),
                blurRadius: 8,
              ),
            ]
          : null,
    );
  }
}

class MatrixTheme {
  static ThemeData build({required bool dark}) {
    final palette = dark ? MatrixPalette.dark : MatrixPalette.light;
    final colorScheme = ColorScheme(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: palette.primary,
      onPrimary: palette.invertedText,
      secondary: palette.info,
      onSecondary: palette.invertedText,
      error: palette.danger,
      onError: palette.invertedText,
      surface: palette.surface,
      onSurface: palette.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.canvas,
      canvasColor: palette.canvas,
      fontFamily: MatrixTypography.monoFamily,
      extensions: <ThemeExtension<dynamic>>[palette],
      textTheme: TextTheme(
        headlineSmall: MatrixTypography.mono(
          size: 18,
          weight: FontWeight.w700,
          color: palette.textPrimary,
          letterSpacing: 0.8,
        ),
        titleMedium: MatrixTypography.mono(
          size: 14,
          weight: FontWeight.w700,
          color: palette.textPrimary,
          letterSpacing: 0.6,
        ),
        bodyMedium: MatrixTypography.mono(
          size: 13,
          weight: FontWeight.w400,
          color: palette.textPrimary,
          height: 1.4,
        ),
        bodySmall: MatrixTypography.mono(
          size: 11,
          weight: FontWeight.w400,
          color: palette.textSecondary,
          height: 1.35,
        ),
        labelSmall: MatrixTypography.mono(
          size: 10,
          weight: FontWeight.w700,
          color: palette.textSecondary,
          letterSpacing: 0.8,
        ),
      ),
      dividerColor: palette.border,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.canvas,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        labelStyle: MatrixTypography.mono(size: 11, color: palette.textSecondary),
        hintStyle: MatrixTypography.mono(size: 12, color: palette.textMuted),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(2),
          borderSide: BorderSide(color: palette.border, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(2),
          borderSide: BorderSide(color: palette.borderBright, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(2),
          borderSide: BorderSide(color: palette.danger, width: 1.4),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(2),
          side: BorderSide(color: palette.borderBright, width: 1.5),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
          side: BorderSide(color: palette.borderBright, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.surfaceAlt,
        contentTextStyle: MatrixTypography.mono(
          size: 12,
          color: palette.textPrimary,
          weight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(2),
          side: BorderSide(color: palette.primary, width: 1.2),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.primary;
          return Colors.transparent;
        }),
        checkColor: WidgetStatePropertyAll(palette.invertedText),
        side: BorderSide(color: palette.borderBright, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(1)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.invertedText;
          return palette.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.primary;
          return palette.canvas;
        }),
        trackOutlineColor: WidgetStatePropertyAll(palette.borderBright),
      ),
    );
  }
}
