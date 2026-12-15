import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'settings.dart';
import 'theme.dart';

Future<void> openSettings(BuildContext context) {
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (context, a, b) => const SettingsPage(),
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.06),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    ),
  );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = AuraTheme.isDark(context);
    final overlay =
        (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemNavigationBarIconBrightness:
          dark ? Brightness.light : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(gradient: AuraTheme.background(dark)),
          child: SafeArea(
            child: ListenableBuilder(
              listenable: Settings.instance,
              builder: (context, _) {
                final s = Settings.instance;
                final cs = Theme.of(context).colorScheme;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 4, 14, 0),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_back_rounded),
                            onPressed: () => Navigator.of(context).maybePop(),
                          ),
                          Text(
                            tr('تنظیمات', 'Settings'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
                        children: [
                          _Section(
                            icon: Icons.palette_rounded,
                            title: tr('ظاهر', 'Appearance'),
                            child: _Segmented<ThemeMode>(
                              value: s.themeMode,
                              onChanged: s.setThemeMode,
                              options: [
                                _Opt(ThemeMode.light, tr('روشن', 'Light'),
                                    Icons.light_mode_rounded),
                                _Opt(ThemeMode.dark, tr('تاریک', 'Dark'),
                                    Icons.dark_mode_rounded),
                                _Opt(ThemeMode.system, tr('خودکار', 'Auto'),
                                    Icons.brightness_auto_rounded),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          _Section(
                            icon: Icons.language_rounded,
                            title: tr('زبان', 'Language'),
                            child: _Segmented<String>(
                              value: s.lang,
                              onChanged: s.setLang,
                              options: const [
                                _Opt('fa', 'فارسی', null),
                                _Opt('en', 'English', null),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          _Section(
                            icon: Icons.music_note_rounded,
                            title: tr('حداقل مدت آهنگ', 'Minimum song length'),
                            hint: tr(
                              'فایل‌های کوتاه‌تر مثل ویس و صداهای کوتاه توی لیست نمایش داده نمی‌شن.',
                              'Shorter files like voice notes and clips are hidden from the lists.',
                            ),
                            child: _Segmented<int>(
                              value: s.minSeconds,
                              onChanged: s.setMinSeconds,
                              options: [
                                _Opt(30, tr('۳۰ ثانیه', '30 s'), null),
                                _Opt(60, tr('۶۰ ثانیه', '60 s'), null),
                                _Opt(120, tr('۲ دقیقه', '2 min'), null),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          _Section(
                            icon: Icons.graphic_eq_rounded,
                            title: tr('درباره', 'About'),
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                'Aura Music  •  v1.0.0',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: cs.onSurface.withValues(alpha: 0.65),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? hint;
  final Widget child;

  const _Section({
    required this.icon,
    required this.title,
    required this.child,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AuraTheme.tile(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 17, color: cs.primary),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
          if (hint != null) ...[
            const SizedBox(height: 8),
            Text(
              hint!,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.5,
                color: cs.onSurface.withValues(alpha: 0.55),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Opt<T> {
  final T value;
  final String label;
  final IconData? icon;
  const _Opt(this.value, this.label, this.icon);
}

/// کلید انتخاب با نشانگر لغزان
class _Segmented<T> extends StatelessWidget {
  final List<_Opt<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  const _Segmented({
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final n = options.length;
    var i = options.indexWhere((o) => o.value == value);
    if (i < 0) i = 0;
    final x = n == 1 ? 0.0 : -1 + 2 * i / (n - 1);

    return Container(
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: cs.onSurface.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: AlignmentDirectional(x, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: cs.surface,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.10),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final o in options)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onChanged(o.value);
                    },
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (o.icon != null) ...[
                            Icon(
                              o.icon,
                              size: 16,
                              color: o.value == value
                                  ? cs.primary
                                  : cs.onSurface.withValues(alpha: 0.55),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            o.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: o.value == value
                                  ? cs.primary
                                  : cs.onSurface.withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}