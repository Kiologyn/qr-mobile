// Иконки приложения и плитки быстрых настроек из одной геометрии:
// векторные XML для Android 8+ и PNG (со сглаживанием) для старых Android
// и iOS. Запуск из корня проекта: dart run tool/make_icons.dart
// С аргументом --preview кладёт крупные PNG для просмотра в build/icons/.
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// Скруглённый прямоугольник; [hole] — вырез в нём (для рамок).
class RRect implements Shape {
  const RRect(this.x, this.y, this.w, this.h, this.r, {this.hole});

  final double x, y, w, h, r;
  final RRect? hole;

  @override
  RRect scaled(double s, double dx, double dy) => RRect(
    x * s + dx,
    y * s + dy,
    w * s,
    h * s,
    r * s,
    hole: hole?.scaled(s, dx, dy),
  );

  /// Расстояние до границы со знаком: < 0 внутри.
  @override
  double sdf(double px, double py) {
    final cx = x + w / 2, cy = y + h / 2;
    final qx = (px - cx).abs() - (w / 2 - r);
    final qy = (py - cy).abs() - (h / 2 - r);
    final outside = math.sqrt(
      math.pow(math.max(qx, 0), 2) + math.pow(math.max(qy, 0), 2),
    );
    final d = outside + math.min(math.max(qx, qy), 0) - r;
    final h0 = hole;
    return h0 == null ? d : math.max(d, -h0.sdf(px, py));
  }

  /// Контур для pathData векторного XML.
  String path() {
    String f(double v) =>
        v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
    String one(RRect q) {
      final r = q.r;
      return 'M${f(q.x + r)},${f(q.y)}'
          'h${f(q.w - 2 * r)}a${f(r)},${f(r)} 0 0 1 ${f(r)},${f(r)}'
          'v${f(q.h - 2 * r)}a${f(r)},${f(r)} 0 0 1 ${f(-r)},${f(r)}'
          'h${f(-(q.w - 2 * r))}a${f(r)},${f(r)} 0 0 1 ${f(-r)},${f(-r)}'
          'v${f(-(q.h - 2 * r))}a${f(r)},${f(r)} 0 0 1 ${f(r)},${f(-r)}z';
    }

    final h0 = hole;
    return h0 == null ? one(this) : '${one(this)}${one(h0)}';
  }
}

/// Стилизованный QR-код в квадрате 0..1: три скруглённых «глаза» по углам
/// и скруглённые точки данных на сетке 9×9.
List<RRect> qrShapes() {
  const n = 9;
  const p = 1 / n;
  final shapes = <RRect>[];

  void finder(int col, int row) {
    final x = col * p, y = row * p;
    const size = 3 * p, ring = 0.5 * p;
    shapes
      ..add(
        RRect(
          x,
          y,
          size,
          size,
          0.95 * p,
          hole: RRect(
            x + ring,
            y + ring,
            size - 2 * ring,
            size - 2 * ring,
            0.5 * p,
          ),
        ),
      )
      ..add(RRect(x + 0.9 * p, y + 0.9 * p, 1.2 * p, 1.2 * p, 0.4 * p));
  }

  finder(0, 0);
  finder(6, 0);
  finder(0, 6);

  // F — место «глаза», # — точка.
  const pattern = [
    'FFF.#.FFF',
    'FFF#.#FFF',
    'FFF.##FFF',
    '#.##.#.##',
    '.#.##..#.',
    '##..#.##.',
    'FFF.#.#.#',
    'FFF#.##.#',
    'FFF.##.##',
  ];
  const dot = 0.8 * p;
  for (var row = 0; row < n; row++) {
    for (var col = 0; col < n; col++) {
      if (pattern[row][col] != '#') continue;
      shapes.add(
        RRect(
          col * p + (p - dot) / 2,
          row * p + (p - dot) / 2,
          dot,
          dot,
          0.32 * dot,
        ),
      );
    }
  }
  return shapes;
}

/// Фигура для иконок: расстояние со знаком (растр) и путь (вектор).
abstract class Shape {
  double sdf(double px, double py);
  Shape scaled(double s, double dx, double dy);
}

/// Скруглённый уголок видоискателя: дуга радиуса [r] и два плеча длиной
/// [arm] от угла ([cx], [cy]), линия толщиной [stroke] с круглыми концами.
/// [sx], [sy] = ±1 — в какую сторону от угла идут плечи.
class Bracket implements Shape {
  const Bracket(
    this.cx,
    this.cy,
    this.sx,
    this.sy, {
    required this.arm,
    required this.r,
    required this.stroke,
  });

  final double cx, cy, arm, r, stroke;
  final int sx, sy;

  @override
  Bracket scaled(double s, double dx, double dy) => Bracket(
    cx * s + dx,
    cy * s + dy,
    sx,
    sy,
    arm: arm * s,
    r: r * s,
    stroke: stroke * s,
  );

  static double _segment(
    double px,
    double py,
    double ax,
    double ay,
    double bx,
    double by,
  ) {
    final vx = bx - ax, vy = by - ay;
    final t = (((px - ax) * vx + (py - ay) * vy) / (vx * vx + vy * vy)).clamp(
      0.0,
      1.0,
    );
    return math.sqrt(
      math.pow(px - ax - t * vx, 2) + math.pow(py - ay - t * vy, 2),
    );
  }

  @override
  double sdf(double px, double py) {
    // Центр дуги и точки, где она переходит в плечи.
    final ox = cx + sx * r, oy = cy + sy * r;
    var d = math.min(
      _segment(px, py, cx, cy + sy * arm, cx, oy),
      _segment(px, py, cx + sx * arm, cy, ox, cy),
    );
    // Дуга — только в своей четверти.
    if ((px - ox) * sx <= 0 && (py - oy) * sy <= 0) {
      final dist = math.sqrt(math.pow(px - ox, 2) + math.pow(py - oy, 2));
      d = math.min(d, (dist - r).abs());
    }
    return d - stroke / 2;
  }

  /// Путь для векторного XML (рисуется обводкой).
  String path() {
    String f(double v) =>
        v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
    final sweep = (sx * sy > 0) ? 1 : 0;
    return 'M${f(cx)},${f(cy + sy * arm)}'
        'V${f(cy + sy * r)}'
        'A${f(r)},${f(r)} 0 0 $sweep ${f(cx + sx * r)},${f(cy)}'
        'H${f(cx + sx * arm)}';
  }
}

/// Плитка быстрых настроек, 24×24: скруглённые уголки видоискателя
/// (как рамка в сканере) и упрощённый QR внутри — три «глаза» и две
/// точки, чтобы не сливалось на маленьком размере.
List<Shape> tileShapes() {
  const lo = 3.0, hi = 21.0;
  final shapes = <Shape>[
    for (final (cx, cy, sx, sy) in [
      (lo, lo, 1, 1),
      (hi, lo, -1, 1),
      (lo, hi, 1, -1),
      (hi, hi, -1, -1),
    ])
      Bracket(cx, cy, sx, sy, arm: 5.5, r: 3.5, stroke: 2),
  ];
  void eye(double x, double y) {
    const size = 4.4, ring = 1.0;
    shapes
      ..add(
        RRect(
          x,
          y,
          size,
          size,
          1.5,
          hole: RRect(
            x + ring,
            y + ring,
            size - 2 * ring,
            size - 2 * ring,
            0.5,
          ),
        ),
      )
      ..add(RRect(x + 1.7, y + 1.7, 1.0, 1.0, 0.35));
  }

  eye(7, 7);
  eye(12.6, 7);
  eye(7, 12.6);
  shapes
    ..add(RRect(12.6, 12.6, 1.8, 1.8, 0.6))
    ..add(RRect(15.2, 15.2, 1.8, 1.8, 0.6));
  return shapes;
}

/// Растеризация: покрытие пикселя по расстоянию до ближайшей фигуры.
img.Image render(
  int size,
  List<Shape> shapes, {
  required img.Color fg,
  img.Color? bg,
  double bgRadius = 0,
}) {
  final out = img.Image(width: size, height: size, numChannels: 4);
  final back = bg == null
      ? null
      : RRect(0, 0, size.toDouble(), size.toDouble(), bgRadius);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final px = x + 0.5, py = y + 0.5;
      var d = double.infinity;
      for (final s in shapes) {
        d = math.min(d, s.sdf(px, py));
      }
      final cover = (0.5 - d).clamp(0.0, 1.0);
      final bCover = back == null
          ? 0.0
          : (0.5 - back.sdf(px, py)).clamp(0.0, 1.0);
      // Фигура поверх фона.
      final a = cover + bCover * (1 - cover);
      if (a <= 0) {
        out.setPixelRgba(x, y, 0, 0, 0, 0);
        continue;
      }
      double mix(num f, num b) => (f * cover + b * bCover * (1 - cover)) / a;
      out.setPixelRgba(
        x,
        y,
        mix(fg.r, bg?.r ?? 0).round(),
        mix(fg.g, bg?.g ?? 0).round(),
        mix(fg.b, bg?.b ?? 0).round(),
        (a * 255).round(),
      );
    }
  }
  return out;
}

String vector(
  double size,
  List<Shape> shapes,
  String color, {
  String? comment,
}) {
  final b = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="utf-8"?>')
    ..writeln(
      '<!-- Создано tool/make_icons.dart${comment == null ? '' : ': $comment'}. -->',
    )
    ..writeln(
      '<vector xmlns:android="http://schemas.android.com/apk/res/android"',
    )
    ..writeln('    android:width="${size.toStringAsFixed(0)}dp"')
    ..writeln('    android:height="${size.toStringAsFixed(0)}dp"')
    ..writeln('    android:viewportWidth="${size.toStringAsFixed(0)}"')
    ..writeln('    android:viewportHeight="${size.toStringAsFixed(0)}">');
  for (final s in shapes) {
    switch (s) {
      case final RRect r:
        b
          ..writeln('    <path')
          ..writeln('        android:fillColor="$color"')
          ..writeln(r.hole == null ? '' : '        android:fillType="evenOdd"')
          ..writeln('        android:pathData="${r.path()}" />');
      case final Bracket k:
        b
          ..writeln('    <path')
          ..writeln('        android:strokeColor="$color"')
          ..writeln('        android:strokeWidth="${k.stroke}"')
          ..writeln('        android:strokeLineCap="round"')
          ..writeln('        android:pathData="${k.path()}" />');
    }
  }
  b.writeln('</vector>');
  return b.toString().replaceAll(RegExp(r'\n\n'), '\n');
}

void writeFile(String path, Object data) {
  final f = File(path)..parent.createSync(recursive: true);
  if (data is String) {
    f.writeAsStringSync(data);
  } else {
    f.writeAsBytesSync(data as List<int>);
  }
}

void main(List<String> args) {
  const ink = '#FF101010';
  final inkColor = img.ColorRgb8(0x10, 0x10, 0x10);
  final white = img.ColorRgb8(255, 255, 255);
  final qr = qrShapes();
  const res = 'android/app/src/main/res';

  // Android 8+: адаптивная иконка 108dp, QR 46dp по центру (в безопасной зоне 66dp).
  final adaptive = [for (final s in qr) s.scaled(46, 31, 31)];
  writeFile(
    '$res/drawable/ic_launcher_foreground.xml',
    vector(108, adaptive, ink, comment: 'передний план иконки'),
  );
  writeFile(
    '$res/drawable/ic_launcher_monochrome.xml',
    vector(
      108,
      adaptive,
      '#FFFFFFFF',
      comment: 'слой для тематических иконок Android 13',
    ),
  );
  writeFile('$res/mipmap-anydpi-v26/ic_launcher.xml', '''
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />
</adaptive-icon>
''');
  writeFile('$res/values/ic_launcher_colors.xml', '''
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#FFFFFFFF</color>
</resources>
''');

  // Плитка быстрых настроек: система сама красит её в цвета шторки.
  writeFile(
    '$res/drawable/ic_qs_scan.xml',
    vector(24, tileShapes(), '#FFFFFFFF', comment: 'плитка быстрых настроек'),
  );

  // Android 7 и старше: PNG-иконка — белый скруглённый квадрат с QR.
  for (final (dir, px) in [
    ('mdpi', 48),
    ('hdpi', 72),
    ('xhdpi', 96),
    ('xxhdpi', 144),
    ('xxxhdpi', 192),
  ]) {
    final inset = px * 0.08, side = px - 2 * inset, q = side * 0.62;
    final shapes = [
      for (final s in qr) s.scaled(q, (px - q) / 2, (px - q) / 2),
    ];
    final icon = render(
      px,
      shapes,
      fg: inkColor,
      bg: white,
      bgRadius: side * 0.22,
    );
    // Фон рисуется на весь холст, поэтому обрезаем по отступу.
    final framed = img.Image(width: px, height: px, numChannels: 4);
    final bgShape = RRect(inset, inset, side, side, side * 0.22);
    for (var y = 0; y < px; y++) {
      for (var x = 0; x < px; x++) {
        final c = icon.getPixel(x, y);
        final m = (0.5 - bgShape.sdf(x + 0.5, y + 0.5)).clamp(0.0, 1.0);
        framed.setPixelRgba(x, y, c.r, c.g, c.b, (c.a * m).round());
      }
    }
    writeFile('$res/mipmap-$dir/ic_launcher.png', img.encodePng(framed));
  }

  // iOS: квадрат без прозрачности, углы скругляет система. QR — 60% стороны.
  const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
  for (final (name, px) in [
    ('20x20@1x', 20),
    ('20x20@2x', 40),
    ('20x20@3x', 60),
    ('29x29@1x', 29),
    ('29x29@2x', 58),
    ('29x29@3x', 87),
    ('40x40@1x', 40),
    ('40x40@2x', 80),
    ('40x40@3x', 120),
    ('60x60@2x', 120),
    ('60x60@3x', 180),
    ('76x76@1x', 76),
    ('76x76@2x', 152),
    ('83.5x83.5@2x', 167),
    ('1024x1024@1x', 1024),
  ]) {
    final q = px * 0.6;
    final shapes = [
      for (final s in qr) s.scaled(q, (px - q) / 2, (px - q) / 2),
    ];
    final icon = render(px, shapes, fg: inkColor, bg: white);
    writeFile(
      '$ios/Icon-App-$name.png',
      img.encodePng(icon.convert(numChannels: 3)),
    );
  }

  if (args.contains('--preview')) {
    final big = [for (final s in qr) s.scaled(300, 106, 106)];
    writeFile(
      'build/icons/app_512.png',
      img.encodePng(render(512, big, fg: inkColor, bg: white, bgRadius: 112)),
    );
    final tile = [for (final s in tileShapes()) s.scaled(16, 0, 0)];
    writeFile(
      'build/icons/tile_384.png',
      img.encodePng(
        render(
          384,
          tile,
          fg: white,
          bg: img.ColorRgb8(0x30, 0x30, 0x30),
          bgRadius: 40,
        ),
      ),
    );
    final tileSmall = [for (final s in tileShapes()) s.scaled(3, 0, 0)];
    writeFile(
      'build/icons/tile_72.png',
      img.encodePng(
        render(
          72,
          tileSmall,
          fg: white,
          bg: img.ColorRgb8(0x30, 0x30, 0x30),
          bgRadius: 8,
        ),
      ),
    );
  }
  stdout.writeln('Иконки обновлены.');
}
