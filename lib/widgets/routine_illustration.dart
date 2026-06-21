import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Routine intro illustration: a blue marker walks home → work → home → gym →
/// home, then home from a "somewhere new" point (a different spot each loop, so
/// "from anywhere"). At home the marker dissolves into the house
class RoutineIllustration extends StatefulWidget {
  const RoutineIllustration({super.key});

  @override
  State<RoutineIllustration> createState() => _RoutineIllustrationState();
}

class _RoutineIllustrationState extends State<RoutineIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  int _loop = 0;
  double _last = 0;

  static const _home = Offset(0.5, 0.5);
  static const _work = Offset(0.15, 0.6);
  static const _gym = Offset(0.85, 0.6);
  static const _spawns = [
    Offset(0.68, 0.82),
    Offset(0.28, 0.84),
    Offset(0.6, 0.26),
  ];

  static const _legCount = 6;
  static const _travelFrac = 0.72; // rest of each leg is a pause at the node
  static const _homeRadius = 26.0; // within this, the dot merges into the house

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 12000))
      ..addListener(() {
        if (_c.value < _last) _loop++; // wrapped → next loop
        _last = _c.value;
      })
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final white = scheme.onSurface.withValues(alpha: 0.85);
    final labelColor = scheme.onSurface.withValues(alpha: 0.6);

    return SizedBox(
      height: 210,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          Offset at(Offset n) => Offset(n.dx * size.width, n.dy * size.height);
          final home = at(_home);
          final work = at(_work);
          final gym = at(_gym);

          return AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final spawn = at(_spawns[_loop % _spawns.length]);
              final f = _frame(home, work, gym, spawn);
              final houseScale = f.to == home ? 1 + 0.18 * f.bounce : 1.0;
              final houseColor = Color.lerp(white, scheme.primary, f.atHome)!;

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _Painter(
                        f: f,
                        home: home,
                        work: work,
                        gym: gym,
                        spawn: spawn,
                        line: scheme.onSurface.withValues(alpha: 0.16),
                        active: scheme.primary,
                        place: white,
                        ring: scheme.surface,
                        glow: scheme.primary,
                      ),
                    ),
                  ),
                  Positioned(
                    left: home.dx - 15,
                    top: home.dy - 15,
                    width: 30,
                    height: 30,
                    child: Transform.scale(
                      scale: houseScale,
                      child: SvgPicture.asset('assets/house.svg',
                          fit: BoxFit.contain,
                          colorFilter:
                              ColorFilter.mode(houseColor, BlendMode.srcIn)),
                    ),
                  ),
                  _label(work, "Work", labelColor),
                  _label(gym, "Gym", labelColor),
                ],
              );
            },
          );
        },
      ),
    );
  }

  _Frame _frame(Offset home, Offset work, Offset gym, Offset spawn) {
    final legs = [
      [home, work],
      [work, home],
      [home, gym],
      [gym, home],
      [home, spawn],
      [spawn, home],
    ];
    final scaled = _c.value * _legCount;
    final leg = scaled.floor().clamp(0, _legCount - 1);
    final local = scaled - leg;
    final travel = (local / _travelFrac).clamp(0.0, 1.0);
    final p = Curves.easeInOutCubic.transform(travel);
    // Speed = slope of the easing curve (0 at rest, peak mid-leg) → trail length.
    const d = 0.03;
    final slope =
        (Curves.easeInOutCubic.transform((travel + d).clamp(0.0, 1.0)) -
                Curves.easeInOutCubic.transform((travel - d).clamp(0.0, 1.0))) /
            (2 * d);
    final speed = (slope / 3).clamp(0.0, 1.0);
    final pause = local <= _travelFrac
        ? 0.0
        : ((local - _travelFrac) / (1 - _travelFrac)).clamp(0.0, 1.0);

    var spawnAlpha = 0.0;
    var spawnRipple = 0.0;
    if (leg == 4) {
      spawnAlpha = Curves.easeOut.transform(travel);
      spawnRipple = travel;
    } else if (leg == 5) {
      spawnAlpha = 1.0;
    }

    final from = legs[leg][0];
    final to = legs[leg][1];
    final metric = _arc(from, to).computeMetrics().first;
    final markerD = metric.length * p;
    final markerPos = metric.getTangentForOffset(markerD)?.position ?? from;
    // How "at home" the marker is — fades the dot into the house and tints the
    // house blue, smoothly whether arriving or leaving.
    final atHome =
        (1 - (markerPos - home).distance / _homeRadius).clamp(0.0, 1.0);

    return _Frame(
      to: to,
      speed: speed,
      pause: pause,
      bounce: _bounce(pause),
      spawnAlpha: spawnAlpha,
      spawnRipple: spawnRipple,
      metric: metric,
      markerD: markerD,
      markerPos: markerPos,
      atHome: atHome,
    );
  }

  Widget _label(Offset p, String text, Color color) => Positioned(
        left: p.dx - 50,
        top: p.dy + 12,
        width: 100,
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 11, color: color, fontWeight: FontWeight.w500)),
      );
}

/// Land-bounce envelope (0 → peak → 0): snappy rise, soft settle.
double _bounce(double pause) =>
    math.sin(math.pow(pause, 0.55).toDouble() * math.pi);

/// Convex-up arc: control point raised above the midpoint.
Path _arc(Offset a, Offset b) {
  final mid = (a + b) / 2;
  final bow = 36 + (b.dx - a.dx).abs() * 0.45;
  return Path()
    ..moveTo(a.dx, a.dy)
    ..quadraticBezierTo(mid.dx, mid.dy - bow, b.dx, b.dy);
}

class _Frame {
  final Offset to, markerPos;
  final double speed, pause, bounce, spawnAlpha, spawnRipple, markerD, atHome;
  final PathMetric metric;
  _Frame({
    required this.to,
    required this.speed,
    required this.pause,
    required this.bounce,
    required this.spawnAlpha,
    required this.spawnRipple,
    required this.metric,
    required this.markerD,
    required this.markerPos,
    required this.atHome,
  });
}

class _Painter extends CustomPainter {
  final _Frame f;
  final Offset home, work, gym, spawn;
  final Color line, active, place, ring, glow;

  _Painter({
    required this.f,
    required this.home,
    required this.work,
    required this.gym,
    required this.spawn,
    required this.line,
    required this.active,
    required this.place,
    required this.ring,
    required this.glow,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawGlow(canvas, size);

    final faint = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(_arc(home, work), faint);
    canvas.drawPath(_arc(home, gym), faint);
    if (f.spawnAlpha > 0) {
      faint.color = line.withValues(alpha: 0.16 * f.spawnAlpha);
      canvas.drawPath(_arc(home, spawn), faint);
    }

    final markerOp = 1 - f.atHome;
    // Floor keeps the tail attached until it lands; collapses during the dwell.
    final trailLen = f.pause > 0 ? 16 * (1 - f.pause) : 16 + 36 * f.speed;
    _drawTrail(canvas, f.metric, f.markerD, trailLen, markerOp);

    _dot(canvas, work, 5.5, place);
    _dot(canvas, gym, 5.5, place);
    if (f.spawnAlpha > 0) {
      _dot(canvas, spawn, 5.5, place.withValues(alpha: 0.85 * f.spawnAlpha));
      if (f.spawnRipple > 0 && f.spawnRipple < 1) {
        canvas.drawCircle(
            spawn,
            6 + f.spawnRipple * 18,
            Paint()
              ..color = place.withValues(alpha: (1 - f.spawnRipple) * 0.35));
      }
    }

    // Arrival ring at non-home nodes (home shows the house bounce instead).
    if (f.pause > 0 && f.to != home) {
      canvas.drawCircle(f.to, 10 + f.pause * 18,
          Paint()..color = active.withValues(alpha: (1 - f.pause) * 0.35));
    }

    if (markerOp > 0.02) {
      final scale = 1 + f.bounce * 0.18;
      _shadow(canvas, f.markerPos, 7 * scale, markerOp);
      canvas.drawCircle(f.markerPos, 8 * scale,
          Paint()..color = ring.withValues(alpha: markerOp));
      canvas.drawCircle(f.markerPos, 6 * scale,
          Paint()..color = active.withValues(alpha: markerOp));
    }
  }

  void _drawGlow(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: home, radius: size.width * 0.5);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [glow.withValues(alpha: 0.10), glow.withValues(alpha: 0)],
        ).createShader(rect),
    );
  }

  void _drawTrail(Canvas canvas, PathMetric metric, double markerD,
      double trailLen, double opacity) {
    if (trailLen < 1 || opacity < 0.02) return;
    const steps = 9;
    for (var i = 0; i < steps; i++) {
      final d2 = markerD - trailLen * (i / steps);
      final d1 = markerD - trailLen * ((i + 1) / steps);
      if (d2 <= 0) break;
      final seg = metric.extractPath(d1.clamp(0.0, metric.length), d2);
      final fade = 1 - i / steps;
      canvas.drawPath(
        seg,
        Paint()
          ..color = active.withValues(alpha: fade * 0.75 * opacity)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (0.4 + 0.6 * fade)
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _dot(Canvas canvas, Offset c, double r, Color color) {
    _shadow(canvas, c, r, 1);
    canvas.drawCircle(c, r, Paint()..color = color);
  }

  void _shadow(Canvas canvas, Offset c, double r, double opacity) {
    canvas.drawCircle(
      c.translate(0, 2),
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.12 * opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.f.markerPos != f.markerPos ||
      old.f.pause != f.pause ||
      old.f.speed != f.speed ||
      old.f.atHome != f.atHome ||
      old.f.spawnAlpha != f.spawnAlpha;
}
