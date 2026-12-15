import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'effects.dart';
import 'library.dart';
import 'library_pages.dart';
import 'playlist_pages.dart';
import 'settings.dart';
import 'settings_page.dart';
import 'songs_page.dart';
import 'theme.dart';
import 'widgets.dart';

class _TabInfo {
  final String fa;
  final String en;
  final IconData icon;
  const _TabInfo(this.fa, this.en, this.icon);
  String get title => tr(fa, en);
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const List<_TabInfo> _tabs = [
    _TabInfo('آهنگ‌ها', 'Songs', Icons.music_note_rounded),
    _TabInfo('لیست پخش', 'Playlists', Icons.queue_music_rounded),
    _TabInfo('بیشترین پخش', 'Top played', Icons.emoji_events_rounded),
    _TabInfo('اخیر', 'Recent', Icons.history_rounded),
    _TabInfo('لایک‌شده‌ها', 'Liked', Icons.favorite_rounded),
  ];

  final PageController _pages = PageController();
  int _index = 0;
  bool _jumping = false;

  @override
  void initState() {
    super.initState();
    Library.instance.load();
    if (Settings.instance.reopenSettings) {
      Settings.instance.reopenSettings = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) openSettings(context);
      });
    }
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
      duration: const Duration(milliseconds: 360),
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

  Widget _header(ColorScheme cs, bool dark) {
    final titleColors = dark
        ? const [Color(0xFFF2F4F8), Color(0xFF9AA4B5)]
        : const [Color(0xFF3A4352), Color(0xFF8A93A3)];

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 10, 0),
      child: Row(
        children: [
          NoteBurst(
            color: cs.primary,
            child: ShaderMask(
              shaderCallback: (rect) =>
                  LinearGradient(colors: titleColors).createShader(rect),
              blendMode: BlendMode.srcIn,
              child: const Text(
                'Aura Music',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${nf(lib.songs.length)} ${tr('آهنگ', 'songs')}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: cs.primary,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 2),
          IconButton(
            icon: const Icon(Icons.settings_rounded, size: 22),
            onPressed: () => openSettings(context),
          ),
        ],
      ),
    );
  }

  Widget _tabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
      padding: const EdgeInsets.all(4),
      height: 46,
      decoration: AuraTheme.tile(context, radius: 23),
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
      systemNavigationBarIconBrightness:
          dark ? Brightness.light : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: Scaffold(
        body: Container(
          decoration: BoxDecoration(gradient: AuraTheme.background(dark)),
          child: Stack(
            children: [
              Positioned(
                top: -100,
                right: -80,
                child: _glow(AuraTheme.accent, 280, dark ? 0.16 : 0.30),
              ),
              Positioned(
                bottom: 100,
                left: -120,
                child: _glow(AuraTheme.accent2, 300, dark ? 0.12 : 0.16),
              ),
              SafeArea(
                child: Column(
                  children: [
                    _header(cs, dark),
                    _tabBar(),
                    Expanded(
                      child: PageView(
                        controller: _pages,
                        onPageChanged: (i) {
                          if (!_jumping) setState(() => _index = i);
                        },
                        children: const [
                          SongsPage(),
                          PlaylistsPage(),
                          MostPlayedPage(),
                          RecentsPage(),
                          LikedPage(),
                        ],
                      ),
                    ),
                    const MiniPlayer(),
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
      scale: 0.92,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
        width: width,
        height: double.infinity,
        decoration: BoxDecoration(
          color: selected
              ? cs.primary.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.1 : 1.0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutBack,
              child: Icon(
                tab.icon,
                size: 20,
                color: selected
                    ? cs.primary
                    : cs.onSurface.withValues(alpha: 0.55),
              ),
            ),
            if (selected) ...[
              const SizedBox(width: 5),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    tab.title,
                    style: TextStyle(
                      fontSize: 12,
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
                offset: Offset(0, -8 * Curves.easeInOut.transform(_c.value)),
                child: child,
              ),
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AuraTheme.accent.withValues(alpha: 0.40),
                      AuraTheme.accent2.withValues(alpha: 0.16),
                    ],
                  ),
                ),
                child: Icon(widget.icon, size: 38, color: cs.primary),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              widget.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              widget.subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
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