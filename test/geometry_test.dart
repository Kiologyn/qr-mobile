import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_scanner/src/scan/geometry.dart';
import 'package:qr_scanner/src/scan/lock_on.dart';

void main() {
  group('mapPoints', () {
    test('cover: кадр 480x640 на экран 400x800 обрезается по бокам', () {
      // Масштаб = max(400/480, 800/640) = 1.25 → картинка 600x800,
      // по бокам срезано по 100.
      final p = mapPoints(
        const [Offset(0, 0), Offset(480, 640), Offset(240, 320)],
        const Size(480, 640),
        const Size(400, 800),
        BoxFit.cover,
      );
      expect(p[0], const Offset(-100, 0));
      expect(p[1], const Offset(500, 800));
      expect(p[2], const Offset(200, 400));
    });

    test('contain: картинка 1000x500 в 400x800 вписывается с полями', () {
      // Масштаб 0.4 → 400x200, сверху и снизу по 300.
      final p = mapPoints(
        const [Offset(0, 0), Offset(1000, 500)],
        const Size(1000, 500),
        const Size(400, 800),
        BoxFit.contain,
      );
      expect(p[0], const Offset(0, 300));
      expect(p[1], const Offset(400, 500));
    });

    test('пустые размеры', () {
      expect(
        mapPoints(
          const [Offset.zero],
          Size.zero,
          const Size(1, 1),
          BoxFit.cover,
        ),
        isEmpty,
      );
    });
  });

  test('nearestTo выбирает код ближе к центру', () {
    List<Offset> square(double x, double y) => [
      Offset(x, y),
      Offset(x + 10, y),
      Offset(x + 10, y + 10),
      Offset(x, y + 10),
    ];
    final quads = [square(0, 0), square(95, 95), square(300, 300)];
    expect(nearestTo(quads, const Offset(100, 100)), 1);
    expect(nearestTo(const [], Offset.zero), -1);
  });

  test('containsPoint для повёрнутого квадрата', () {
    const diamond = [
      Offset(50, 0),
      Offset(100, 50),
      Offset(50, 100),
      Offset(0, 50),
    ];
    expect(containsPoint(diamond, const Offset(50, 50)), isTrue);
    expect(containsPoint(diamond, const Offset(5, 5)), isFalse);
  });

  test('expandQuad раздвигает от центра', () {
    final e = expandQuad(const [
      Offset(0, 0),
      Offset(10, 0),
      Offset(10, 10),
      Offset(0, 10),
    ], 1);
    expect(e[0].dx, lessThan(0));
    expect(e[2].dy, greaterThan(10));
  });

  group('LockOnTracker', () {
    final t0 = DateTime(2026);
    Duration ms(int v) => Duration(milliseconds: v);

    test('захват после удержания одного кода', () {
      final t = LockOnTracker(hold: ms(400));
      expect(t.onDetected('A', t0), isFalse);
      expect(t.onDetected('A', t0.add(ms(200))), isFalse);
      expect(t.onDetected('A', t0.add(ms(400))), isTrue);
    });

    test('смена кода сбрасывает таймер', () {
      final t = LockOnTracker(hold: ms(400));
      t.onDetected('A', t0);
      expect(t.onDetected('B', t0.add(ms(300))), isFalse);
      expect(t.onDetected('B', t0.add(ms(600))), isFalse);
      expect(t.onDetected('B', t0.add(ms(700))), isTrue);
    });

    test('потеря цели после паузы', () {
      final t = LockOnTracker(lostAfter: ms(350));
      t.onDetected('A', t0);
      expect(t.checkLost(t0.add(ms(300))), isFalse);
      expect(t.checkLost(t0.add(ms(400))), isTrue);
      expect(t.target, isNull);
      expect(t.checkLost(t0.add(ms(900))), isFalse);
    });
  });
}
