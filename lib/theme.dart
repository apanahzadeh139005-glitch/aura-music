import 'package:flutter/material.dart';

class AuraTheme {
  static const Color accent = Color(0xFF6C7BFF);
  static const Color accent2 = Color(0xFFB07CFF);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static ThemeData build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    ).copyWith(surface: dark ? const Color(0xFF1D2026) : Colors.white);

    return ThemeData(
      useMaterial3: true,
            fontFamily: 'Vazirmatn',
      colorScheme: scheme,
      scaffoldBackgroundColor:
          dark ? const Color(0xFF0B0C0F) : const Color(0xFFD9DEE7),
    );
  }

  static LinearGradient background(bool dark) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: dark
            ? const [Color(0xFF171A20), Color(0xFF0B0C0F)]
            : const [Color(0xFFFAFBFD), Color(0xFFD9DEE7)],
      );

  static List<BoxShadow> shadow(bool dark) => [
        BoxShadow(
          color: Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];

  static BoxDecoration card(
    BuildContext context, {
    double radius = 24,
    bool highlighted = false,
  }) {
    final dark = isDark(context);
    final cs = Theme.of(context).colorScheme;
    final base = cs.surface;

    return BoxDecoration(
      color: highlighted
          ? Color.alphaBlend(
              cs.primary.withValues(alpha: dark ? 0.20 : 0.10),
              base,
            )
          : base,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: highlighted
            ? cs.primary.withValues(alpha: 0.35)
            : (dark
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFFE3E7EE)),
      ),
      boxShadow: shadow(dark),
    );
  }
}