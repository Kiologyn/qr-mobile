import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Переводит точки из координат изображения [source] в координаты виджета
/// [dest], где изображение вписано с [fit] и выровнено по центру.
List<Offset> mapPoints(
  List<Offset> points,
  Size source,
  Size dest,
  BoxFit fit,
) {
  if (source.isEmpty || dest.isEmpty) return const [];
  final fitted = applyBoxFit(fit, source, dest);
  final sx = fitted.destination.width / fitted.source.width;
  final sy = fitted.destination.height / fitted.source.height;
  final dx = (dest.width - source.width * sx) / 2;
  final dy = (dest.height - source.height * sy) / 2;
  return [for (final p in points) Offset(p.dx * sx + dx, p.dy * sy + dy)];
}

Offset centroid(List<Offset> quad) {
  var x = 0.0, y = 0.0;
  for (final p in quad) {
    x += p.dx;
    y += p.dy;
  }
  return Offset(x / quad.length, y / quad.length);
}

/// Раздвигает многоугольник от центра на [by] пикселей,
/// чтобы рамка не налезала на сам код.
List<Offset> expandQuad(List<Offset> quad, double by) {
  final c = centroid(quad);
  return [
    for (final p in quad)
      () {
        final d = p - c;
        final len = d.distance;
        return len == 0 ? p : p + d / len * by;
      }(),
  ];
}

/// Индекс многоугольника, центр которого ближе всего к [point].
int nearestTo(List<List<Offset>> quads, Offset point) {
  var best = -1;
  var bestDist = double.infinity;
  for (var i = 0; i < quads.length; i++) {
    final d = (centroid(quads[i]) - point).distanceSquared;
    if (d < bestDist) {
      bestDist = d;
      best = i;
    }
  }
  return best;
}

bool containsPoint(List<Offset> polygon, Offset p) {
  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final a = polygon[i], b = polygon[j];
    if ((a.dy > p.dy) != (b.dy > p.dy) &&
        p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) {
      inside = !inside;
    }
  }
  return inside;
}

/// Квадрат-видоискатель по центру области: положение рамки, когда кода нет.
List<Offset> idleQuad(Size size) {
  final side = math.min(size.width, size.height) * 0.62;
  final r = Rect.fromCenter(
    center: size.center(Offset.zero),
    width: side,
    height: side,
  );
  return [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
}

List<Offset> lerpQuad(List<Offset> a, List<Offset> b, double t) => [
  for (var i = 0; i < a.length; i++) Offset.lerp(a[i], b[i], t)!,
];
