import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UserData {
  UserData._();
  static final UserData instance = UserData._();

  final ValueNotifier<Set<int>> likes = ValueNotifier<Set<int>>(<int>{});
  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final saved = _prefs?.getStringList('likes') ?? <String>[];
    likes.value = saved.map(int.parse).toSet();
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
}