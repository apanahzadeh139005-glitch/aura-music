import 'package:flutter/services.dart';

class Song {
  final int id;
  final int albumId;
  final String title;
  final String artist;
  final String album;
  final int durationMs;
  final String uri;

  const Song({
    required this.id,
    required this.albumId,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
    required this.uri,
  });

  factory Song.fromMap(Map<dynamic, dynamic> m) {
    String artist = (m['artist'] as String?) ?? '';
    if (artist.isEmpty || artist == '<unknown>') artist = 'هنرمند ناشناس';

    String album = (m['album'] as String?) ?? '';
    if (album.isEmpty || album == '<unknown>') album = 'آلبوم ناشناس';

    return Song(
      id: (m['id'] as num).toInt(),
      albumId: (m['albumId'] as num?)?.toInt() ?? 0,
      title: (m['title'] as String?) ?? 'بدون عنوان',
      artist: artist,
      album: album,
      durationMs: (m['durationMs'] as num?)?.toInt() ?? 0,
      uri: m['uri'] as String,
    );
  }

  String get durationText {
    final total = durationMs ~/ 1000;
    final minutes = total ~/ 60;
    final seconds = total % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

class MediaService {
  static const MethodChannel _channel = MethodChannel('aura/media');
  static final Map<String, Uint8List?> _artCache = {};

  static Future<List<Song>> querySongs() async {
    final result = await _channel.invokeMethod<List<dynamic>>('querySongs');
    return (result ?? []).map((e) => Song.fromMap(e as Map)).toList();
  }

  static Future<Uint8List?> artwork(Song song, {int size = 200}) async {
    final key = '${song.id}_$size';
    if (_artCache.containsKey(key)) return _artCache[key];
    final bytes = await _channel.invokeMethod<Uint8List>('artwork', {
      'id': song.id,
      'albumId': song.albumId,
      'size': size,
    });
    _artCache[key] = bytes;
    return bytes;
  }
}