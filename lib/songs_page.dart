import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'effects.dart';
import 'library.dart';
import 'library_pages.dart';
import 'player_service.dart';
import 'settings.dart';
import 'song.dart';
import 'song_menu.dart';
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

    return ListenableBuilder(
      listenable: Library.instance,
      builder: (context, _) {
        final lib = Library.instance;
        if (lib.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (lib.denied) return _denied();
        final songs = lib.songs;
        if (songs.isEmpty) return _empty();

        return ListView.builder(
          padding: const EdgeInsets.only(top: 4, bottom: 6),
          itemCount: songs.length,
          itemBuilder: (context, i) => Entrance(
            index: i,
            child: SongTile(song: songs[i], index: i, songs: songs),
          ),
        );
      },
    );
  }

  Widget _denied() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline_rounded, size: 40),
            const SizedBox(height: 12),
            Text(
              tr('برای نمایش آهنگ‌ها باید دسترسی بدی',
                  'Allow access to show your songs'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: Library.instance.load,
              child: Text(tr('تلاش دوباره', 'Try again')),
            ),
            TextButton(
              onPressed: openAppSettings,
              child: Text(tr('باز کردن تنظیمات', 'Open settings')),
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
          const Icon(Icons.music_off_rounded, size: 40),
          const SizedBox(height: 12),
          Text(tr('آهنگی پیدا نشد', 'No songs found')),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: Library.instance.load,
            child: Text(tr('بررسی دوباره', 'Check again')),
          ),
        ],
      ),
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

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onLongPress: () => showSongMenu(context, song),
          child: Pressable(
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
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              padding: const EdgeInsets.fromLTRB(8, 6, 0, 6),
              decoration: AuraTheme.tile(context, highlighted: isCurrent),
              child: Row(
                children: [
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
                  const SizedBox(width: 6),
                  Text(
                    song.durationText,
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurface.withValues(alpha: 0.45),
                    ),
                  ),
                  IconButton(
                    iconSize: 20,
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints.tightFor(width: 36, height: 36),
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: cs.onSurface.withValues(alpha: 0.5),
                    ),
                    onPressed: () => showSongMenu(context, song),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}