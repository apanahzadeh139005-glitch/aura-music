import 'package:flutter/services.dart';
import 'settings.dart';

class Song {
  final int id;
  final int albumId;
  final int durationMs;
  final String uri;
  final String _title;
  final String _artist;
  final String _album;

  const Song({
    required this.id,
    required this.albumId,
    required String title,
    required String artist,
    required String album,
    required this.durationMs,
    required this.uri,
  })  : _title = title,
        _artist = artist,
        _album = album;

  factory Song.fromMap(Map<dynamic, dynamic> m) {
    return Song(
      id: (m['id'] as num).toInt(),
      albumId: (m['albumId'] as num?)?.toInt() ?? 0,
      title: (m['title'] as String?) ?? '',
      artist: (m['artist'] as String?) ?? '',
      album: (m['album'] as String?) ?? '',
      durationMs: (m['durationMs'] as num?)?.toInt() ?? 0,
      uri: m['uri'] as String,
    );
  }

  String get title => _title.isEmpty ? tr('بدون عنوان', 'Untitled') : _title;

  String get artist => (_artist.isEmpty || _artist == '<unknown>')
      ? tr('هنرمند ناشناس', 'Unknown artist')
      : _artist;

  String get album => (_album.isEmpty || _album == '<unknown>')
      ? tr('آلبوم ناشناس', 'Unknown album')
      : _album;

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

  /// مسیر فایل عکس آهنگ (برای نوتیفیکیشن)
  static Future<String?> artFile(Song song, {int size = 500}) async {
    try {
      return await _channel.invokeMethod<String>('artFile', {
        'id': song.id,
        'albumId': song.albumId,
        'size': size,
      });
    } catch (_) {
      return null;
    }
  }

  static Future<bool> share(Song song) async {
    try {
      return await _channel.invokeMethod<bool>('share', {
            'uri': song.uri,
            'title': song.title,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> deleteSong(Song song) async {
    try {
      return await _channel.invokeMethod<bool>('delete', {'uri': song.uri}) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>?> details(Song song) async {
    try {
      final r = await _channel
          .invokeMethod<Map<dynamic, dynamic>>('details', {'uri': song.uri});
      return r?.map((k, v) => MapEntry(k.toString(), v));
    } catch (_) {
      return null;
    }
  }
}