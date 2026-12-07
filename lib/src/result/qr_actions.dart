import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../payload/qr_payload.dart';

/// Действия над содержимым кода. Всё, что зависит от платформы, собрано здесь.
class QrActions {
  const QrActions();

  static const _intents = MethodChannel('qr_scanner/intents');

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// Подключение к Wi-Fi из приложения есть только на Android:
  /// на iOS для этого нужен платный entitlement Hotspot Configuration.
  bool get canConnectWifi => _isAndroid;

  Future<void> copy(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  Future<void> share(String text, {Rect? origin}) => SharePlus.instance.share(
    ShareParams(text: text, sharePositionOrigin: origin),
  );

  Future<void> _shareFile(
    String content,
    String name,
    String mime, {
    Rect? origin,
  }) => SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(utf8.encode(content), name: name, mimeType: mime)],
      fileNameOverrides: [name],
      sharePositionOrigin: origin,
    ),
  );

  Future<bool> openUrl(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  /// Можно ли предложить установить приложение для ссылки на этой платформе.
  bool canInstall(AppLinkPayload link) =>
      _isAndroid ? link.androidPackage != null : link.iosAppId != null;

  /// Страница приложения в Google Play (на Android) или App Store (на iOS).
  Future<bool> openStore(AppLinkPayload link) async {
    if (_isAndroid) {
      final id = link.androidPackage!;
      final market = Uri(
        scheme: 'market',
        host: 'details',
        queryParameters: {'id': id},
      );
      // Без Google Play (например, на Huawei) открываем страницу в браузере.
      if (await _tryLaunch(market)) return true;
      return openUrl(
        Uri.https('play.google.com', '/store/apps/details', {'id': id}),
      );
    }
    return openUrl(Uri.https('apps.apple.com', '/app/id${link.iosAppId}'));
  }

  /// Как [openUrl], но ошибка платформы означает «не открылось».
  Future<bool> openAppLink(Uri uri) => _tryLaunch(uri);

  Future<bool> _tryLaunch(Uri uri) async {
    try {
      return await openUrl(uri);
    } on PlatformException {
      return false;
    }
  }

  Future<bool> call(String number) =>
      launchUrl(Uri.parse('tel:${_cleanPhone(number)}'));

  Future<bool> sms(String number, {String? body}) {
    final query = body == null ? '' : '?body=${Uri.encodeComponent(body)}';
    return launchUrl(Uri.parse('sms:${_cleanPhone(number)}$query'));
  }

  Future<bool> email(String to, {String? subject, String? body}) {
    final params = [
      if (subject != null) 'subject=${Uri.encodeComponent(subject)}',
      if (body != null) 'body=${Uri.encodeComponent(body)}',
    ];
    final query = params.isEmpty ? '' : '?${params.join('&')}';
    return launchUrl(Uri.parse('mailto:${Uri.encodeComponent(to)}$query'));
  }

  Future<bool> openMap(GeoPayload geo) {
    final ll = '${geo.latitude},${geo.longitude}';
    final label = geo.query;
    final uri = _isAndroid
        ? Uri.parse(
            'geo:$ll?q=${Uri.encodeComponent(label == null ? ll : '$ll($label)')}',
          )
        : Uri.https('maps.apple.com', '/', {'ll': ll, 'q': label ?? ll});
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<bool> connectWifi(WifiPayload wifi) async {
    final ok = await _intents.invokeMethod<bool>('addWifi', {
      'ssid': wifi.ssid,
      'password': wifi.password,
      'security': wifi.security.name,
      'hidden': wifi.hidden,
    });
    return ok ?? false;
  }

  Future<void> addContact(ContactPayload c, {Rect? origin}) async {
    if (_isAndroid) {
      await _intents.invokeMethod<bool>('insertContact', {
        'name': c.name,
        'organization': c.organization,
        'title': c.title,
        'phones': c.phones,
        'emails': c.emails,
        'url': c.urls.firstOrNull,
        'address': c.address,
        'note': c.note,
      });
    } else {
      await _shareFile(
        c.toVCard(),
        '${_fileName(c.name ?? 'contact')}.vcf',
        'text/vcard',
        origin: origin,
      );
    }
  }

  Future<void> addEvent(EventPayload e, {Rect? origin}) async {
    if (_isAndroid) {
      await _intents.invokeMethod<bool>('insertEvent', {
        'title': e.summary,
        'begin': e.start?.millisecondsSinceEpoch,
        'end': e.end?.millisecondsSinceEpoch,
        'allDay': e.allDay,
        'location': e.location,
        'description': e.description,
      });
    } else {
      final raw = e.raw.trim();
      final ics = raw.toUpperCase().startsWith('BEGIN:VCALENDAR')
          ? raw
          : 'BEGIN:VCALENDAR\r\nVERSION:2.0\r\n$raw\r\nEND:VCALENDAR';
      await _shareFile(
        ics,
        '${_fileName(e.summary.isEmpty ? 'event' : e.summary)}.ics',
        'text/calendar',
        origin: origin,
      );
    }
  }

  static String _cleanPhone(String n) =>
      n.replaceAll(RegExp(r'[^\d+*#,;]'), '');

  static String _fileName(String s) {
    final cleaned = s.replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
    return cleaned.length > 40 ? cleaned.substring(0, 40) : cleaned;
  }
}

/// Прямоугольник виджета на экране: нужен iPad для всплывающего меню «Поделиться».
Rect? originOf(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}
