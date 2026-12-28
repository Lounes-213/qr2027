import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Dynamic Neo-Brutalist semantic palette supporting both Light and Dark modes.
class NeoPalette {
  const NeoPalette({
    required this.isDark,
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.ink,
    required this.border,
    required this.textMuted,
    required this.checkerA,
    required this.checkerB,
    required this.shadowColor,
  });

  final bool isDark;
  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color ink;
  final Color border;
  final Color textMuted;
  final Color checkerA;
  final Color checkerB;
  final Color shadowColor;

  static const NeoPalette light = NeoPalette(
    isDark: false,
    canvas: Color(0xFFFAF6EC),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF0EAD9),
    ink: Color(0xFF0D0D0D),
    border: Color(0xFF0D0D0D),
    textMuted: Color(0xFF4A4A45),
    checkerA: Color(0xFFEDEAE1),
    checkerB: Color(0xFFD8D3C6),
    shadowColor: Color(0xFF0D0D0D),
  );

  static const NeoPalette dark = NeoPalette(
    isDark: true,
    canvas: Color(0xFF12141B),
    surface: Color(0xFF1D202A),
    surfaceMuted: Color(0xFF282C3A),
    ink: Color(0xFFF6F3EA),
    border: Color(0xFF050608), // Pure dark black borders in dark mode
    textMuted: Color(0xFFB5B3A8),
    checkerA: Color(0xFF242834),
    checkerB: Color(0xFF181B24),
    shadowColor: Color(0xFF000000),
  );
}

/// Global Neo-Brutalist accent & active palette tokens.
abstract final class NeoColors {
  static bool isDark = false;
  static NeoPalette get p => isDark ? NeoPalette.dark : NeoPalette.light;

  // Dynamic surface & ink tokens
  static Color get canvas => p.canvas;
  static Color get surface => p.surface;
  static Color get surfaceMuted => p.surfaceMuted;
  static Color get ink => p.ink;
  static Color get border => p.border;
  static Color get textMuted => p.textMuted;
  static Color get checkerA => p.checkerA;
  static Color get checkerB => p.checkerB;
  static Color get shadow => p.shadowColor;

  // Fixed dark ink used on bright neon fills (guarantees >12:1 WCAG contrast)
  static const Color onAccent = Color(0xFF0D0D0D);

  // Bold Neo-Brutalist Accent Tokens
  static const Color accent = Color(0xFFFFE135); // Electric Acid Yellow
  static const Color lime = Color(0xFFB8FF57); // Signal Lime
  static const Color cyan = Color(0xFF5CE1E6); // Cyan Volt
  static const Color pink = Color(0xFFFF6B9D); // Punch Pink
  static const Color violet = Color(0xFFC4B5FD); // Soft Violet
  static const Color peach = Color(0xFFFFB703); // Amber Warn
  static const Color danger = Color(0xFFFF595E); // Error / Destructive
}

abstract final class NeoMetrics {
  static const double border = 2.5;
  static const double borderThick = 3.2;
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const Offset shadowSm = Offset(3, 3);
  static const Offset shadowMd = Offset(5, 5);
  static const Offset shadowLg = Offset(7, 7);
}

abstract final class NeoText {
  static const String displayFont = 'SpaceGrotesk';
  static const String monoFont = 'JetBrainsMono';

  static TextStyle display(double size, {Color? color}) => TextStyle(
        fontFamily: displayFont,
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.1,
        letterSpacing: -0.02 * size,
        color: color ?? NeoColors.ink,
      );

  static TextStyle heading(double size, {Color? color}) => TextStyle(
        fontFamily: displayFont,
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.01 * size,
        color: color ?? NeoColors.ink,
      );

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
    double height = 1.4,
  }) =>
      TextStyle(
        fontFamily: displayFont,
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: color ?? NeoColors.ink,
      );

  static TextStyle mono(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color? color,
    double height = 1.35,
  }) =>
      TextStyle(
        fontFamily: monoFont,
        fontSize: size,
        fontWeight: weight,
        height: height,
        color: color ?? NeoColors.ink,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

abstract final class NeoDecoration {
  static BoxDecoration card({
    Color? color,
    Color? borderColor,
    double borderWidth = NeoMetrics.border,
    double radius = NeoMetrics.radiusMd,
    Offset shadow = NeoMetrics.shadowSm,
    bool hasShadow = true,
  }) {
    return BoxDecoration(
      color: color ?? NeoColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor ?? NeoColors.border, width: borderWidth),
      boxShadow: hasShadow && shadow != Offset.zero
          ? [
              BoxShadow(
                color: NeoColors.shadow,
                offset: shadow,
                blurRadius: 0,
                spreadRadius: 0,
              ),
            ]
          : null,
    );
  }
}

abstract final class ColorUtils {
  static double _channelLuminance(double c) {
    return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  static double relativeLuminance(Color color) {
    final r = _channelLuminance(color.r);
    final g = _channelLuminance(color.g);
    final b = _channelLuminance(color.b);
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
  }

  static double contrastRatio(Color fg, Color bg) {
    final l1 = relativeLuminance(fg);
    final l2 = relativeLuminance(bg);
    final light = math.max(l1, l2);
    final dark = math.min(l1, l2);
    return (light + 0.05) / (dark + 0.05);
  }

  static String formatContrast(double ratio) {
    if (ratio >= 10) return ratio.toStringAsFixed(1);
    return ratio.toStringAsFixed(2);
  }

  static String toHex(Color color) {
    final rgb = color.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0')}'.toUpperCase();
  }

  static Color? parseHex(String input) {
    var clean = input.trim().replaceFirst('#', '');
    if (clean.length == 3) {
      clean = clean.split('').map((c) => '$c$c').join();
    }
    if (clean.length != 6) return null;
    final value = int.tryParse(clean, radix: 16);
    if (value == null) return null;
    return Color(0xFF000000 | value);
  }

  static Color foregroundOn(Color bg) {
    return contrastRatio(const Color(0xFF0D0D0D), bg) >= contrastRatio(Colors.white, bg)
        ? const Color(0xFF0D0D0D)
        : Colors.white;
  }
}

ThemeData buildNeoTheme({bool isDark = false}) {
  final p = isDark ? NeoPalette.dark : NeoPalette.light;
  return ThemeData(
    useMaterial3: true,
    brightness: isDark ? Brightness.dark : Brightness.light,
    fontFamily: NeoText.displayFont,
    scaffoldBackgroundColor: p.canvas,
    colorScheme: isDark
        ? ColorScheme.dark(
            primary: NeoColors.accent,
            onPrimary: NeoColors.onAccent,
            secondary: NeoColors.lime,
            onSecondary: NeoColors.onAccent,
            surface: p.surface,
            onSurface: p.ink,
            error: NeoColors.danger,
            onError: NeoColors.onAccent,
          )
        : ColorScheme.light(
            primary: p.ink,
            onPrimary: NeoColors.accent,
            secondary: NeoColors.accent,
            onSecondary: NeoColors.onAccent,
            surface: p.surface,
            onSurface: p.ink,
            error: NeoColors.danger,
            onError: NeoColors.onAccent,
          ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.ink,
      selectionColor: NeoColors.accent.withValues(alpha: 0.55),
      selectionHandleColor: p.ink,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: isDark ? NeoColors.accent : NeoColors.onAccent,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: TextStyle(
        fontFamily: NeoText.displayFont,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: isDark ? NeoColors.onAccent : Colors.white,
      ),
    ),
  );
}
