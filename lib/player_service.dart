import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';
import 'song.dart';

class AuraAudioHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer player = AudioPlayer();
  List<Song> songs = [];

  AuraAudioHandler() {
    player.playbackEventStream.map(_transformEvent).pipe(playbackState);

    player.currentIndexStream.listen((index) {
      final items = queue.value;
      if (index == null || index < 0 || index >= items.length) return;
      final item = items[index];
      mediaItem.add(item);
      _loadArt(index, item);
    });
  }

  /// عکس آهنگ برای نوتیفیکیشن و صفحه قفل
  Future<void> _loadArt(int index, MediaItem item) async {
    if (index >= songs.length) return;
    final path = await MediaService.artFile(songs[index]);
    if (path == null || player.currentIndex != index) return;
    mediaItem.add(item.copyWith(artUri: Uri.file(path)));
  }

  MediaItem _toItem(Song s) => MediaItem(
        id: s.uri,
        title: s.title,
        artist: s.artist,
        album: s.album,
        duration: Duration(milliseconds: s.durationMs),
        extras: {'songId': s.id},
      );

  Future<void> loadQueue(
    List<Song> list,
    int startIndex, {
    bool shuffle = false,
  }) async {
    songs = list;
    final items = list.map(_toItem).toList();
    queue.add(items);
    mediaItem.add(items[startIndex]);
    await player.setShuffleModeEnabled(shuffle);
    await player.setAudioSources(
      items.map((i) => AudioSource.uri(Uri.parse(i.id))).toList(),
      initialIndex: startIndex,
    );
    if (shuffle) await player.shuffle();
    player.play();
  }

  /// خالی کردن صف (مثلاً وقتی آهنگ در حال پخش از گوشی حذف می‌شه)
  Future<void> clearQueue() async {
    await stop();
    songs = [];
    queue.add(<MediaItem>[]);
    mediaItem.add(null);
  }

  PlaybackState _transformEvent(PlaybackEvent event) {
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[player.processingState]!,
      playing: player.playing,
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
      queueIndex: event.currentIndex,
    );
  }

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToNext() => player.seekToNext();

  @override
  Future<void> skipToPrevious() => player.seekToPrevious();

  @override
  Future<void> skipToQueueItem(int index) =>
      player.seek(Duration.zero, index: index);

  @override
  Future<void> setSpeed(double speed) => player.setSpeed(speed);

  @override
  Future<void> stop() async {
    await player.stop();
    await super.stop();
  }
}

class PlayerService {
  PlayerService._();
  static final PlayerService instance = PlayerService._();

  late final AuraAudioHandler handler;

  Future<void> init() async {
    handler = await AudioService.init(
      builder: () => AuraAudioHandler(),
      config: AudioServiceConfig(
        androidNotificationChannelId: 'com.aura.aura_music.audio',
        androidNotificationChannelName: 'Aura Music',
                androidNotificationIcon: 'drawable/ic_notification',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
      ),
    );
  }

  AudioPlayer get player => handler.player;
  List<Song> get queue => handler.songs;

  Future<void> playQueue(
    List<Song> songs,
    int startIndex, {
    bool shuffle = false,
  }) =>
      handler.loadQueue(songs, startIndex, shuffle: shuffle);
}