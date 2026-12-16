import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'color_tools.dart';
import 'effects.dart';
import 'hex.dart';
import 'player_service.dart';
import 'playlist_pages.dart';
import 'settings.dart';
import 'sleep_timer.dart';
import 'song.dart';
import 'theme.dart';
import 'user_data.dart';
import 'widgets.dart';
import 'song_menu.dart';

String _fmtSpeed(double s) =>
    (s * 100).round() % 10 == 0 ? s.toStringAsFixed(1) : s.toStringAsFixed(2);

String _fmtTime(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  return '${nf(m)}:${nf(s ~/ 10)}${nf(s % 10)}';
}

String _timerLabel(SleepTimer t) {
  if (t.endOfSong) return tr('پایان آهنگ', 'End of song');
  final r = t.remaining;
  return r == null ? '' : _fmtTime(r);
}

Future<void> openPlayer(BuildContext context) {
  return Navigator.of(context).push<void>(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 520),
      reverseTransitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (context, animation, secondary) => const PlayerPage(),
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    ),
  );
}

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage>
    with TickerProviderStateMixin {
  final PlayerService service = PlayerService.instance;

  late final AnimationController _wave;
  late final AnimationController _intensity;
  late final AnimationController _playPause;
  late final AnimationController _enter;
  late final List<Animation<double>> _stagger;
  final List<StreamSubscription<dynamic>> _subs = [];

  Color _dominant = AuraTheme.accent;
  int? _colorSongId;

  @override
  void initState() {
    super.initState();
    final player = service.player;

    _wave = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
    _intensity = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
      value: player.playing ? 1 : 0,
    );
    _playPause = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
      value: player.playing ? 1 : 0,
    );
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _stagger = List.generate(
      5,
      (i) => CurvedAnimation(
        parent: _enter,
        curve: Interval(0.07 * i, 0.55 + 0.07 * i, curve: Curves.easeOutCubic),
      ),
    );

    _subs.add(player.playingStream.listen((playing) {
      if (playing) {
        _intensity.forward();
        _playPause.forward();
      } else {
        _intensity.reverse();
        _playPause.reverse();
      }
    }));
    _subs.add(player.currentIndexStream.listen((_) => _updateColor()));
    _updateColor();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _wave.dispose();
    _intensity.dispose();
    _playPause.dispose();
    _enter.dispose();
    super.dispose();
  }

  Song? _currentSong() {
    final i = service.player.currentIndex;
    final q = service.queue;
    return (i != null && i >= 0 && i < q.length) ? q[i] : null;
  }

  Future<void> _updateColor() async {
    final song = _currentSong();
    if (song == null || song.id == _colorSongId) return;
    _colorSongId = song.id;
    final c = await ColorTools.dominant(song);
    if (!mounted || _colorSongId != song.id) return;
    setState(() => _dominant = c ?? AuraTheme.accent);
  }

  void _openSpeedSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _SheetFrame(
        title: tr('سرعت پخش', 'Playback speed'),
        child: _SpeedContent(player: service.player),
      ),
    );
  }

  void _openTimerSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => _SheetFrame(
        title: tr('تایمر خواب', 'Sleep timer'),
        child: const _TimerContent(),
      ),
    );
  }

  void _openQueueSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => const _QueueSheet(),
    );
  }

  Widget _stag(int i, Widget child) {
    return FadeTransition(
      opacity: _stagger[i],
      child: SlideTransition(
        position: _stagger[i].drive(
          Tween<Offset>(begin: const Offset(0, 0.10), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = AuraTheme.isDark(context);
    final cs = Theme.of(context).colorScheme;
    final player = service.player;
    final base = dark ? const Color(0xFF0B0C0F) : const Color(0xFFF2F4F8);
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
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragEnd: (d) {
            if ((d.primaryVelocity ?? 0) > 600) {
              Navigator.of(context).maybePop();
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0.0, 0.55, 1.0],
                colors: [
                  Color.alphaBlend(
                    _dominant.withValues(alpha: dark ? 0.55 : 0.45),
                    base,
                  ),
                  Color.alphaBlend(
                    _dominant.withValues(alpha: dark ? 0.20 : 0.16),
                    base,
                  ),
                  base,
                ],
              ),
            ),
            child: SafeArea(
              child: StreamBuilder<int?>(
                stream: player.currentIndexStream,
                builder: (context, _) {
                  final song = _currentSong();
                  if (song == null) return const SizedBox.shrink();
                  return Column(
                    children: [
                      _stag(0, _topBar()),
                      Expanded(child: _stag(1, _cover(song))),
                      _stag(2, _titleBlock(song, cs)),
                      _stag(3, _actionRow(song)),
                      _stag(4, _controls(song, cs)),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 8, 0),
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            const Spacer(),
            ListenableBuilder(
              listenable: SleepTimer.instance,
              builder: (context, _) {
                final t = SleepTimer.instance;
                return _TopChip(
                  icon: Icons.bedtime_rounded,
                  label: t.active ? _timerLabel(t) : null,
                  active: t.active,
                  onTap: _openTimerSheet,
                );
              },
            ),
            const SizedBox(width: 6),
            StreamBuilder<double>(
              stream: service.player.speedStream,
              builder: (context, s) {
                final sp = s.data ?? 1.0;
                return _TopChip(
                  icon: Icons.speed_rounded,
                  label: '${_fmtSpeed(sp)}x',
                  active: (sp - 1.0).abs() > 0.01,
                  onTap: _openSpeedSheet,
                );
              },
            ),
                        const SizedBox(width: 4),
            IconButton(
              icon: const Icon(Icons.more_vert_rounded, size: 22),
              onPressed: () {
                final s = _currentSong();
                if (s != null) showSongMenu(context, s);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _cover(Song song) {
    return LayoutBuilder(
      builder: (context, c) {
        final size = math.min(c.maxWidth * 0.68, c.maxHeight * 0.78);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v < -300) {
              service.player.seekToNext();
            } else if (v > 300) {
              service.player.seekToPrevious();
            }
          },
          child: Center(
            child: SizedBox(
              width: size,
              height: size,
              child: Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: HexWavesPainter(
                        wave: _wave,
                        intensity: _intensity,
                        color: _dominant,
                      ),
                    ),
                  ),
                  AnimatedBuilder(
                    animation: Listenable.merge([_wave, _intensity]),
                    builder: (context, child) {
                      final breathe = 1 +
                          0.022 *
                              math.sin(_wave.value * 2 * math.pi * 2) *
                              _intensity.value;
                      return Transform.scale(scale: breathe, child: child);
                    },
                    child: _hexCover(song, size),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _hexCover(Song song, double size) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipPath(
              clipper: const HexClipper(),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 450),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.92, end: 1.0).animate(anim),
                    child: child,
                  ),
                ),
                child: _BigArt(
                  key: ValueKey(song.id),
                  song: song,
                  size: size,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: HexGlowBorderPainter(
                  spin: _wave,
                  colors: [AuraTheme.accent, AuraTheme.accent2, _dominant],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _titleBlock(Song song, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 6, 28, 2),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.25),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        ),
        child: Column(
          key: ValueKey(song.id),
          children: [
            Text(
              song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 3),
            Text(
              song.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: cs.onSurface.withValues(alpha: 0.62),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionRow(Song song) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _IconAction(
              icon: Icons.playlist_add_rounded,
              onTap: () => showAddToPlaylistSheet(context, song),
            ),
            LikeButton(songId: song.id),
            _IconAction(
              icon: Icons.queue_music_rounded,
              onTap: _openQueueSheet,
            ),
          ],
        ),
      ),
    );
  }

  Widget _controls(Song song, ColorScheme cs) {
    final player = service.player;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 2, 22, 12),
        child: Column(
          children: [
            SeekBar(
              player: player,
              fallback: Duration(milliseconds: song.durationMs),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StreamBuilder<bool>(
                  stream: player.shuffleModeEnabledStream,
                  builder: (context, s) {
                    final on = s.data ?? false;
                    return _IconAction(
                      icon: Icons.shuffle_rounded,
                      size: 24,
                      active: on,
                      onTap: () async {
                        await player.setShuffleModeEnabled(!on);
                        if (!on) await player.shuffle();
                      },
                    );
                  },
                ),
                _IconAction(
                  icon: Icons.skip_previous_rounded,
                  size: 34,
                  onTap: player.seekToPrevious,
                ),
                _playButton(),
                _IconAction(
                  icon: Icons.skip_next_rounded,
                  size: 34,
                  onTap: player.seekToNext,
                ),
                StreamBuilder<LoopMode>(
                  stream: player.loopModeStream,
                  builder: (context, s) {
                    final mode = s.data ?? LoopMode.off;
                    return _IconAction(
                      icon: mode == LoopMode.one
                          ? Icons.repeat_one_rounded
                          : Icons.repeat_rounded,
                      size: 24,
                      active: mode != LoopMode.off,
                      onTap: () {
                        final next = mode == LoopMode.off
                            ? LoopMode.all
                            : (mode == LoopMode.all
                                ? LoopMode.one
                                : LoopMode.off);
                        player.setLoopMode(next);
                      },
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _playButton() {
    final player = service.player;
    return Pressable(
      scale: 0.92,
      onTap: () => player.playing ? player.pause() : player.play(),
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AuraTheme.accent, AuraTheme.accent2],
          ),
          boxShadow: [
            BoxShadow(
              color: AuraTheme.accent2.withValues(alpha: 0.45),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Center(
          child: AnimatedIcon(
            icon: AnimatedIcons.play_pause,
            progress: _playPause,
            size: 32,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

class _BigArt extends StatefulWidget {
  final Song song;
  final double size;

  const _BigArt({super.key, required this.song, required this.size});

  @override
  State<_BigArt> createState() => _BigArtState();
}

class _BigArtState extends State<_BigArt> {
  late final Future<Uint8List?> _future;

  @override
  void initState() {
    super.initState();
    _future = MediaService.artwork(widget.song, size: 700);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: _future,
      builder: (context, snap) {
        final bytes = snap.data;
        if (bytes != null) {
          return Image.memory(
            bytes,
            width: widget.size,
            height: widget.size,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          );
        }
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AuraTheme.accent.withValues(alpha: 0.75),
                AuraTheme.accent2.withValues(alpha: 0.55),
              ],
            ),
          ),
          child: Icon(
            Icons.music_note_rounded,
            size: widget.size * 0.38,
            color: Colors.white.withValues(alpha: 0.9),
          ),
        );
      },
    );
  }
}

class _TopChip extends StatelessWidget {
  final IconData icon;
  final String? label;
  final bool active;
  final VoidCallback onTap;

  const _TopChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = active ? cs.primary : cs.onSurface.withValues(alpha: 0.8);
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: active
              ? cs.primary.withValues(alpha: 0.18)
              : cs.onSurface.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: color),
            if (label != null) ...[
              const SizedBox(width: 5),
              Text(
                label!,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _IconAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool active;
  final double size;

  const _IconAction({
    required this.icon,
    required this.onTap,
    this.active = false,
    this.size = 26,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      scale: 0.85,
      child: SizedBox(
        width: 44,
        height: 48,
        child: Center(
          child: Icon(
            icon,
            size: size,
            color: active ? cs.primary : cs.onSurface.withValues(alpha: 0.8),
          ),
        ),
      ),
    );
  }
}

/// نوار زمان قابل کشیدن
class SeekBar extends StatefulWidget {
  final AudioPlayer player;
  final Duration fallback;

  const SeekBar({super.key, required this.player, required this.fallback});

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final small = TextStyle(
      fontSize: 11.5,
      color: cs.onSurface.withValues(alpha: 0.6),
    );

    return StreamBuilder<Duration>(
      stream: widget.player.positionStream,
      builder: (context, snap) {
        final total = widget.player.duration ?? widget.fallback;
        final maxMs = math.max(total.inMilliseconds.toDouble(), 1.0);
        final posMs = (snap.data ?? Duration.zero)
            .inMilliseconds
            .toDouble()
            .clamp(0.0, maxMs);
        final value = (_drag ?? posMs).clamp(0.0, maxMs);

        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3.5,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                overlayShape:
                    const RoundSliderOverlayShape(overlayRadius: 16),
                activeTrackColor: cs.primary,
                inactiveTrackColor: cs.onSurface.withValues(alpha: 0.15),
                thumbColor: cs.primary,
                overlayColor: cs.primary.withValues(alpha: 0.12),
              ),
              child: Slider(
                value: value,
                min: 0,
                max: maxMs,
                onChanged: (v) => setState(() => _drag = v),
                onChangeEnd: (v) async {
                  await widget.player.seek(Duration(milliseconds: v.round()));
                  if (mounted) setState(() => _drag = null);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_fmtTime(Duration(milliseconds: value.round())),
                      style: small),
                  Text(_fmtTime(total), style: small),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Heart {
  final double angle;
  final double dist;
  final double size;
  final double delay;
  const _Heart(this.angle, this.dist, this.size, this.delay);
}

/// دکمه لایک با قلب‌های شناور
class LikeButton extends StatefulWidget {
  final int songId;
  const LikeButton({super.key, required this.songId});

  @override
  State<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends State<LikeButton>
    with SingleTickerProviderStateMixin {
  static const Color _pink = Color(0xFFFF4D6D);
  late final AnimationController _c;
  final math.Random _rnd = math.Random();
  List<_Heart> _hearts = const [];

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _spawn() {
    _hearts = List.generate(
      9,
      (i) => _Heart(
        -math.pi * (0.1 + 0.8 * _rnd.nextDouble()),
        40 + _rnd.nextDouble() * 55,
        10 + _rnd.nextDouble() * 12,
        _rnd.nextDouble() * 0.3,
      ),
    );
    _c.forward(from: 0);
  }

  Widget _heartWidget(_Heart h, double t) {
    final p = ((t - h.delay) / (1 - h.delay)).clamp(0.0, 1.0);
    final e = Curves.easeOutCubic.transform(p);
    final opacity = p < 0.6 ? 1.0 : (1 - (p - 0.6) / 0.4);
    return Transform.translate(
      offset: Offset(
        math.cos(h.angle) * h.dist * e,
        math.sin(h.angle) * h.dist * e - 14 * e,
      ),
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: Icon(Icons.favorite_rounded, size: h.size, color: _pink),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ValueListenableBuilder<Set<int>>(
      valueListenable: UserData.instance.likes,
      builder: (context, likes, child) {
        final liked = likes.contains(widget.songId);
        return Pressable(
          scale: 0.85,
          onTap: () {
            UserData.instance.toggleLike(widget.songId);
            if (!liked) _spawn();
          },
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) => Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      for (final h in _hearts) _heartWidget(h, _c.value),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 380),
                  transitionBuilder: (child, anim) => ScaleTransition(
                    scale: anim.drive(CurveTween(curve: Curves.easeOutBack)),
                    child: child,
                  ),
                  child: Icon(
                    liked
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    key: ValueKey(liked),
                    size: 27,
                    color: liked ? _pink : cs.onSurface.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// قاب مشترک پنجره‌های پایین
class _SheetFrame extends StatelessWidget {
  final String title;
  final Widget child;

  const _SheetFrame({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
      decoration: AuraTheme.card(context, radius: 26),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _ChoiceChipX extends StatelessWidget {
  final String label;
  final bool selected;
  final bool danger;
  final VoidCallback onTap;

  const _ChoiceChipX({
    required this.label,
    required this.selected,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = danger ? const Color(0xFFE5484D) : cs.primary;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? color : color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : color,
          ),
        ),
      ),
    );
  }
}

class _SpeedContent extends StatelessWidget {
  final AudioPlayer player;
  const _SpeedContent({required this.player});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<double>(
      stream: player.speedStream,
      builder: (context, s) {
        final cur = s.data ?? 1.0;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final v in const [0.5, 0.75, 1.0, 1.25, 1.5, 2.0])
              _ChoiceChipX(
                label: '${_fmtSpeed(v)}x',
                selected: (cur - v).abs() < 0.01,
                onTap: () => player.setSpeed(v),
              ),
          ],
        );
      },
    );
  }
}

class _TimerContent extends StatelessWidget {
  const _TimerContent();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: SleepTimer.instance,
      builder: (context, _) {
        final t = SleepTimer.instance;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (t.active)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  '${tr('تایمر فعال', 'Timer on')}: ${_timerLabel(t)}',
                  style: TextStyle(
                    fontSize: 13,
                    color: cs.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in const [10, 15, 30, 45, 60])
                  _ChoiceChipX(
                    label: '${nf(m)} ${tr('دقیقه', 'min')}',
                    selected: false,
                    onTap: () {
                      t.start(Duration(minutes: m));
                      Navigator.of(context).pop();
                    },
                  ),
                _ChoiceChipX(
                  label: tr('پایان آهنگ', 'End of song'),
                  selected: t.endOfSong,
                  onTap: () {
                    t.startEndOfSong();
                    Navigator.of(context).pop();
                  },
                ),
                if (t.active)
                  _ChoiceChipX(
                    label: tr('لغو تایمر', 'Cancel timer'),
                    selected: false,
                    danger: true,
                    onTap: () {
                      t.cancel();
                      Navigator.of(context).pop();
                    },
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _QueueSheet extends StatefulWidget {
  const _QueueSheet();

  @override
  State<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends State<_QueueSheet> {
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    final cur = PlayerService.instance.player.currentIndex ?? 0;
    _scroll = ScrollController(
      initialScrollOffset: math.max(0, cur - 2) * 60.0,
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = PlayerService.instance;
    final player = service.player;
    final queue = service.queue;
    final cs = Theme.of(context).colorScheme;
    final height = MediaQuery.of(context).size.height * 0.6;

    return _SheetFrame(
      title:
          '${tr('صف پخش', 'Queue')} (${nf(queue.length)})',
      child: SizedBox(
        height: height,
        child: StreamBuilder<int?>(
          stream: player.currentIndexStream,
          builder: (context, snap) {
            final current = snap.data;
            return ListView.builder(
              controller: _scroll,
              itemExtent: 60,
              itemCount: queue.length,
              itemBuilder: (context, i) {
                final song = queue[i];
                final isCurrent = i == current;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Pressable(
                    onTap: () {
                      service.handler.skipToQueueItem(i);
                      player.play();
                      Navigator.of(context).pop();
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: isCurrent
                            ? cs.primary.withValues(alpha: 0.14)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          SongArt(song: song, size: 38, radius: 11),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                    color:
                                        isCurrent ? cs.primary : cs.onSurface,
                                  ),
                                ),
                                Text(
                                  song.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color:
                                        cs.onSurface.withValues(alpha: 0.55),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isCurrent)
                            StreamBuilder<bool>(
                              stream: player.playingStream,
                              builder: (context, s) => EqBars(
                                playing: s.data ?? false,
                                color: cs.primary,
                                size: 16,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}