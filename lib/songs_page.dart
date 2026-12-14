import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'effects.dart';
import 'library.dart';
import 'player_service.dart';
import 'song.dart';
import 'theme.dart';
import 'widgets.dart';

class SongsPage extends StatefulWidget {
  const SongsPage({super.key});

  @override
  State<SongsPage> createState() => _SongsPageState();
}

class _SongsPageState extends State<SongsPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final cs = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: Library.instance,
      builder: (context, _) {
        final lib = Library.instance;

        if (lib.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (lib.denied) return _denied();
        if (lib.songs.isEmpty) return _empty();

        final songs = lib.songs;
        return ListView.builder(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          itemCount: songs.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              return _Entrance(index: 0, child: _actions(songs, cs));
            }
            final index = i - 1;
            return _Entrance(
              index: i,
              child: SongTile(song: songs[index], index: index, songs: songs),
            );
          },
        );
      },
    );
  }

  Widget _actions(List<Song> songs, ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
      child: Row(
        children: [
          Expanded(
            child: _pill(
              icon: Icons.play_arrow_rounded,
              label: 'پخش همه',
              filled: true,
              cs: cs,
              onTap: () => PlayerService.instance.playQueue(songs, 0),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _pill(
              icon: Icons.shuffle_rounded,
              label: 'تصادفی',
              filled: false,
              cs: cs,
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

  Widget _pill({
    required IconData icon,
    required String label,
    required bool filled,
    required ColorScheme cs,
    required VoidCallback onTap,
  }) {
    final color = filled ? Colors.white : cs.primary;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 50,
        decoration: filled
            ? BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AuraTheme.accent, AuraTheme.accent2],
                ),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: AuraTheme.accent.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              )
            : AuraTheme.card(context, radius: 25),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _denied() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline_rounded, size: 48),
            const SizedBox(height: 12),
            const Text(
              'برای نمایش آهنگ‌ها باید دسترسی بدی',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: Library.instance.load,
              child: const Text('تلاش دوباره'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: openAppSettings,
              child: const Text('باز کردن تنظیمات'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.music_off_rounded, size: 48),
          const SizedBox(height: 12),
          const Text('آهنگی پیدا نشد'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: Library.instance.load,
            child: const Text('بررسی دوباره'),
          ),
        ],
      ),
    );
  }
}

/// ورود پله‌ای (فقط برای چند آیتم اول)
class _Entrance extends StatelessWidget {
  final int index;
  final Widget child;

  const _Entrance({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    if (index > 10) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + index * 70),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 28 * (1 - v)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

class SongTile extends StatelessWidget {
  final Song song;
  final int index;
  final List<Song> songs;

  const SongTile({
    super.key,
    required this.song,
    required this.index,
    required this.songs,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final service = PlayerService.instance;
    final player = service.player;

    return StreamBuilder<int?>(
      stream: player.currentIndexStream,
      builder: (context, snap) {
        final idx = snap.data;
        final currentId =
            (idx != null && idx >= 0 && idx < service.queue.length)
                ? service.queue[idx].id
                : null;
        final isCurrent = currentId == song.id;

        return Pressable(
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
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: AuraTheme.card(context, highlighted: isCurrent),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Stack(
                    children: [
                      SongArt(song: song, size: 54, radius: 18),
                      if (isCurrent)
                        Positioned.fill(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              color: Colors.black.withValues(alpha: 0.42),
                              child: Center(
                                child: StreamBuilder<bool>(
                                  stream: player.playingStream,
                                  builder: (context, s) => EqBars(
                                    playing: s.data ?? false,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: isCurrent ? cs.primary : cs.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          song.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    song.durationText,
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}