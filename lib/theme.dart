import 'package:flutter/material.dart';

class AuraTheme {
  /// نقره‌ای فولادی
  static const Color accent = Color(0xFFB3BBC9);
  static const Color accent2 = Color(0xFF7C8596);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static ThemeData build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF8A93A3),
      brightness: brightness,
    ).copyWith(
      primary: dark ? const Color(0xFFD3D9E4) : const Color(0xFF3A4352),
      onPrimary: dark ? const Color(0xFF15181D) : Colors.white,
      surface: dark ? const Color(0xFF1A1D22) : Colors.white,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'Vazirmatn',
      scaffoldBackgroundColor:
          dark ? const Color(0xFF0C0D10) : const Color(0xFFE4E8EF),
    );
  }

  static LinearGradient background(bool dark) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: dark
            ? const [Color(0xFF16181D), Color(0xFF0C0D10)]
            : const [Color(0xFFFBFCFE), Color(0xFFE4E8EF)],
      );

  static List<BoxShadow> shadow(bool dark) => [
        BoxShadow(
          color: Colors.black.withValues(alpha: dark ? 0.30 : 0.06),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  /// کارت‌های برجسته (پنجره‌ها و دکمه‌ها)
  static BoxDecoration card(
    BuildContext context, {
    double radius = 20,
    bool highlighted = false,
  }) {
    final dark = isDark(context);
    final cs = Theme.of(context).colorScheme;
    return BoxDecoration(
      color: highlighted
          ? Color.alphaBlend(
              cs.primary.withValues(alpha: dark ? 0.18 : 0.10),
              cs.surface,
            )
          : cs.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: highlighted
            ? cs.primary.withValues(alpha: 0.30)
            : (dark
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFFE3E7EE)),
      ),
      boxShadow: shadow(dark),
    );
  }

  /// ردیف‌های تخت و مدرن (لیست آهنگ‌ها)
  static BoxDecoration tile(
    BuildContext context, {
    double radius = 16,
    bool highlighted = false,
  }) {
    final dark = isDark(context);
    final cs = Theme.of(context).colorScheme;
    return BoxDecoration(
      color: highlighted
          ? cs.primary.withValues(alpha: dark ? 0.16 : 0.10)
          : (dark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.white.withValues(alpha: 0.70)),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: highlighted
            ? cs.primary.withValues(alpha: 0.30)
            : (dark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.white.withValues(alpha: 0.9)),
      ),
    );
  }
}