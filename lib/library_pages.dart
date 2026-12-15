import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'effects.dart';
import 'home_shell.dart';
import 'library.dart';
import 'player_service.dart';
import 'settings.dart';
import 'song.dart';
import 'songs_page.dart';
import 'theme.dart';
import 'user_data.dart';
import 'widgets.dart';

String faNum(int n) => nf(n);

Map<int, Song> _songsById() => {
      for (final s in Library.instance.songs) s.id: s,
    };

/// رنگ‌های مدال
class Metal {
  final List<Color> colors;
  final Color glow;
  final Color text;
  const Metal(this.colors, this.glow, this.text);

  static const Metal gold = Metal(
    [Color(0xFFFFF0A6), Color(0xFFFFC93C), Color(0xFFD9930D)],
    Color(0xFFFFC93C),
    Color(0xFF5A3A00),
  );
  static const Metal silver = Metal(
    [Color(0xFFFFFFFF), Color(0xFFD5DBE5), Color(0xFF9AA5B5)],
    Color(0xFFB9C2D0),
    Color(0xFF3A4252),
  );
  static const Metal bronze = Metal(
    [Color(0xFFFFD3A8), Color(0xFFE39A5B), Color(0xFFA9622A)],
    Color(0xFFE39A5B),
    Color(0xFF4A2608),
  );

  static Metal? forRank(int rank) {
    switch (rank) {
      case 1:
        return gold;
      case 2:
        return silver;
      case 3:
        return bronze;
    }
    return null;
  }
}

class _SlideGT extends GradientTransform {
  final double slide;
  const _SlideGT(this.slide);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slide, 0.0, 0.0);
  }
}

/// ورود پله‌ای (فقط برای چند آیتم اول)
class Entrance extends StatelessWidget {
  final int index;
  final Widget child;

  const Entrance({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    if (index > 9) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + index * 55),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - v)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// دکمه‌های پخش همه و تصادفی (فعلاً فقط توی صفحه لیست پخش)
class PlayActionsRow extends StatelessWidget {
  final List<Song> songs;
  const PlayActionsRow({super.key, required this.songs});

  Widget _pill(
    BuildContext context,
    ColorScheme cs, {
    required IconData icon,
    required String label,
    required bool filled,
    required VoidCallback onTap,
  }) {
    final color = filled ? Colors.white : cs.primary;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 42,
        decoration: filled
            ? BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AuraTheme.accent, AuraTheme.accent2],
                ),
                borderRadius: BorderRadius.circular(21),
              )
            : AuraTheme.tile(context, radius: 21),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      child: Row(
        children: [
          Expanded(
            child: _pill(
              context,
              cs,
              icon: Icons.play_arrow_rounded,
              label: tr('پخش همه', 'Play all'),
              filled: true,
              onTap: () => PlayerService.instance.playQueue(songs, 0),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _pill(
              context,
              cs,
              icon: Icons.shuffle_rounded,
              label: tr('تصادفی', 'Shuffle'),
              filled: false,
              onTap: () {
                final start = math.Random().nextInt(songs.length);
                PlayerService.instance.playQueue(songs, start, shuffle: true);
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// لیست ساده آهنگ‌ها
class SongListView extends StatelessWidget {
  final List<Song> songs;
  const SongListView({super.key, required this.songs});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      itemCount: songs.length,
      itemBuilder: (context, i) => Entrance(
        index: i,
        child: SongTile(song: songs[i], index: i, songs: songs),
      ),
    );
  }
}

// ───────────────────────── لایک‌شده‌ها ─────────────────────────

class LikedPage extends StatelessWidget {
  const LikedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([Library.instance, UserData.instance.likes]),
      builder: (context, _) {
        final byId = _songsById();
        final songs = UserData.instance.likes.value
            .toList()
            .reversed
            .map((id) => byId[id])
            .whereType<Song>()
            .toList();
        if (songs.isEmpty) {
          return ComingSoonPage(
            icon: Icons.favorite_rounded,
            title: tr('هنوز آهنگی لایک نکردی', 'No liked songs yet'),
            subtitle: tr(
              'توی صفحه پخش روی قلب بزن تا آهنگ مورد علاقه‌ات اینجا جمع بشه.',
              'Tap the heart in the player to collect your favorites here.',
            ),
          );
        }
        return SongListView(songs: songs);
      },
    );
  }
}

// ───────────────────────── اخیر ─────────────────────────

class RecentsPage extends StatelessWidget {
  const RecentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([Library.instance, UserData.instance.recents]),
      builder: (context, _) {
        final byId = _songsById();
        final songs = UserData.instance.recents.value
            .map((id) => byId[id])
            .whereType<Song>()
            .toList();
        if (songs.isEmpty) {
          return ComingSoonPage(
            icon: Icons.history_rounded,
            title: tr('هنوز چیزی پخش نشده', 'Nothing played yet'),
            subtitle: tr(
              'آهنگ‌هایی که گوش می‌دی به ترتیب زمان اینجا میان.',
              'Songs you listen to will show up here, newest first.',
            ),
          );
        }
        return SongListView(songs: songs);
      },
    );
  }
}

// ───────────────────────── بیشترین پخش ─────────────────────────

class MostPlayedPage extends StatelessWidget {
  const MostPlayedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([Library.instance, UserData.instance.counts]),
      builder: (context, _) {
        final byId = _songsById();
        final counts = UserData.instance.counts.value;
        final entries = counts.entries
            .where((e) => e.value > 0 && byId.containsKey(e.key))
            .toList()
          ..sort((a, b) {
            final c = b.value.compareTo(a.value);
            if (c != 0) return c;
            return byId[a.key]!.title.compareTo(byId[b.key]!.title);
          });

        if (entries.isEmpty) {
          return ComingSoonPage(
            icon: Icons.emoji_events_rounded,
            title: tr('هنوز رتبه‌ای نداریم', 'No ranking yet'),
            subtitle: tr(
              'هر آهنگی رو ۳۰ ثانیه گوش بدی یک پخش می‌گیره و اینجا رتبه‌بندی می‌شه.',
              'Listen to a song for 30 seconds and it counts as a play and gets ranked here.',
            ),
          );
        }

        final songs = [for (final e in entries) byId[e.key]!];
        final plays = [for (final e in entries) e.value];
        final hasPodium = songs.length >= 3;

        return ListView.builder(
          padding: const EdgeInsets.only(top: 2, bottom: 6),
          itemCount: songs.length + (hasPodium ? 1 : 0),
          itemBuilder: (context, i) {
            if (hasPodium && i == 0) {
              return _Podium(songs: songs, plays: plays);
            }
            final index = hasPodium ? i - 1 : i;
            return Entrance(
              index: i,
              child: RankedTile(
                song: songs[index],
                rank: index + 1,
                plays: plays[index],
                index: index,
                songs: songs,
              ),
            );
          },
        );
      },
    );
  }
}

/// مدال رتبه (درخشش متحرک برای ۳ نفر اول و تاج برای نفر اول)
class RankBadge extends StatefulWidget {
  final int rank;
  final double size;
  const RankBadge({super.key, required this.rank, this.size = 32});

  @override
  State<RankBadge> createState() => _RankBadgeState();
}

class _RankBadgeState extends State<RankBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    if (Metal.forRank(widget.rank) != null) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final size = widget.size;
    final metal = Metal.forRank(widget.rank);

    if (metal == null) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(
            nf(widget.rank),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: cs.onSurface.withValues(alpha: 0.45),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: metal.colors,
              ),
              boxShadow: [
                BoxShadow(
                  color: metal.glow.withValues(alpha: 0.45),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Text(
              nf(widget.rank),
              style: TextStyle(
                fontSize: size * 0.44,
                fontWeight: FontWeight.w900,
                color: metal.text,
              ),
            ),
          ),
          ClipOval(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final t = Curves.easeInOut.transform(
                    (_c.value * 1.6).clamp(0.0, 1.0),
                  );
                  return Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0),
                          Colors.white.withValues(alpha: 0.65),
                          Colors.white.withValues(alpha: 0),
                        ],
                        stops: const [0.35, 0.5, 0.65],
                        transform: _SlideGT(-1.2 + 2.4 * t),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          if (widget.rank == 1)
            Positioned(
              top: -size * 0.50,
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, child) => Transform.translate(
                  offset: Offset(0, -2 * math.sin(_c.value * 2 * math.pi)),
                  child: child,
                ),
                child: Transform.rotate(
                  angle: -0.25,
                  child: Text('👑', style: TextStyle(fontSize: size * 0.5)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class RankedTile extends StatelessWidget {
  final Song song;
  final int rank;
  final int plays;
  final int index;
  final List<Song> songs;

  const RankedTile({
    super.key,
    required this.song,
    required this.rank,
    required this.plays,
    required this.index,
    required this.songs,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dark = AuraTheme.isDark(context);
    final service = PlayerService.instance;
    final player = service.player;
    final metal = Metal.forRank(rank);

    return StreamBuilder<int?>(
      stream: player.currentIndexStream,
      builder: (context, snap) {
        final idx = snap.data;
        final currentId =
            (idx != null && idx >= 0 && idx < service.queue.length)
                ? service.queue[idx].id
                : null;
        final isCurrent = currentId == song.id;

        final BoxDecoration decoration = metal == null
            ? AuraTheme.tile(context, highlighted: isCurrent)
            : BoxDecoration(
                color: Color.alphaBlend(
                  metal.glow.withValues(alpha: dark ? 0.12 : 0.14),
                  dark ? const Color(0xFF1A1D22) : Colors.white,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: metal.glow.withValues(alpha: isCurrent ? 0.9 : 0.5),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: metal.glow.withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ],
              );

        return Pressable(
          scale: 0.98,
          onTap: () {
            if (isCurrent) {
              if (player.playing) {
                player.pause();
              } else {
                player.play();
              }
            } else {
              service.playQueue(songs, index);
            }
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            margin: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: metal == null ? 2 : 4,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: decoration,
            child: Row(
              children: [
                RankBadge(rank: rank, size: 32),
                const SizedBox(width: 8),
                Stack(
                  children: [
                    SongArt(song: song, size: 44, radius: 12),
                    if (isCurrent)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            color: Colors.black.withValues(alpha: 0.45),
                            child: Center(
                              child: StreamBuilder<bool>(
                                stream: player.playingStream,
                                builder: (context, s) => EqBars(
                                  playing: s.data ?? false,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                          color: isCurrent ? cs.primary : cs.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        song.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: cs.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${nf(plays)} ${tr('پخش', 'plays')}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: metal != null
                        ? metal.glow
                        : cs.onSurface.withValues(alpha: 0.45),
                  ),
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// سکوی قهرمانی برای ۳ نفر اول
class _Podium extends StatelessWidget {
  final List<Song> songs;
  final List<int> plays;
  const _Podium({required this.songs, required this.plays});

  @override
  Widget build(BuildContext context) {
    void play(int i) => PlayerService.instance.playQueue(songs, i);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 22, 14, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: _PodiumSlot(
                song: songs[1],
                plays: plays[1],
                rank: 2,
                pedestal: 44,
                onTap: () => play(1),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _PodiumSlot(
                song: songs[0],
                plays: plays[0],
                rank: 1,
                pedestal: 66,
                onTap: () => play(0),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _PodiumSlot(
                song: songs[2],
                plays: plays[2],
                rank: 3,
                pedestal: 32,
                onTap: () => play(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  final Song song;
  final int plays;
  final int rank;
  final double pedestal;
  final VoidCallback onTap;

  const _PodiumSlot({
    required this.song,
    required this.plays,
    required this.rank,
    required this.pedestal,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final metal = Metal.forRank(rank)!;
    final avatar = rank == 1 ? 70.0 : 54.0;

    return Pressable(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (rank == 1)
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.elasticOut,
              builder: (context, v, child) =>
                  Transform.scale(scale: v, child: child),
              child: const Text('👑', style: TextStyle(fontSize: 22)),
            ),
          Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: metal.colors,
              ),
              boxShadow: [
                BoxShadow(
                  color: metal.glow.withValues(alpha: 0.5),
                  blurRadius: rank == 1 ? 20 : 12,
                ),
              ],
            ),
            child: SongArt(song: song, size: avatar, radius: avatar),
          ),
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            '${nf(plays)} ${tr('پخش', 'plays')}',
            style: TextStyle(
              fontSize: 10,
              color: cs.onSurface.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(height: 5),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: Duration(milliseconds: 700 + (rank == 1 ? 250 : 0)),
            curve: Curves.easeOutBack,
            builder: (context, v, _) => Container(
              height: pedestal * v,
              alignment: Alignment.center,
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [metal.colors[1], metal.colors[2]],
                ),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Text(
                nf(rank),
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: metal.text.withValues(alpha: 0.85),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}