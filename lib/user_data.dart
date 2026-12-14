import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserData {
  UserData._();
  static final UserData instance = UserData._();

  final ValueNotifier<Set<int>> likes = ValueNotifier<Set<int>>(<int>{});
  final ValueNotifier<Map<int, int>> counts =
      ValueNotifier<Map<int, int>>(<int, int>{});
  final ValueNotifier<List<int>> recents = ValueNotifier<List<int>>(<int>[]);
  SharedPreferences? _prefs;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _prefs = prefs;

    likes.value = (prefs.getStringList('likes') ?? <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .toSet();

    recents.value = (prefs.getStringList('recents') ?? <String>[])
        .map(int.tryParse)
        .whereType<int>()
        .toList();

    final raw = prefs.getString('play_counts');
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final map = <int, int>{};
        decoded.forEach((k, v) {
          final id = int.tryParse(k);
          if (id != null) map[id] = (v as num).toInt();
        });
        counts.value = map;
      } catch (_) {}
    }
  }

  bool isLiked(int id) => likes.value.contains(id);

  Future<void> toggleLike(int id) async {
    final next = Set<int>.from(likes.value);
    if (!next.add(id)) next.remove(id);
    likes.value = next;
    await _prefs?.setStringList(
      'likes',
      next.map((e) => e.toString()).toList(),
    );
  }

  Future<void> addPlay(int id) async {
    final next = Map<int, int>.from(counts.value);
    next[id] = (next[id] ?? 0) + 1;
    counts.value = next;
    await _prefs?.setString(
      'play_counts',
      jsonEncode(next.map((k, v) => MapEntry(k.toString(), v))),
    );
  }

  Future<void> addRecent(int id) async {
    final next = <int>[id, ...recents.value.where((e) => e != id)];
    if (next.length > 100) next.removeRange(100, next.length);
    recents.value = next;
    await _prefs?.setStringList(
      'recents',
      next.map((e) => e.toString()).toList(),
    );
  }
}