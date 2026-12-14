import 'dart:async';
import 'package:flutter/foundation.dart';
import 'player_service.dart';

class SleepTimer extends ChangeNotifier {
  SleepTimer._();
  static final SleepTimer instance = SleepTimer._();

  Timer? _timer;
  StreamSubscription<Duration>? _posSub;
  Duration? remaining;
  bool endOfSong = false;

  bool get active => remaining != null || endOfSong;

  String get label {
    if (endOfSong) return 'پایان آهنگ';
    final r = remaining;
    if (r == null) return '';
    final m = r.inMinutes;
    final s = r.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  void start(Duration duration) {
    cancel(notify: false);
    remaining = duration;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      final left = (remaining ?? Duration.zero) - const Duration(seconds: 1);
      if (left <= Duration.zero) {
        _finish();
        return;
      }
      remaining = left;
      if (left.inSeconds <= 8) {
        PlayerService.instance.player.setVolume(left.inSeconds / 8.0);
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void startEndOfSong() {
    cancel(notify: false);
    endOfSong = true;
    final player = PlayerService.instance.player;
    _posSub = player.positionStream.listen((pos) {
      final total = player.duration;
      if (total != null &&
          total > Duration.zero &&
          total - pos < const Duration(milliseconds: 400)) {
        _finish();
      }
    });
    notifyListeners();
  }

  void _finish() {
    PlayerService.instance.player.pause();
    cancel();
  }

  void cancel({bool notify = true}) {
    _timer?.cancel();
    _timer = null;
    _posSub?.cancel();
    _posSub = null;
    remaining = null;
    endOfSong = false;
    PlayerService.instance.player.setVolume(1.0);
    if (notify) notifyListeners();
  }
}