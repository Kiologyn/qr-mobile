import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'geometry.dart';

/// Рамка вокруг кода: затемнение всего, кроме рамки, и четыре
/// скруглённых уголка.
class FrameSpec {
  const FrameSpec(
    this.quad, {
    this.color = Colors.white,
    this.emphasized = false,
  });

  /// Четыре угла по часовой стрелке, в координатах виджета.
  final List<Offset> quad;
  final Color color;
  final bool emphasized;
}

class CodeFramesPainter extends CustomPainter {
  const CodeFramesPainter({
    required this.frames,
    this.dimColor = const Color(0x8C000000),
    this.padding = 10,
  });

  final List<FrameSpec> frames;
  final Color dimColor;

  /// Насколько рамка отстоит от краёв кода.
  final double padding;

  @override
  void paint(Canvas canvas, Size size) {
    final expanded = [
      for (final f in frames)
        if (f.quad.length == 4) expandQuad(f.quad, padding),
    ];

    final dim = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    for (final q in expanded) {
      dim.addPath(_roundedPolygon(q, _radius(q)), Offset.zero);
    }
    canvas.drawPath(dim, Paint()..color = dimColor);

    var i = 0;
    for (final f in frames) {
      if (f.quad.length != 4) continue;
      final q = expanded[i++];
      final paint = Paint()
        ..color = f.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = f.emphasized ? 5 : 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(_corners(q), paint);
    }
  }

  static double _minEdge(List<Offset> q) {
    var m = double.infinity;
    for (var i = 0; i < q.length; i++) {
      m = math.min(m, (q[(i + 1) % q.length] - q[i]).distance);
    }
    return m;
  }

  static double _radius(List<Offset> q) => math.min(14, _minEdge(q) * 0.15);

  static Offset _toward(Offset from, Offset to, double len) {
    final d = to - from;
    final dist = d.distance;
    return dist == 0 ? from : from + d / dist * math.min(len, dist / 2);
  }

  static Path _roundedPolygon(List<Offset> q, double r) {
    final path = Path();
    for (var i = 0; i < q.length; i++) {
      final prev = q[(i - 1 + q.length) % q.length];
      final cur = q[i];
      final next = q[(i + 1) % q.length];
      final a = _toward(cur, prev, r);
      final b = _toward(cur, next, r);
      if (i == 0) {
        path.moveTo(a.dx, a.dy);
      } else {
        path.lineTo(a.dx, a.dy);
      }
      path.quadraticBezierTo(cur.dx, cur.dy, b.dx, b.dy);
    }
    return path..close();
  }

  static Path _corners(List<Offset> q) {
    final arm = math.min(30.0, _minEdge(q) * 0.28);
    final r = _radius(q);
    final path = Path();
    for (var i = 0; i < q.length; i++) {
      final prev = q[(i - 1 + q.length) % q.length];
      final cur = q[i];
      final next = q[(i + 1) % q.length];
      final start = _toward(cur, prev, arm);
      final endArm = _toward(cur, next, arm);
      final r1 = _toward(cur, prev, r);
      final r2 = _toward(cur, next, r);
      path
        ..moveTo(start.dx, start.dy)
        ..lineTo(r1.dx, r1.dy)
        ..quadraticBezierTo(cur.dx, cur.dy, r2.dx, r2.dy)
        ..lineTo(endArm.dx, endArm.dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(CodeFramesPainter old) => true;
}

/// Рамка, плавно переезжающая к цели [target]. Если цели нет,
/// рамка стоит по центру как видоискатель.
class AnimatedScanFrame extends StatefulWidget {
  const AnimatedScanFrame({super.key, this.target, this.locked = false});

  final List<Offset>? target;
  final bool locked;

  @override
  State<AnimatedScanFrame> createState() => _AnimatedScanFrameState();
}

class _AnimatedScanFrameState extends State<AnimatedScanFrame>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  List<Offset>? _current;
  List<Offset> _goal = const [];
  Duration _last = Duration.zero;

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final cur = _current;
    if (cur == null || _goal.length != 4) return;
    // Экспоненциальное сглаживание: ~90% пути за 0.15 с, не зависит от fps.
    final t = 1 - math.exp(-dt * 15);
    final next = lerpQuad(cur, _goal, t);
    var settled = true;
    for (var i = 0; i < 4; i++) {
      if ((next[i] - _goal[i]).distanceSquared > 0.25) settled = false;
    }
    setState(() => _current = settled ? _goal : next);
    if (settled) _ticker.stop();
  }

  void _setGoal(List<Offset> goal) {
    _goal = goal;
    if (_current == null) {
      _current = goal;
      return;
    }
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final goal = widget.target ?? idleQuad(size);
        if (!_sameQuad(goal, _goal)) _setGoal(goal);
        final color = widget.locked ? const Color(0xFF4CD964) : Colors.white;
        return CustomPaint(
          size: size,
          painter: CodeFramesPainter(
            frames: [FrameSpec(_current ?? goal, color: color)],
          ),
        );
      },
    );
  }

  static bool _sameQuad(List<Offset> a, List<Offset> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
