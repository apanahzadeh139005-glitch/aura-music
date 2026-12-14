import 'dart:async';
import 'dart:math' as math;
import 'package:just_audio/just_audio.dart';
import 'player_service.dart';
import 'song.dart';
import 'user_data.dart';

/// شمارش پخش‌ها: ۵ ثانیه برای «اخیر» و ۳۰ ثانیه (یا نصف آهنگ) برای یک پخش
class PlayTracker {
  PlayTracker._();
  static final PlayTracker instance = PlayTracker._();

  Timer? _timer;
  int? _songId;
  double _listened = 0;
  bool _recorded = false;
  bool _counted = false;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  Song? _currentSong() {
    final player = PlayerService.instance.player;
    final i = player.currentIndex;
    final q = PlayerService.instance.queue;
    return (i != null && i >= 0 && i < q.length) ? q[i] : null;
  }

  void _tick() {
    final player = PlayerService.instance.player;
    if (!player.playing || player.processingState != ProcessingState.ready) {
      return;
    }
    final song = _currentSong();
    if (song == null) return;

    if (song.id != _songId) {
      _songId = song.id;
      _listened = 0;
      _recorded = false;
      _counted = false;
    }

    _listened += 1;

    if (!_recorded && _listened >= 5) {
      _recorded = true;
      UserData.instance.addRecent(song.id);
    }

    final totalSeconds = song.durationMs / 1000.0;
    final threshold = math.min(30.0, totalSeconds / 2);
    if (!_counted && _listened >= threshold) {
      _counted = true;
      UserData.instance.addPlay(song.id);
    }

    // اگه آهنگ کامل تکرار شد، دوباره قابل شمارش باشه
    if (_listened >= totalSeconds) {
      _listened = 0;
      _recorded = false;
      _counted = false;
    }
  }
}