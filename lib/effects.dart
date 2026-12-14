import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// دکمه‌ای که موقع لمس کمی کوچیک می‌شه
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.96,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool value) {
    if (_down != value) setState(() => _down = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: widget.onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// میله‌های اکولایزر متحرک
class EqBars extends StatefulWidget {
  final bool playing;
  final Color color;
  final double size;

  const EqBars({
    super.key,
    required this.playing,
    required this.color,
    this.size = 22,
  });

  @override
  State<EqBars> createState() => _EqBarsState();
}

class _EqBarsState extends State<EqBars> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.playing) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant EqBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing && !_c.isAnimating) {
      _c.repeat();
    } else if (!widget.playing && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value * 2 * math.pi;
        final heights = [
          0.35 + 0.65 * ((math.sin(t) + 1) / 2),
          0.35 + 0.65 * ((math.sin(t + 2) + 1) / 2),
          0.35 + 0.65 * ((math.sin(t + 4) + 1) / 2),
        ];
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final h in heights)
                Container(
                  width: widget.size * 0.18,
                  height: widget.size * h,
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Note {
  final double angle;
  final double distance;
  final double size;
  final double delay;
  final IconData icon;

  const _Note(this.angle, this.distance, this.size, this.delay, this.icon);
}

/// با لمس، نت‌های موسیقی از دور ویجت پخش می‌شن
class NoteBurst extends StatefulWidget {
  final Widget child;
  final Color color;

  const NoteBurst({super.key, required this.child, required this.color});

  @override
  State<NoteBurst> createState() => _NoteBurstState();
}

class _NoteBurstState extends State<NoteBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  final math.Random _rnd = math.Random();
  List<_Note> _notes = const [];

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _burst() {
    HapticFeedback.lightImpact();
    _notes = List.generate(
      10,
      (i) => _Note(
        -math.pi * (0.08 + 0.84 * _rnd.nextDouble()),
        50 + _rnd.nextDouble() * 80,
        14 + _rnd.nextDouble() * 14,
        _rnd.nextDouble() * 0.35,
        _rnd.nextBool() ? Icons.music_note_rounded : Icons.audiotrack_rounded,
      ),
    );
    _c.forward(from: 0);
  }

  Widget _noteWidget(_Note n, double t) {
    final p = ((t - n.delay) / (1 - n.delay)).clamp(0.0, 1.0);
    final e = Curves.easeOutCubic.transform(p);
    final opacity = p < 0.65 ? 1.0 : (1 - (p - 0.65) / 0.35);
    final scale = 0.4 + 0.6 * Curves.easeOut.transform(p);

    return Transform.translate(
      offset: Offset(
        math.cos(n.angle) * n.distance * e,
        math.sin(n.angle) * n.distance * e,
      ),
      child: Transform.scale(
        scale: scale,
        child: Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Icon(n.icon, size: n.size, color: widget.color),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _burst,
          child: widget.child,
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value;
                return Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    for (final n in _notes) _noteWidget(n, t),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}