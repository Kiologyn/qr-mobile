import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr/qr.dart' as qr;
import 'package:qr_scanner/main.dart';
import 'package:qr_scanner/src/gallery/gallery_screen.dart';
import 'package:qr_scanner/src/gallery/normalized_image.dart';
import 'package:qr_scanner/src/history/history_screen.dart';
import 'package:qr_scanner/src/history/history_store.dart';
import 'package:qr_scanner/src/payload/qr_payload.dart';
import 'package:qr_scanner/src/result/qr_actions.dart';
import 'package:qr_scanner/src/result/result_sheet.dart';
import 'package:qr_scanner/src/scan/code_detector.dart';
import 'package:qr_scanner/src/scan/frame_painter.dart';

import 'table_photo.dart';

/// Код на тестовой картинке: содержимое и ожидаемый прямоугольник в пикселях.
class PlacedCode {
  const PlacedCode(this.value, this.rect);

  final String value;
  final Rect rect;
}

const _module = 12;

img.Image renderQr(String data) {
  final code = qr.QrCode(payload: qr.QrPayload.fromString(data));
  final image = qr.QrImage(code);
  final size = code.moduleCount * _module;
  final out = img.Image(width: size, height: size);
  img.fill(out, color: img.ColorRgb8(255, 255, 255));
  for (var r = 0; r < code.moduleCount; r++) {
    for (var c = 0; c < code.moduleCount; c++) {
      if (!image.isDark(r, c)) continue;
      img.fillRect(
        out,
        x1: c * _module,
        y1: r * _module,
        x2: (c + 1) * _module - 1,
        y2: (r + 1) * _module - 1,
        color: img.ColorRgb8(0, 0, 0),
      );
    }
  }
  return out;
}

/// Фото 1200x1800: деревянный стол и три QR-кода на белых карточках.
Future<(String, List<PlacedCode>)> makeTestImage() async {
  final canvas = img.copyResize(
    img.decodeJpg(base64Decode(tablePhotoJpegBase64))!,
    width: 1200,
    height: 1800,
    interpolation: img.Interpolation.cubic,
  );
  final contents = [
    (const Offset(120, 150), 'https://example.com/first'),
    (const Offset(620, 720), 'WIFI:T:WPA;S:Home;P:password123;;'),
    (const Offset(160, 1300), 'Just some text'),
  ];
  final placed = <PlacedCode>[];
  for (final (pos, value) in contents) {
    final code = renderQr(value);
    // Карточка с белым полем в 3 модуля и мягкой тенью.
    const margin = 3 * _module;
    final x1 = pos.dx.toInt() - margin, y1 = pos.dy.toInt() - margin;
    final x2 = pos.dx.toInt() + code.width + margin;
    final y2 = pos.dy.toInt() + code.height + margin;
    for (var i = 1; i <= 12; i++) {
      img.fillRect(
        canvas,
        x1: x1 + 6 + i,
        y1: y1 + 10 + i,
        x2: x2 + 6 + i,
        y2: y2 + 10 + i,
        radius: 18,
        color: img.ColorRgba8(0, 0, 0, 10),
      );
    }
    img.fillRect(
      canvas,
      x1: x1,
      y1: y1,
      x2: x2,
      y2: y2,
      radius: 18,
      color: img.ColorRgb8(250, 250, 248),
    );
    img.compositeImage(
      canvas,
      code,
      dstX: pos.dx.toInt(),
      dstY: pos.dy.toInt(),
    );
    placed.add(
      PlacedCode(
        value,
        Rect.fromLTWH(
          pos.dx,
          pos.dy,
          code.width.toDouble(),
          code.height.toDouble(),
        ),
      ),
    );
  }
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/it_three_codes.png');
  await file.writeAsBytes(img.encodePng(canvas));
  return (file.path, placed);
}

/// На iOS-симуляторе Vision не работает (ограничение Apple), поэтому там
/// распознавание подменяется заранее известными координатами.
class KnownCodesDetector implements CodeDetector {
  KnownCodesDetector(this.codes);

  final List<PlacedCode> codes;

  @override
  Future<List<DetectedCode>> detect(String imagePath) async => [
    for (final c in codes)
      DetectedCode(c.value, [
        c.rect.topLeft,
        c.rect.topRight,
        c.rect.bottomRight,
        c.rect.bottomLeft,
      ]),
  ];
}

bool get _realRecognition => Platform.isAndroid;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  var surfaceConverted = false;

  Future<void> screenshot(WidgetTester tester, String name) async {
    if (Platform.isAndroid && !surfaceConverted) {
      // Привязка возвращает поверхность обратно в конце каждого теста,
      // поэтому флаг живёт только до конца текущего теста.
      await binding.convertFlutterSurfaceToImage();
      surfaceConverted = true;
      addTearDown(() => surfaceConverted = false);
    }
    await tester.pumpAndSettle();
    await binding.takeScreenshot(name);
  }

  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    final end = DateTime.now().add(const Duration(seconds: 20));
    while (finder.evaluate().isEmpty) {
      if (DateTime.now().isAfter(end)) {
        fail('Не дождались: $finder');
      }
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets(
    'распознавание на фото находит все три кода с правильными углами',
    (tester) async {
      final (path, placed) = await makeTestImage();
      final found = await MobileScannerDetector().detect(path);
      expect(
        found.map((c) => c.value).toSet(),
        placed.map((c) => c.value).toSet(),
      );
      for (final p in placed) {
        final c = found.singleWhere((c) => c.value == p.value);
        final tolerance = _module * 1.5;
        expect((c.corners[0] - p.rect.topLeft).distance, lessThan(tolerance));
        expect(
          (c.corners[2] - p.rect.bottomRight).distance,
          lessThan(tolerance),
        );
      }
    },
    skip: !_realRecognition,
  );

  testWidgets('код на прозрачном фоне распознаётся после нормализации', (
    tester,
  ) async {
    // Чёрные модули на прозрачном фоне, как в PNG многих генераторов.
    const value = 'https://example.com/transparent';
    final code = renderQr(value);
    final src = img.Image(
      width: code.width + 240,
      height: code.height + 240,
      numChannels: 4,
    );
    img.fill(src, color: img.ColorRgba8(0, 0, 0, 0));
    for (final p in code) {
      if (p.r < 128) {
        src.setPixelRgba(p.x + 120, p.y + 120, 0, 0, 0, 255);
      }
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/transparent_qr.png')
      ..writeAsBytesSync(img.encodePng(src));

    final normalized = await NormalizedImage.fromFile(file.path);
    addTearDown(normalized.dispose);
    final found = await MobileScannerDetector().detect(normalized.path);
    expect(found.map((c) => c.value), [value]);
  }, skip: !_realRecognition);

  testWidgets('экран фото: три рамки, выбор кода нажатием', (tester) async {
    final (path, placed) = await makeTestImage();
    await tester.pumpWidget(
      QrApp(
        locale: const Locale('en'),
        home: GalleryScreen(
          imagePath: path,
          detector: _realRecognition ? null : KnownCodesDetector(placed),
        ),
      ),
    );
    await pumpUntil(tester, find.text('Codes found: 3. Tap the one you need'));
    final painter = tester.widget<CustomPaint>(
      find.byKey(const Key('code-frames')),
    );
    expect((painter.painter! as CodeFramesPainter).frames, hasLength(3));
    await screenshot(tester, '01_gallery_three_codes');

    // Нажимаем в центр второго кода (Wi-Fi), пересчитав координаты под экран.
    final view = tester.getSize(find.byType(GalleryScreen));
    final scale = (view.width / 1200).clamp(0, view.height / 1800).toDouble();
    final dx = (view.width - 1200 * scale) / 2;
    final dy = (view.height - 1800 * scale) / 2;
    final center = placed[1].rect.center;
    await tester.tapAt(Offset(center.dx * scale + dx, center.dy * scale + dy));
    await tester.pumpAndSettle();

    expect(find.text('Wi-Fi network'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('password123'), findsOneWidget);
    await screenshot(tester, '02_wifi_result');
  });

  testWidgets('ссылка tg:// без Telegram: настоящий запуск и диалог', (
    tester,
  ) async {
    // На эмуляторе и симуляторе Telegram не установлен: системный запуск
    // должен вернуть «не открылось», а форма — предложить замену.
    await tester.pumpWidget(
      QrApp(
        locale: const Locale('en'),
        home: Scaffold(
          body: ResultSheet(
            payload: QrPayload.parse('tg://resolve?domain=telegram'),
            actions: const QrActions(),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open in Telegram'));
    await pumpUntil(tester, find.text('Telegram is not installed.'));
    expect(find.text('Open in browser'), findsOneWidget);
    expect(find.text('Install'), findsOneWidget);
    await screenshot(tester, '04_app_link_not_installed');
  });

  testWidgets('экран истории', (tester) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/it_history.json');
    if (file.existsSync()) file.deleteSync();
    final store = HistoryStore(file: () async => file);
    final now = DateTime.now();
    await store.add(
      'Just some text',
      now: now.subtract(const Duration(days: 3)),
    );
    await store.add(
      'WIFI:T:WPA;S:Home;P:password123;;',
      now: now.subtract(const Duration(days: 1)),
    );
    await store.add('tg://resolve?domain=telegram', now: now);
    await store.add('https://example.com/first', now: now);
    await tester.pumpWidget(
      QrApp(
        locale: const Locale('en'),
        home: HistoryScreen(store: store),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('https://example.com/first'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    await screenshot(tester, '05_history');
  });

  testWidgets('приложение запускается, есть кнопки галереи и истории', (
    tester,
  ) async {
    await tester.pumpWidget(const QrApp(locale: Locale('en')));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(const Key('gallery-button')), findsOneWidget);
    expect(find.byKey(const Key('history-button')), findsOneWidget);
    await screenshot(tester, '03_scanner_start');
  });
}
