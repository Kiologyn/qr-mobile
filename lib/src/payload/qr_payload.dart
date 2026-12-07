/// Разбор содержимого QR-кода в типизированные данные.
///
/// Парсер написан на чистом Dart, а не взят из ML Kit / Vision, чтобы
/// на Android и iOS результат был одинаковым и покрывался unit-тестами.
library;

part 'app_link.dart';

sealed class QrPayload {
  const QrPayload(this.raw);

  /// Исходный текст кода без изменений.
  final String raw;

  static QrPayload parse(String raw) {
    final text = raw.trim();
    final upper = text.toUpperCase();

    if (upper.startsWith('WIFI:')) {
      return WifiPayload.tryParse(raw, text) ?? TextPayload(raw);
    }
    if (upper.startsWith('BEGIN:VCARD')) {
      return ContactPayload.fromVCard(raw, text);
    }
    if (upper.startsWith('MECARD:')) {
      return ContactPayload.fromMeCard(raw, text);
    }
    if (upper.startsWith('BEGIN:VEVENT') ||
        upper.startsWith('BEGIN:VCALENDAR')) {
      return EventPayload.tryParse(raw, text) ?? TextPayload(raw);
    }
    if (upper.startsWith('TEL:')) {
      return PhonePayload(raw, number: _decode(text.substring(4)).trim());
    }
    if (upper.startsWith('SMSTO:') || upper.startsWith('SMS:')) {
      return SmsPayload.tryParse(raw, text) ?? TextPayload(raw);
    }
    if (upper.startsWith('MAILTO:')) {
      return EmailPayload.fromMailto(raw, text);
    }
    if (upper.startsWith('MATMSG:')) {
      return EmailPayload.fromMatmsg(raw, text);
    }
    if (upper.startsWith('GEO:')) {
      return GeoPayload.tryParse(raw, text) ?? TextPayload(raw);
    }
    if (upper.startsWith('INTENT:')) {
      return AppLinkPayload.fromIntent(raw, text) ?? TextPayload(raw);
    }
    final url = UrlPayload.tryParse(raw, text);
    if (url != null) return url;
    final appLink = AppLinkPayload.tryParse(raw, text);
    if (appLink != null) return appLink;
    if (_emailRe.hasMatch(text)) {
      return EmailPayload(raw, to: text);
    }
    return TextPayload(raw);
  }
}

final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Разбор query-строки, не падающий на нелатинице без %-кодирования
/// (`Uri.splitQueryString` в этом случае бросает исключение).
/// `+` остаётся плюсом: в mailto/sms/geo он не означает пробел.
Map<String, String> _query(String q) {
  final result = <String, String>{};
  for (final part in q.split('&')) {
    if (part.isEmpty) continue;
    final eq = part.indexOf('=');
    final key = _decode(eq < 0 ? part : part.substring(0, eq)).toLowerCase();
    final value = eq < 0 ? '' : _decode(part.substring(eq + 1));
    result.putIfAbsent(key, () => value);
  }
  return result;
}

String _decode(String s) {
  try {
    return Uri.decodeComponent(s);
  } on ArgumentError {
    return s;
  }
}

/// Делит строку вида `K:v;K2:v2;;` по `;` с учётом экранирования `\`.
/// Возвращает пары (ключ в верхнем регистре, значение без экранирования).
List<(String, String)> _splitFields(String body) {
  final fields = <(String, String)>[];
  final current = StringBuffer();
  var escaped = false;

  void flush() {
    final part = current.toString();
    current.clear();
    final colon = _unescapedColon(part);
    if (colon <= 0) return;
    fields.add((
      part.substring(0, colon).toUpperCase(),
      _unescape(part.substring(colon + 1)),
    ));
  }

  for (final ch in body.split('')) {
    if (escaped) {
      current
        ..write('\\')
        ..write(ch);
      escaped = false;
    } else if (ch == '\\') {
      escaped = true;
    } else if (ch == ';') {
      flush();
    } else {
      current.write(ch);
    }
  }
  if (escaped) current.write('\\');
  flush();
  return fields;
}

int _unescapedColon(String s) {
  for (var i = 0; i < s.length; i++) {
    if (s[i] == '\\') {
      i++;
    } else if (s[i] == ':') {
      return i;
    }
  }
  return -1;
}

String _unescape(String s) {
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (s[i] == '\\' && i + 1 < s.length) {
      i++;
      out.write(s[i] == 'n' || s[i] == 'N' ? '\n' : s[i]);
    } else {
      out.write(s[i]);
    }
  }
  return out.toString();
}

class TextPayload extends QrPayload {
  const TextPayload(super.raw);
}

class UrlPayload extends QrPayload {
  const UrlPayload(super.raw, {required this.uri});

  final Uri uri;

  static UrlPayload? tryParse(String raw, String text) {
    if (text.contains(RegExp(r'\s'))) return null;
    final lower = text.toLowerCase();
    String candidate;
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      candidate = text;
    } else if (lower.startsWith('www.')) {
      candidate = 'https://$text';
    } else {
      return null;
    }
    final uri = Uri.tryParse(candidate);
    if (uri == null || uri.host.isEmpty) return null;
    return UrlPayload(raw, uri: uri);
  }
}

enum WifiSecurity { open, wep, wpa, wpa3 }

class WifiPayload extends QrPayload {
  const WifiPayload(
    super.raw, {
    required this.ssid,
    required this.password,
    required this.security,
    required this.hidden,
  });

  final String ssid;
  final String? password;
  final WifiSecurity security;
  final bool hidden;

  static WifiPayload? tryParse(String raw, String text) {
    final fields = {for (final (k, v) in _splitFields(text.substring(5))) k: v};
    final ssid = fields['S'];
    if (ssid == null || ssid.isEmpty) return null;
    final type = (fields['T'] ?? '').toUpperCase();
    final password = fields['P'];
    final security = switch (type) {
      'WEP' => WifiSecurity.wep,
      'SAE' || 'WPA3' => WifiSecurity.wpa3,
      'NOPASS' => WifiSecurity.open,
      '' when password == null || password.isEmpty => WifiSecurity.open,
      _ => WifiSecurity.wpa,
    };
    return WifiPayload(
      raw,
      ssid: ssid,
      password: (password == null || password.isEmpty) ? null : password,
      security: security,
      hidden: (fields['H'] ?? '').toLowerCase() == 'true',
    );
  }
}

class ContactPayload extends QrPayload {
  const ContactPayload(
    super.raw, {
    this.name,
    this.organization,
    this.title,
    this.phones = const [],
    this.emails = const [],
    this.urls = const [],
    this.address,
    this.note,
  });

  final String? name;
  final String? organization;
  final String? title;
  final List<String> phones;
  final List<String> emails;
  final List<String> urls;
  final String? address;
  final String? note;

  factory ContactPayload.fromMeCard(String raw, String text) {
    final fields = _splitFields(text.substring(7));
    String? name, org, address, note, title;
    final phones = <String>[], emails = <String>[], urls = <String>[];
    for (final (k, v) in fields) {
      if (v.isEmpty) continue;
      switch (k) {
        case 'N':
          // MECARD: "Фамилия,Имя" → "Имя Фамилия".
          final parts = v.split(',').map((p) => p.trim()).toList();
          name = parts.length >= 2 ? '${parts[1]} ${parts[0]}'.trim() : v;
        case 'ORG':
          org = v;
        case 'TITLE':
          title = v;
        case 'TEL':
          phones.add(v);
        case 'EMAIL':
          emails.add(v);
        case 'URL':
          urls.add(v);
        case 'ADR':
          address = v
              .split(',')
              .map((p) => p.trim())
              .where((p) => p.isNotEmpty)
              .join(', ');
        case 'NOTE':
          note = v;
      }
    }
    return ContactPayload(
      raw,
      name: name,
      organization: org,
      title: title,
      phones: phones,
      emails: emails,
      urls: urls,
      address: address,
      note: note,
    );
  }

  factory ContactPayload.fromVCard(String raw, String text) {
    String? fn, n, org, title, address, note;
    final phones = <String>[], emails = <String>[], urls = <String>[];
    for (final line in _unfoldLines(text)) {
      final colon = line.indexOf(':');
      if (colon <= 0) continue;
      final key = line.substring(0, colon).split(';').first.toUpperCase();
      final value = _unescapeVText(line.substring(colon + 1)).trim();
      if (value.isEmpty) continue;
      switch (key) {
        case 'FN':
          fn = value;
        case 'N':
          final parts = value.split(';').map((p) => p.trim()).toList();
          n = [
            if (parts.length > 1) parts[1],
            if (parts.length > 2) parts[2],
            parts[0],
          ].where((p) => p.isNotEmpty).join(' ');
        case 'ORG':
          org = value.split(';').where((p) => p.isNotEmpty).join(', ');
        case 'TITLE':
          title = value;
        case 'TEL':
          phones.add(
            value.replaceFirst(RegExp('^tel:', caseSensitive: false), ''),
          );
        case 'EMAIL':
          emails.add(value);
        case 'URL':
          urls.add(value);
        case 'ADR':
          address = value
              .split(';')
              .map((p) => p.trim())
              .where((p) => p.isNotEmpty)
              .join(', ');
        case 'NOTE':
          note = value;
      }
    }
    return ContactPayload(
      raw,
      name: fn ?? n,
      organization: org,
      title: title,
      phones: phones,
      emails: emails,
      urls: urls,
      address: address,
      note: note,
    );
  }

  /// Текст vCard 3.0 для экспорта (iOS: «Поделиться» → «Контакты»).
  String toVCard() {
    String esc(String s) => s
        .replaceAll('\\', '\\\\')
        .replaceAll('\n', '\\n')
        .replaceAll(',', '\\,')
        .replaceAll(';', '\\;');
    return [
      'BEGIN:VCARD',
      'VERSION:3.0',
      'FN:${esc(name ?? '')}',
      if (organization != null) 'ORG:${esc(organization!)}',
      if (title != null) 'TITLE:${esc(title!)}',
      for (final p in phones) 'TEL:${esc(p)}',
      for (final e in emails) 'EMAIL:${esc(e)}',
      for (final u in urls) 'URL:${esc(u)}',
      if (address != null) 'ADR:;;${esc(address!)};;;;',
      if (note != null) 'NOTE:${esc(note!)}',
      'END:VCARD',
    ].join('\r\n');
  }
}

/// Разворачивает перенесённые строки vCard/iCalendar (RFC 6350 §3.2).
List<String> _unfoldLines(String text) {
  final lines = <String>[];
  for (final line in text.split(RegExp(r'\r\n|\r|\n'))) {
    if ((line.startsWith(' ') || line.startsWith('\t')) && lines.isNotEmpty) {
      lines[lines.length - 1] += line.substring(1);
    } else {
      lines.add(line);
    }
  }
  return lines;
}

String _unescapeVText(String s) => s
    .replaceAll(RegExp(r'\\[nN]'), '\n')
    .replaceAll(r'\,', ',')
    .replaceAll(r'\;', ';')
    .replaceAll(r'\\', '\\');

class PhonePayload extends QrPayload {
  const PhonePayload(super.raw, {required this.number});

  final String number;
}

class SmsPayload extends QrPayload {
  const SmsPayload(super.raw, {required this.number, this.body});

  final String number;
  final String? body;

  static SmsPayload? tryParse(String raw, String text) {
    final upper = text.toUpperCase();
    String number;
    String? body;
    if (upper.startsWith('SMSTO:')) {
      // SMSTO:номер:текст
      final rest = text.substring(6);
      final colon = rest.indexOf(':');
      number = colon < 0 ? rest : rest.substring(0, colon);
      body = colon < 0 ? null : rest.substring(colon + 1);
    } else {
      // sms:номер?body=текст (RFC 5724)
      final rest = text.substring(4);
      final q = rest.indexOf('?');
      number = _decode(q < 0 ? rest : rest.substring(0, q));
      if (q >= 0) {
        body = _query(rest.substring(q + 1))['body'];
      }
    }
    number = number.trim();
    if (number.isEmpty) return null;
    return SmsPayload(
      raw,
      number: number,
      body: (body == null || body.isEmpty) ? null : body,
    );
  }
}

class EmailPayload extends QrPayload {
  const EmailPayload(super.raw, {required this.to, this.subject, this.body});

  final String to;
  final String? subject;
  final String? body;

  factory EmailPayload.fromMailto(String raw, String text) {
    final rest = text.substring(7);
    final q = rest.indexOf('?');
    final to = _decode(q < 0 ? rest : rest.substring(0, q));
    final query = q < 0
        ? const <String, String>{}
        : _query(rest.substring(q + 1));
    String? pick(String key) {
      final v = query[key];
      return (v == null || v.isEmpty) ? null : v;
    }

    return EmailPayload(
      raw,
      to: to,
      subject: pick('subject'),
      body: pick('body'),
    );
  }

  factory EmailPayload.fromMatmsg(String raw, String text) {
    final fields = {for (final (k, v) in _splitFields(text.substring(7))) k: v};
    String? nonEmpty(String? s) => (s == null || s.isEmpty) ? null : s;
    return EmailPayload(
      raw,
      to: fields['TO'] ?? '',
      subject: nonEmpty(fields['SUB']),
      body: nonEmpty(fields['BODY']),
    );
  }
}

class GeoPayload extends QrPayload {
  const GeoPayload(
    super.raw, {
    required this.latitude,
    required this.longitude,
    this.query,
  });

  final double latitude;
  final double longitude;
  final String? query;

  static GeoPayload? tryParse(String raw, String text) {
    final rest = text.substring(4);
    final q = rest.indexOf('?');
    final coords = (q < 0 ? rest : rest.substring(0, q)).split(';').first;
    final parts = coords.split(',');
    if (parts.length < 2) return null;
    final lat = double.tryParse(parts[0].trim());
    final lon = double.tryParse(parts[1].trim());
    if (lat == null || lon == null) return null;
    if (lat.abs() > 90 || lon.abs() > 180) return null;
    final query = q < 0 ? null : _query(rest.substring(q + 1))['q'];
    return GeoPayload(raw, latitude: lat, longitude: lon, query: query);
  }
}

class EventPayload extends QrPayload {
  const EventPayload(
    super.raw, {
    required this.summary,
    this.start,
    this.end,
    this.allDay = false,
    this.location,
    this.description,
  });

  final String summary;
  final DateTime? start;
  final DateTime? end;
  final bool allDay;
  final String? location;
  final String? description;

  static EventPayload? tryParse(String raw, String text) {
    String? summary, location, description;
    DateTime? start, end;
    var allDay = false;
    var inEvent = false;
    for (final line in _unfoldLines(text)) {
      final upper = line.toUpperCase();
      if (upper.startsWith('BEGIN:VEVENT')) {
        inEvent = true;
        continue;
      }
      if (upper.startsWith('END:VEVENT')) break;
      if (!inEvent) continue;
      final colon = line.indexOf(':');
      if (colon <= 0) continue;
      final key = upper.substring(0, colon).split(';').first;
      final value = _unescapeVText(line.substring(colon + 1)).trim();
      switch (key) {
        case 'SUMMARY':
          summary = value;
        case 'LOCATION':
          location = value.isEmpty ? null : value;
        case 'DESCRIPTION':
          description = value.isEmpty ? null : value;
        case 'DTSTART':
          start = parseICalDate(value);
          allDay = !value.contains('T');
        case 'DTEND':
          end = parseICalDate(value);
      }
    }
    if (!inEvent || ((summary == null || summary.isEmpty) && start == null)) {
      return null;
    }
    return EventPayload(
      raw,
      summary: summary ?? '',
      start: start,
      end: end,
      allDay: allDay,
      location: location,
      description: description,
    );
  }
}

/// Даты iCalendar: `20261207`, `20261207T150000`, `20261207T150000Z`.
/// Время без `Z` считается локальным.
DateTime? parseICalDate(String value) {
  final m = RegExp(r'^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})?(Z)?)?$')
      .firstMatch(value.trim());
  if (m == null) return null;
  int g(int i) => int.parse(m.group(i) ?? '0');
  final args = [g(1), g(2), g(3), g(4), g(5), g(6)];
  return m.group(7) != null
      ? DateTime.utc(args[0], args[1], args[2], args[3], args[4], args[5])
      : DateTime(args[0], args[1], args[2], args[3], args[4], args[5]);
}
