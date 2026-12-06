import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_mobile/main.dart';
import 'package:qr_mobile/src/gallery/gallery_screen.dart';
import 'package:qr_mobile/src/payload/qr_payload.dart';
import 'package:qr_mobile/src/result/qr_actions.dart';
import 'package:qr_mobile/src/result/result_sheet.dart';
import 'package:qr_mobile/src/scan/code_detector.dart';

class FakeDetector implements CodeDetector {
  FakeDetector(this.codes);

  final List<DetectedCode> codes;

  @override
  Future<List<DetectedCode>> detect(String imagePath) async => codes;
}

class FakeActions extends QrActions {
  final copied = <String>[];

  @override
  Future<void> copy(String text) async => copied.add(text);
}

/// Картинка 400x800, в тестах она занимает весь экран 400x800 без полей.
ImageLoader fakeLoader(ui.Image image) =>
    (_) async => (image: image.clone(), path: 'fake.png');

DetectedCode code(String value, double x, double y) => DetectedCode(value, [
  Offset(x, y),
  Offset(x + 100, y),
  Offset(x + 100, y + 100),
  Offset(x, y + 100),
]);

Future<void> pumpResult(WidgetTester tester, String raw, {QrActions? actions}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ResultSheet(
          payload: QrPayload.parse(raw),
          actions: actions ?? const QrActions(),
        ),
      ),
    ),
  );
}

void main() {
  group('Форма результата', () {
    testWidgets('ссылка: открыть, копировать, поделиться', (tester) async {
      await pumpResult(tester, 'https://example.com');
      expect(find.text('Ссылка'), findsOneWidget);
      expect(find.text('https://example.com'), findsOneWidget);
      expect(find.text('Открыть'), findsOneWidget);
      expect(find.text('Копировать'), findsOneWidget);
      expect(find.text('Поделиться'), findsOneWidget);
    });

    testWidgets('Wi-Fi: поля и копирование пароля', (tester) async {
      await pumpResult(tester, 'WIFI:T:WPA;S:Home;P:pw123;;');
      expect(find.text('Сеть Wi-Fi'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('pw123'), findsOneWidget);
      expect(find.text('WPA/WPA2'), findsOneWidget);
      expect(find.text('Копировать пароль'), findsOneWidget);
      expect(find.text('Исходный текст'), findsOneWidget);
    });

    testWidgets('контакт', (tester) async {
      await pumpResult(tester, 'MECARD:N:Doe,John;TEL:123;EMAIL:j@d.com;;');
      expect(find.text('John Doe'), findsOneWidget);
      expect(find.text('Добавить в контакты'), findsOneWidget);
      expect(find.text('Позвонить'), findsOneWidget);
      expect(find.text('Написать письмо'), findsOneWidget);
    });

    testWidgets('событие показывает дату', (tester) async {
      await pumpResult(
        tester,
        'BEGIN:VEVENT\nSUMMARY:Party\nDTSTART;VALUE=DATE:20261231\nEND:VEVENT',
      );
      expect(find.text('31.12.2026'), findsOneWidget);
      expect(find.text('Добавить в календарь'), findsOneWidget);
    });

    testWidgets('текст: только копировать и поделиться', (tester) async {
      final actions = FakeActions();
      await pumpResult(tester, 'hello', actions: actions);
      expect(find.byType(FilledButton), findsNothing);
      await tester.tap(find.text('Копировать'));
      await tester.pump();
      expect(actions.copied, ['hello']);
      expect(find.text('Скопировано'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Копировать'), findsOneWidget);
    });
  });

  group('Экран фото', () {
    late ui.Image image;

    setUp(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(Colors.grey, BlendMode.src);
      image = await recorder.endRecording().toImage(400, 800);
    });

    tearDown(() => image.dispose());

    Future<void> pumpGallery(
      WidgetTester tester,
      List<DetectedCode> codes,
    ) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        QrApp(
          home: GalleryScreen(
            imagePath: 'x.jpg',
            detector: FakeDetector(codes),
            loader: fakeLoader(image),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('кода нет — сообщение', (tester) async {
      await pumpGallery(tester, const []);
      expect(find.text('QR-код на изображении не найден'), findsOneWidget);
    });

    testWidgets('один код — форма открывается сразу', (tester) async {
      await pumpGallery(tester, [code('https://one.example', 150, 350)]);
      expect(find.text('https://one.example'), findsOneWidget);
      expect(find.text('Открыть'), findsOneWidget);
    });

    testWidgets('несколько кодов — выбор нажатием', (tester) async {
      await pumpGallery(tester, [
        code('первый', 50, 100),
        code('второй', 250, 500),
      ]);
      expect(find.text('Найдено кодов: 2. Нажмите на нужный'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);

      // Мимо кодов — ничего не происходит.
      await tester.tapAt(const Offset(20, 780));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);

      await tester.tapAt(const Offset(300, 550));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('второй'), findsOneWidget);
      expect(find.text('первый'), findsNothing);
    });
  });
}
