import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Playlist {
  final String id;
  String name;
  final List<int> songIds;

  Playlist({required this.id, required this.name, List<int>? songIds})
      : songIds = songIds ?? <int>[];

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'songs': songIds};

  factory Playlist.fromJson(Map<String, dynamic> json) => Playlist(
        id: json['id'] as String,
        name: json['name'] as String,
        songIds: (json['songs'] as List<dynamic>)
            .map((e) => (e as num).toInt())
            .toList(),
      );
}

class PlaylistStore extends ChangeNotifier {
  PlaylistStore._();
  static final PlaylistStore instance = PlaylistStore._();

  final List<Playlist> playlists = [];
  SharedPreferences? _prefs;
  Future<void>? _ready;

  Future<void> ensure() => _ready ??= _load();

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;
    final raw = prefs.getString('playlists');
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        for (final e in list) {
          final p = Playlist.fromJson(e as Map<String, dynamic>);
          if (byId(p.id) == null) playlists.add(p);
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _save() async {
    await ensure();
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(
      'playlists',
      jsonEncode(playlists.map((p) => p.toJson()).toList()),
    );
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Playlist? byId(String id) {
    for (final p in playlists) {
      if (p.id == id) return p;
    }
    return null;
  }

  Playlist create(String name) {
    final trimmed = name.trim();
    final p = Playlist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: trimmed.isEmpty ? 'لیست پخش جدید' : trimmed,
    );
    playlists.insert(0, p);
    _changed();
    return p;
  }

  void rename(Playlist p, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    p.name = trimmed;
    _changed();
  }

  void delete(Playlist p) {
    playlists.removeWhere((e) => e.id == p.id);
    _changed();
  }

  void addSongs(Playlist p, Iterable<int> ids) {
    for (final id in ids) {
      if (!p.songIds.contains(id)) p.songIds.add(id);
    }
    _changed();
  }

  void removeSong(Playlist p, int id) {
    p.songIds.remove(id);
    _changed();
  }

  void insertSong(Playlist p, int index, int id) {
    if (p.songIds.contains(id)) return;
    final at = index < 0 ? 0 : (index > p.songIds.length ? p.songIds.length : index);
    p.songIds.insert(at, id);
    _changed();
  }

  bool toggleSong(Playlist p, int id) {
    final added = !p.songIds.contains(id);
    if (added) {
      p.songIds.add(id);
    } else {
      p.songIds.remove(id);
    }
    _changed();
    return added;
  }
}