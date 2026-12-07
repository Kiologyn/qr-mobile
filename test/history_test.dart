import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_scanner/l10n/l10n.dart';
import 'package:qr_scanner/src/history/history_screen.dart';
import 'package:qr_scanner/src/history/history_store.dart';

void main() {
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('qr_history_');
    file = File('${dir.path}/sub/history.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  /// Файл фиксируется при создании: отложенная запись из прошлого теста
  /// не должна попасть в файл следующего.
  HistoryStore store({int limit = 200}) {
    final f = file;
    return HistoryStore(file: () async => f, limit: limit);
  }

  group('Хранилище истории', () {
    test('новые сверху, повтор поднимается наверх без дубля', () async {
      final h = store();
      await h.add('a', now: DateTime(2026, 1, 1));
      await h.add('b', now: DateTime(2026, 1, 2));
      await h.add('a', now: DateTime(2026, 1, 3));
      expect(h.entries.map((e) => e.value), ['a', 'b']);
      expect(h.entries.first.time, DateTime(2026, 1, 3));
    });

    test('сохраняется в файл и читается заново', () async {
      final h = store();
      await h.add('https://example.com', now: DateTime(2026, 5, 1, 12));
      await h.add('WIFI:S:Дом;P:пароль;;', now: DateTime(2026, 5, 2, 12));
      await h.flush();

      final again = store();
      await again.load();
      expect(again.entries.map((e) => e.value), [
        'WIFI:S:Дом;P:пароль;;',
        'https://example.com',
      ]);
      expect(again.entries.last.time, DateTime(2026, 5, 1, 12));
    });

    test('лимит записей', () async {
      final h = store(limit: 3);
      for (var i = 0; i < 5; i++) {
        await h.add('$i');
      }
      expect(h.entries.map((e) => e.value), ['4', '3', '2']);
    });

    test('удаление, возврат на место, очистка', () async {
      final h = store();
      for (final v in ['c', 'b', 'a']) {
        await h.add(v);
      }
      final b = h.entries[1];
      await h.remove(b);
      expect(h.entries.map((e) => e.value), ['a', 'c']);
      await h.restore(b, 1);
      expect(h.entries.map((e) => e.value), ['a', 'b', 'c']);
      await h.clear();
      expect(h.entries, isEmpty);
      await h.flush();
      expect(file.readAsStringSync(), '[]');
    });

    test('повреждённый файл — пустая история, без падения', () async {
      file
        ..parent.createSync(recursive: true)
        ..writeAsStringSync('{не json');
      final h = store();
      await h.load();
      expect(h.entries, isEmpty);
      await h.add('x');
      expect(h.entries.single.value, 'x');
    });
  });

  group('Экран истории', () {
    final now = DateTime(2026, 12, 7, 15);

    Future<HistoryStore> filled() async {
      final h = store();
      await h.add('Просто текст', now: DateTime(2026, 11, 30, 9, 5));
      await h.add('WIFI:T:WPA;S:Дом;P:pw;;', now: DateTime(2026, 12, 6, 22));
      await h.add('tg://resolve?domain=durov', now: DateTime(2026, 12, 7, 14));
      return h;
    }

    Future<void> pump(WidgetTester tester, HistoryStore h) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HistoryScreen(store: h, now: () => now),
      ),
    );

    testWidgets('пустая история', (tester) async {
      final h = await tester.runAsync(() async {
        final h = store();
        await h.load();
        return h;
      });
      await pump(tester, h!);
      expect(find.text('История пуста'), findsOneWidget);
      expect(find.byTooltip('Очистить историю'), findsNothing);
    });

    testWidgets('записи: содержимое, тип и время', (tester) async {
      final h = await tester.runAsync(filled);
      await pump(tester, h!);
      expect(find.text('tg://resolve?domain=durov'), findsOneWidget);
      expect(find.text('Telegram · Сегодня, 14:00'), findsOneWidget);
      expect(find.text('Дом'), findsOneWidget);
      expect(find.text('Сеть Wi-Fi · Вчера, 22:00'), findsOneWidget);
      expect(find.text('Текст · 30.11.2026, 09:05'), findsOneWidget);
    });

    testWidgets('нажатие открывает форму с действиями', (tester) async {
      final h = await tester.runAsync(filled);
      await pump(tester, h!);
      await tester.tap(find.text('Дом'));
      await tester.pumpAndSettle();
      expect(find.text('Копировать пароль'), findsOneWidget);
    });

    testWidgets('свайп удаляет, «Отменить» возвращает', (tester) async {
      final h = await tester.runAsync(filled);
      await pump(tester, h!);
      await tester.drag(find.text('Дом'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Дом'), findsNothing);
      expect(h.entries, hasLength(2));
      await tester.tap(find.text('Отменить'));
      await tester.pumpAndSettle();
      expect(h.entries.map((e) => e.value).elementAt(1), contains('Дом'));
      expect(find.text('Дом'), findsOneWidget);
    });

    testWidgets('очистка с подтверждением', (tester) async {
      final h = await tester.runAsync(filled);
      await pump(tester, h!);
      await tester.tap(find.byTooltip('Очистить историю'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Очистить'));
      await tester.pumpAndSettle();
      expect(h.entries, isEmpty);
      expect(find.text('История пуста'), findsOneWidget);
    });
  });
}
