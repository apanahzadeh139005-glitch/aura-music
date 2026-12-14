import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'song.dart';

class ColorTools {
  static final Map<int, Color?> _cache = {};

  /// رنگ غالب عکس آهنگ (null اگه عکس نداشته باشه)
  static Future<Color?> dominant(Song song) async {
    if (_cache.containsKey(song.id)) return _cache[song.id];

    Color? result;
    try {
      final bytes = await MediaService.artwork(song, size: 100);
      if (bytes != null) {
        final codec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: 24,
          targetHeight: 24,
        );
        final frame = await codec.getNextFrame();
        final data = await frame.image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        if (data != null) {
          double r = 0, g = 0, b = 0, total = 0;
          for (var i = 0; i + 3 < data.lengthInBytes; i += 4) {
            final rr = data.getUint8(i);
            final gg = data.getUint8(i + 1);
            final bb = data.getUint8(i + 2);
            final mx = math.max(rr, math.max(gg, bb));
            final mn = math.min(rr, math.min(gg, bb));
            final sat = mx == 0 ? 0.0 : (mx - mn) / mx;
            final w = 0.1 + sat * sat;
            r += rr * w;
            g += gg * w;
            b += bb * w;
            total += w;
          }
          if (total > 0) {
            result = Color.fromARGB(
              255,
              (r / total).round(),
              (g / total).round(),
              (b / total).round(),
            );
          }
        }
        frame.image.dispose();
        codec.dispose();
      }
    } catch (_) {
      result = null;
    }

    _cache[song.id] = result;
    return result;
  }
}