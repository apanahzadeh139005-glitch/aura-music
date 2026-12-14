import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'player_page.dart';
import 'player_service.dart';
import 'song.dart';
import 'theme.dart';

class SongArt extends StatefulWidget {
  final Song song;
  final double size;
  final double radius;

  const SongArt({
    super.key,
    required this.song,
    required this.size,
    required this.radius,
  });

  @override
  State<SongArt> createState() => _SongArtState();
}

class _SongArtState extends State<SongArt> {
  late Future<Uint8List?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant SongArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.song.id != widget.song.id) {
      _future = _load();
    }
  }

  Future<Uint8List?> _load() {
    return MediaService.artwork(widget.song, size: (widget.size * 2).round());
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: FutureBuilder<Uint8List?>(
          future: _future,
          builder: (context, snap) {
            final bytes = snap.data;
            if (bytes != null) {
              return Image.memory(
                bytes,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              );
            }
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    cs.primary.withValues(alpha: 0.35),
                    AuraTheme.accent2.withValues(alpha: 0.15),
                  ],
                ),
              ),
              child: Icon(
                Icons.music_note_rounded,
                color: cs.primary,
                size: widget.size * 0.5,
              ),
            );
          },
        ),
      ),
    );
  }
}

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final service = PlayerService.instance;
    final player = service.player;

    return StreamBuilder<int?>(
      stream: player.currentIndexStream,
      builder: (context, snap) {
        final index = snap.data;
        final song = (index != null &&
                index >= 0 &&
                index < service.queue.length)
            ? service.queue[index]
            : null;

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.4),
                end: Offset.zero,
              ).animate(animation),
              child: child,
            ),
          ),
          child: song == null
              ? const SizedBox.shrink(key: ValueKey('none'))
              : _MiniCard(key: const ValueKey('mini'), song: song),
        );
      },
    );
  }
}

class _MiniCard extends StatelessWidget {
  final Song song;

  const _MiniCard({super.key, required this.song});

  @override
  Widget build(BuildContext context) {
    final player = PlayerService.instance.player;
    final cs = Theme.of(context).colorScheme;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => openPlayer(context),
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -300) openPlayer(context);
      },
      child: Container(
        margin: const EdgeInsets.fromLTRB(14, 4, 14, 8),
        decoration: AuraTheme.card(context, radius: 28),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Row(
                        key: ValueKey(song.id),
                        children: [
                          SongArt(song: song, size: 48, radius: 16),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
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
                        ],
                      ),
                    ),
                  ),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.skip_previous_rounded),
                          onPressed: player.seekToPrevious,
                        ),
                        StreamBuilder<PlayerState>(
                          stream: player.playerStateStream,
                          builder: (context, snap) {
                            final state = snap.data;
                            final playing = state?.playing ?? false;
                            final processing = state?.processingState;
                            final loading =
                                processing == ProcessingState.loading ||
                                    processing == ProcessingState.buffering;
                            return SizedBox(
                              width: 48,
                              height: 48,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  if (loading)
                                    const SizedBox(
                                      width: 48,
                                      height: 48,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  IconButton.filled(
                                    onPressed:
                                        playing ? player.pause : player.play,
                                    icon: AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 200),
                                      transitionBuilder: (child, anim) =>
                                          ScaleTransition(
                                        scale: anim,
                                        child: child,
                                      ),
                                      child: Icon(
                                        playing
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                        key: ValueKey(playing),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.skip_next_rounded),
                          onPressed: player.seekToNext,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            StreamBuilder<Duration>(
              stream: player.positionStream,
              builder: (context, snap) {
                final position = snap.data ?? Duration.zero;
                final total =
                    player.duration ?? Duration(milliseconds: song.durationMs);
                final value = total.inMilliseconds == 0
                    ? 0.0
                    : (position.inMilliseconds / total.inMilliseconds)
                        .clamp(0.0, 1.0);
                return Directionality(
                  textDirection: TextDirection.ltr,
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 3,
                    backgroundColor: cs.primary.withValues(alpha: 0.12),
                    color: cs.primary,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}