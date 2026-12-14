import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'song.dart';

class PlayerService {
  PlayerService._();
  static final PlayerService instance = PlayerService._();

  final AudioPlayer player = AudioPlayer();
  List<Song> queue = [];

  Future<void> playQueue(List<Song> songs, int startIndex) async {
    queue = songs;
    final sources = songs
        .map(
          (s) => AudioSource.uri(
            Uri.parse(s.uri),
            tag: MediaItem(
              id: s.id.toString(),
              title: s.title,
              artist: s.artist,
              album: s.album,
              duration: Duration(milliseconds: s.durationMs),
            ),
          ),
        )
        .toList();
    await player.setAudioSources(sources, initialIndex: startIndex);
    player.play();
  }
}