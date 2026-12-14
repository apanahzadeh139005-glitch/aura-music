import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'effects.dart';
import 'library.dart';
import 'songs_page.dart';
import 'theme.dart';
import 'widgets.dart';

class _TabInfo {
  final String title;
  final IconData icon;
  const _TabInfo(this.title, this.icon);
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const List<_TabInfo> _tabs = [
    _TabInfo('آهنگ‌ها', Icons.music_note_rounded),
    _TabInfo('لیست پخش', Icons.queue_music_rounded),
    _TabInfo('بیشترین پخش', Icons.emoji_events_rounded),
    _TabInfo('اخیر', Icons.history_rounded),
    _TabInfo('لایک‌شده‌ها', Icons.favorite_rounded),
  ];

  final PageController _pages = PageController();
  int _index = 0;
  bool _jumping = false;

  @override
  void initState() {
    super.initState();
    Library.instance.load();
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _select(int i) async {
    if (i == _index) return;
    setState(() => _index = i);
    _jumping = true;
    await _pages.animateToPage(
      i,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
    _jumping = false;
  }

  Widget _glow(Color color, double size, double alpha) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              NoteBurst(
                color: cs.primary,
                child: ShaderMask(
                  shaderCallback: (rect) => const LinearGradient(
                    colors: [AuraTheme.accent, AuraTheme.accent2],
                  ).createShader(rect),
                  blendMode: BlendMode.srcIn,
                  child: const Text(
                    'Aura Music',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              ListenableBuilder(
                listenable: Library.instance,
                builder: (context, _) {
                  final lib = Library.instance;
                  if (lib.loading || lib.denied) return const SizedBox.shrink();
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      '${lib.songs.length} آهنگ',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: cs.primary,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.3),
                  end: Offset.zero,
                ).animate(anim),
                child: child,
              ),
            ),
            child: Align(
              key: ValueKey(_index),
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                _tabs[_index].title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _navBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      padding: const EdgeInsets.all(6),
      height: 64,
      decoration: AuraTheme.card(context, radius: 32),
      child: LayoutBuilder(
        builder: (context, c) {
          final total = c.maxWidth;
          final selectedWidth = total * 0.34;
          final otherWidth = (total - selectedWidth) / (_tabs.length - 1);
          return Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                _NavItem(
                  tab: _tabs[i],
                  selected: i == _index,
                  width: i == _index ? selectedWidth : otherWidth,
                  onTap: () => _select(i),
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = AuraTheme.isDark(context);
    final cs = Theme.of(context).colorScheme;
    final overlay =
        (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
            systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(gradient: AuraTheme.background(dark)),
          child: Stack(
            children: [
              Positioned(
                top: -90,
                right: -70,
                child: _glow(cs.primary, 280, dark ? 0.22 : 0.18),
              ),
              Positioned(
                bottom: 120,
                left: -110,
                child: _glow(AuraTheme.accent2, 300, dark ? 0.16 : 0.14),
              ),
              SafeArea(
                child: Column(
                  children: [
                    _header(cs),
                    Expanded(
                      child: PageView(
                        controller: _pages,
                        onPageChanged: (i) {
                          if (!_jumping) setState(() => _index = i);
                        },
                        children: const [
                          SongsPage(),
                          ComingSoonPage(
                            icon: Icons.queue_music_rounded,
                            title: 'لیست پخش‌های تو',
                            subtitle:
                                'اینجا می‌تونی لیست پخش دلخواهت رو بسازی. این بخش مرحله بعد اضافه می‌شه.',
                          ),
                          ComingSoonPage(
                            icon: Icons.emoji_events_rounded,
                            title: 'بیشترین پخش',
                            subtitle:
                                'رتبه‌بندی آهنگ‌ها با تعداد پخش، با رتبه‌های طلایی، نقره‌ای و برنزی.',
                          ),
                          ComingSoonPage(
                            icon: Icons.history_rounded,
                            title: 'موزیک‌های اخیر',
                            subtitle:
                                'آهنگ‌هایی که آخرین بار گوش دادی اینجا میان.',
                          ),
                          ComingSoonPage(
                            icon: Icons.favorite_rounded,
                            title: 'لایک‌شده‌ها',
                            subtitle:
                                'آهنگ‌هایی که لایک می‌کنی اینجا جمع می‌شن.',
                          ),
                        ],
                      ),
                    ),
                    const MiniPlayer(),
                    _navBar(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final _TabInfo tab;
  final bool selected;
  final double width;
  final VoidCallback onTap;

  const _NavItem({
    required this.tab,
    required this.selected,
    required this.width,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Pressable(
      onTap: onTap,
      scale: 0.9,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
        width: width,
        height: double.infinity,
        decoration: BoxDecoration(
          color: selected
              ? cs.primary.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(26),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.12 : 1.0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: Icon(
                tab.icon,
                size: 24,
                color: selected
                    ? cs.primary
                    : cs.onSurface.withValues(alpha: 0.55),
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tab.title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ComingSoonPage extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const ComingSoonPage({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  State<ComingSoonPage> createState() => _ComingSoonPageState();
}

class _ComingSoonPageState extends State<ComingSoonPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _c,
              builder: (context, child) => Transform.translate(
                offset: Offset(0, -10 * Curves.easeInOut.transform(_c.value)),
                child: child,
              ),
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      cs.primary.withValues(alpha: 0.30),
                      AuraTheme.accent2.withValues(alpha: 0.14),
                    ],
                  ),
                ),
                child: Icon(widget.icon, size: 48, color: cs.primary),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              widget.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              widget.subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.6,
                color: cs.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}