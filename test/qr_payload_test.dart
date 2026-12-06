import 'package:flutter_test/flutter_test.dart';
import 'package:qr_mobile/src/payload/qr_payload.dart';

T parseAs<T extends QrPayload>(String raw) {
  final p = QrPayload.parse(raw);
  expect(p, isA<T>(), reason: 'raw: $raw');
  return p as T;
}

void main() {
  group('URL', () {
    test('https', () {
      final p = parseAs<UrlPayload>('https://example.com/a?b=1');
      expect(p.uri.host, 'example.com');
    });
    test('HTTP в верхнем регистре', () {
      parseAs<UrlPayload>('HTTP://EXAMPLE.COM');
    });
    test('www. без схемы получает https', () {
      expect(parseAs<UrlPayload>('www.example.com').uri.scheme, 'https');
    });
    test('текст с пробелами — не ссылка', () {
      parseAs<TextPayload>('see https://example.com now');
    });
    test('другие схемы не открываются как ссылка', () {
      parseAs<TextPayload>('javascript:alert(1)');
      parseAs<TextPayload>('intent://evil#Intent;end');
    });
  });

  group('Wi-Fi', () {
    test('WPA с паролем', () {
      final p = parseAs<WifiPayload>('WIFI:T:WPA;S:Home Net;P:secret123;;');
      expect(p.ssid, 'Home Net');
      expect(p.password, 'secret123');
      expect(p.security, WifiSecurity.wpa);
      expect(p.hidden, isFalse);
    });
    test('поля в любом порядке, экранирование и скрытая сеть', () {
      final p = parseAs<WifiPayload>(
        r'WIFI:S:a\;b\:c;P:p\\q\,r;T:SAE;H:true;;',
      );
      expect(p.ssid, 'a;b:c');
      expect(p.password, r'p\q,r');
      expect(p.security, WifiSecurity.wpa3);
      expect(p.hidden, isTrue);
    });
    test('открытая сеть', () {
      final p = parseAs<WifiPayload>('WIFI:T:nopass;S:Cafe;;');
      expect(p.security, WifiSecurity.open);
      expect(p.password, isNull);
    });
    test('без типа и без пароля — открытая', () {
      expect(parseAs<WifiPayload>('WIFI:S:Cafe;;').security, WifiSecurity.open);
    });
    test('WEP', () {
      expect(
        parseAs<WifiPayload>('WIFI:T:WEP;S:Old;P:12345;;').security,
        WifiSecurity.wep,
      );
    });
    test('без SSID — просто текст', () {
      parseAs<TextPayload>('WIFI:T:WPA;P:x;;');
    });
  });

  group('Контакт', () {
    test('MECARD', () {
      final p = parseAs<ContactPayload>(
        'MECARD:N:Иванов,Иван;TEL:+79001234567;TEL:+79007654321;'
        'EMAIL:ivan@example.com;URL:https://ivan.dev;ADR:ул. Ленина\\, 1;;',
      );
      expect(p.name, 'Иван Иванов');
      expect(p.phones, ['+79001234567', '+79007654321']);
      expect(p.emails, ['ivan@example.com']);
      expect(p.urls, ['https://ivan.dev']);
      expect(p.address, 'ул. Ленина, 1');
    });
    test('vCard с переносом строк и параметрами', () {
      final p = parseAs<ContactPayload>(
        'BEGIN:VCARD\r\nVERSION:3.0\r\nN:Doe;John;;;\r\nFN:John Doe\r\n'
        'ORG:Acme;R&D\r\nTITLE:Engineer\r\n'
        'TEL;TYPE=CELL:+1 555 0100\r\nEMAIL;TYPE=WORK:john@acme.com\r\n'
        'NOTE:line one\\nline\r\n  two\r\nEND:VCARD',
      );
      expect(p.name, 'John Doe');
      expect(p.organization, 'Acme, R&D');
      expect(p.title, 'Engineer');
      expect(p.phones, ['+1 555 0100']);
      expect(p.emails, ['john@acme.com']);
      expect(p.note, 'line one\nline two');
    });
    test('vCard без FN берёт имя из N', () {
      final p = parseAs<ContactPayload>('BEGIN:VCARD\nN:Doe;Jane\nEND:VCARD');
      expect(p.name, 'Jane Doe');
    });
    test('toVCard экранирует спецсимволы', () {
      const c = ContactPayload('', name: 'A;B', phones: ['1']);
      expect(c.toVCard(), contains(r'FN:A\;B'));
      expect(c.toVCard(), contains('TEL:1'));
    });
  });

  group('Телефон, SMS, почта', () {
    test('tel:', () {
      expect(parseAs<PhonePayload>('tel:+7 (900) 123').number, '+7 (900) 123');
    });
    test('SMSTO с текстом', () {
      final p = parseAs<SmsPayload>('SMSTO:+79001234567:Привет: как дела?');
      expect(p.number, '+79001234567');
      expect(p.body, 'Привет: как дела?');
    });
    test('sms: с body', () {
      final p = parseAs<SmsPayload>('sms:+100?body=hello%20world');
      expect(p.number, '+100');
      expect(p.body, 'hello world');
    });
    test('нелатиница без %-кодирования и плюс в query', () {
      expect(parseAs<SmsPayload>('sms:+1?body=Привет 1+1').body, 'Привет 1+1');
      final m = parseAs<EmailPayload>(
        'mailto:a@b.c?Subject=Тема&body=%E2%9C%93',
      );
      expect(m.subject, 'Тема');
      expect(m.body, '✓');
      expect(parseAs<SmsPayload>('sms:+1?body=100%').body, '100%');
    });
    test('mailto с темой и текстом', () {
      final p = parseAs<EmailPayload>(
        'mailto:a@b.com?subject=Hi%20there&body=Text',
      );
      expect(p.to, 'a@b.com');
      expect(p.subject, 'Hi there');
      expect(p.body, 'Text');
    });
    test('MATMSG', () {
      final p = parseAs<EmailPayload>(
        'MATMSG:TO:a@b.com;SUB:Тема;BODY:Текст;;',
      );
      expect(p.to, 'a@b.com');
      expect(p.subject, 'Тема');
      expect(p.body, 'Текст');
    });
    test('голый адрес почты', () {
      expect(parseAs<EmailPayload>('user@example.org').to, 'user@example.org');
    });
  });

  group('Гео', () {
    test('geo: с запросом', () {
      final p = parseAs<GeoPayload>('geo:55.7558,37.6173?q=Красная площадь');
      expect(p.latitude, 55.7558);
      expect(p.longitude, 37.6173);
      expect(p.query, 'Красная площадь');
    });
    test('geo: с высотой', () {
      final p = parseAs<GeoPayload>('geo:-33.86,151.2,10');
      expect(p.latitude, -33.86);
    });
    test('координаты вне диапазона — текст', () {
      parseAs<TextPayload>('geo:91,0');
    });
  });

  group('Событие', () {
    test('VEVENT в VCALENDAR, время UTC', () {
      final p = parseAs<EventPayload>(
        'BEGIN:VCALENDAR\nBEGIN:VEVENT\nSUMMARY:Встреча\n'
        'DTSTART:20261210T150000Z\nDTEND:20261210T160000Z\n'
        'LOCATION:Офис\\, 3 этаж\nEND:VEVENT\nEND:VCALENDAR',
      );
      expect(p.summary, 'Встреча');
      expect(p.start, DateTime.utc(2026, 12, 10, 15));
      expect(p.end, DateTime.utc(2026, 12, 10, 16));
      expect(p.location, 'Офис, 3 этаж');
      expect(p.allDay, isFalse);
    });
    test('событие на весь день', () {
      final p = parseAs<EventPayload>(
        'BEGIN:VEVENT\nSUMMARY:Отпуск\nDTSTART;VALUE=DATE:20261231\nEND:VEVENT',
      );
      expect(p.allDay, isTrue);
      expect(p.start, DateTime(2026, 12, 31));
    });
    test('parseICalDate: локальное время и мусор', () {
      expect(parseICalDate('20260102T030405'), DateTime(2026, 1, 2, 3, 4, 5));
      expect(parseICalDate('завтра'), isNull);
    });
  });

  test('обычный текст сохраняется как есть', () {
    const raw = '  просто текст\nв две строки ';
    expect(parseAs<TextPayload>(raw).raw, raw);
  });
}
