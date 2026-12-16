import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'settings.dart';
import 'song.dart';

class Library extends ChangeNotifier {
  Library._() {
    Settings.instance.addListener(() {
      if (Settings.instance.minSeconds != _lastMin) {
        _lastMin = Settings.instance.minSeconds;
        notifyListeners();
      }
    });
  }
  static final Library instance = Library._();

  List<Song> _all = [];
  int _lastMin = Settings.instance.minSeconds;
  bool loading = true;
  bool denied = false;

  /// آهنگ‌ها با فیلتر حداقل مدت
  List<Song> get songs {
    final min = Settings.instance.minSeconds * 1000;
    return min <= 30000 ? _all : _all.where((s) => s.durationMs >= min).toList();
  }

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
      _all = await MediaService.querySongs();
    } catch (_) {
      _all = [];
    }
    loading = false;
    notifyListeners();
  }

  /// بروزرسانی لیست بدون نمایش چرخش (بعد از حذف آهنگ)
  Future<void> refresh() async {
    try {
      _all = await MediaService.querySongs();
    } catch (_) {}
    notifyListeners();
  }
}