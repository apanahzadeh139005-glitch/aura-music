import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'song.dart';

class Library extends ChangeNotifier {
  Library._();
  static final Library instance = Library._();

  List<Song> songs = [];
  bool loading = true;
  bool denied = false;

  Future<void> load() async {
    loading = true;
    denied = false;
    notifyListeners();

    final results = await [
      Permission.audio,
      Permission.storage,
      Permission.notification,
    ].request();

    final ok = (results[Permission.audio]?.isGranted ?? false) ||
        (results[Permission.storage]?.isGranted ?? false);

    if (!ok) {
      loading = false;
      denied = true;
      notifyListeners();
      return;
    }

    try {
      songs = await MediaService.querySongs();
    } catch (_) {
      songs = [];
    }
    loading = false;
    notifyListeners();
  }
}