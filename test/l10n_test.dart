import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_scanner/l10n/l10n.dart';
import 'package:qr_scanner/src/payload/qr_payload.dart';
import 'package:qr_scanner/src/result/qr_actions.dart';
import 'package:qr_scanner/src/result/result_sheet.dart';

/// Во всех языках одинаковый набор строк и те же подстановки `{...}`,
/// что и в английском (основном) файле.
void main() {
  Map<String, Object?> read(String lang) =>
      jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
          as Map<String, Object?>;

  Set<String> keys(Map<String, Object?> arb) =>
      arb.keys.where((k) => !k.startsWith('@')).toSet();

  Set<String> placeholders(Object? text) =>
      RegExp(r'\{(\w+)\}')
          .allMatches(text! as String)
          .map((m) => m[1]!)
          .toSet();

  final en = read('en');
  for (final lang in ['ru', 'es', 'zh', 'ja']) {
    test(lang, () {
      final arb = read(lang);
      expect(keys(arb), keys(en));
      for (final key in keys(en)) {
        expect(placeholders(arb[key]), placeholders(en[key]), reason: key);
        expect((arb[key]! as String).trim(), isNotEmpty, reason: key);
      }
    });
  }

  Future<void> pumpIn(WidgetTester tester, String lang, String raw) =>
      tester.pumpWidget(
        MaterialApp(
          locale: Locale(lang),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ResultSheet(
              payload: QrPayload.parse(raw),
              actions: const QrActions(),
            ),
          ),
        ),
      );

  testWidgets('форма на английском', (tester) async {
    await pumpIn(tester, 'en', 'tg://resolve?domain=durov');
    expect(find.text('Open in Telegram'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    await pumpIn(tester, 'en', 'WIFI:T:WPA;S:Home;P:pw;;');
    expect(find.text('Wi-Fi network'), findsOneWidget);
    expect(find.text('Copy password'), findsOneWidget);
  });

  testWidgets('форма на японском, переводимое название приложения', (
    tester,
  ) async {
    await pumpIn(tester, 'ja', 'yandexmaps://maps.yandex.ru/?pt=37.6,55.7');
    expect(find.text('Yandexマップ'), findsOneWidget);
    expect(find.text('Yandexマップで開く'), findsOneWidget);
    expect(find.text('共有'), findsOneWidget);
  });

  testWidgets('незнакомый язык — английский', (tester) async {
    await pumpIn(tester, 'de', 'hello');
    expect(find.text('Text'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
  });
}
