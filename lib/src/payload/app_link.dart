part of 'qr_payload.dart';

/// Приложение, которому принадлежит схема ссылки.
class KnownApp {
  const KnownApp(
    this.title, {
    this.androidPackage,
    this.iosAppId,
    this.isBrand = true,
    this.id,
  });

  /// Название приложения (`Telegram`) или, если [isBrand] = false,
  /// описание содержимого (`Bitcoin payment`): такие ссылки открывает
  /// любое подходящее приложение. Названия с [id] переводятся в интерфейсе.
  final String title;

  /// Ключ перевода названия; null — название одинаково на всех языках.
  final String? id;

  /// Пакет в Google Play: для кнопки «Установить» на Android.
  final String? androidPackage;

  /// Числовой id в App Store: для кнопки «Установить» на iOS.
  final String? iosAppId;

  final bool isBrand;
}

const _telegram = KnownApp(
  'Telegram',
  androidPackage: 'org.telegram.messenger',
  iosAppId: '686449807',
);
const _zoom = KnownApp(
  'Zoom',
  androidPackage: 'us.zoom.videomeetings',
  iosAppId: '546505307',
);
const _youtube = KnownApp(
  'YouTube',
  androidPackage: 'com.google.android.youtube',
  iosAppId: '544007664',
);
const _vk = KnownApp('VK', androidPackage: 'com.vkontakte.android');
const _appStore = KnownApp('App Store');
const _faceTime = KnownApp('FaceTime');

/// Схемы известных приложений. Id и пакеты сверены с App Store и Google Play.
const _knownApps = <String, KnownApp>{
  'tg': _telegram,
  'viber': KnownApp(
    'Viber',
    androidPackage: 'com.viber.voip',
    iosAppId: '382617920',
  ),
  'whatsapp': KnownApp(
    'WhatsApp',
    androidPackage: 'com.whatsapp',
    iosAppId: '310633997',
  ),
  'zoommtg': _zoom,
  'zoomus': _zoom,
  'spotify': KnownApp(
    'Spotify',
    androidPackage: 'com.spotify.music',
    iosAppId: '324684580',
  ),
  'instagram': KnownApp(
    'Instagram',
    androidPackage: 'com.instagram.android',
    iosAppId: '389801252',
  ),
  'fb': KnownApp(
    'Facebook',
    androidPackage: 'com.facebook.katana',
    iosAppId: '284882215',
  ),
  'twitter': KnownApp(
    'X',
    androidPackage: 'com.twitter.android',
    iosAppId: '333903271',
  ),
  'youtube': _youtube,
  'vnd.youtube': _youtube,
  'vk': _vk,
  'vkontakte': _vk,
  'yandexmaps': KnownApp(
    'Yandex Maps',
    id: 'yandexmaps',
    androidPackage: 'ru.yandex.yandexmaps',
    iosAppId: '313877526',
  ),
  'yandexnavi': KnownApp(
    'Yandex Navigator',
    id: 'yandexnavi',
    androidPackage: 'ru.yandex.yandexnavi',
    iosAppId: '474500851',
  ),
  'market': KnownApp('Google Play'),
  'itms-apps': _appStore,
  'itms-appss': _appStore,
  'facetime': _faceTime,
  'facetime-audio': _faceTime,
  'bitcoin': KnownApp('Bitcoin payment', isBrand: false, id: 'bitcoin'),
  'ethereum': KnownApp('Ethereum payment', isBrand: false, id: 'ethereum'),
  'magnet': KnownApp('Torrent', isBrand: false, id: 'torrent'),
  'otpauth': KnownApp('Two-factor key', isBrand: false, id: 'otp'),
  'sip': KnownApp('SIP call', isBrand: false, id: 'sip'),
};

/// Схемы, которые нельзя открывать из QR-кода: выполнение кода, доступ к
/// файлам и внутренним экранам приложений. Такое содержимое остаётся текстом.
const _blockedSchemes = {
  'javascript',
  'vbscript',
  'file',
  'content',
  'data',
  'blob',
  'about',
  'chrome',
  'android-app',
  'intent',
  'http',
  'https',
};

final _schemeRe = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*$');
final _packageRe = RegExp(r'^[a-zA-Z]\w*(\.[a-zA-Z]\w*)+$');

/// Ссылка, которую открывает не браузер, а приложение: `tg://`, `viber://`,
/// `bitcoin:` и т.п. Получается и из Android-ссылок `intent://`.
class AppLinkPayload extends QrPayload {
  const AppLinkPayload(
    super.raw, {
    required this.uri,
    this.app,
    this.androidPackage,
    this.iosAppId,
    this.webFallback,
  });

  final Uri uri;

  /// Известное приложение для схемы; null — схема незнакомая.
  final KnownApp? app;

  /// Для кнопки «Установить»: из `intent://` или из [app].
  final String? androidPackage;
  final String? iosAppId;

  /// Та же страница в браузере, если у приложения есть веб-версия.
  final Uri? webFallback;

  String get scheme => uri.scheme;

  /// Адрес для показа: с кириллицей вместо %-кодов.
  String get readable {
    final s = uri.toString();
    try {
      return Uri.decodeFull(s);
    } on ArgumentError {
      return s;
    }
  }

  static AppLinkPayload _create(
    String raw,
    Uri uri, {
    String? androidPackage,
    Uri? webFallback,
  }) {
    final app = _knownApps[uri.scheme];
    return AppLinkPayload(
      raw,
      uri: uri,
      app: app,
      androidPackage: androidPackage ?? app?.androidPackage,
      iosAppId: app?.iosAppId,
      webFallback: webFallback ?? _webFallbackFor(uri),
    );
  }

  /// `схема://…` с любой схемой или `схема:…` с известной.
  /// Строка вида `Время:12` ссылкой не считается.
  static AppLinkPayload? tryParse(String raw, String text) {
    if (text.contains(RegExp(r'\s'))) return null;
    final colon = text.indexOf(':');
    if (colon <= 0) return null;
    final scheme = text.substring(0, colon).toLowerCase();
    if (!_schemeRe.hasMatch(scheme) || _blockedSchemes.contains(scheme)) {
      return null;
    }
    final rest = text.substring(colon + 1);
    if (rest.isEmpty) return null;
    if (!rest.startsWith('//') && !_knownApps.containsKey(scheme)) return null;
    final uri = Uri.tryParse(text);
    if (uri == null) return null;
    return _create(raw, uri);
  }

  /// Android-ссылка `intent://ПУТЬ#Intent;scheme=…;package=…;end`.
  /// Сам intent не запускается (через него можно открыть любой внутренний
  /// экран любого приложения): из него берутся только схема, пакет и
  /// веб-адрес, и собирается обычная ссылка.
  static QrPayload? fromIntent(String raw, String text) {
    if (text.contains(RegExp(r'\s'))) return null;
    final marker = text.indexOf('#Intent;');
    if (marker < 0) return null;
    final path = text.substring('intent:'.length, marker);

    final params = <String, String>{};
    for (final part in text.substring(marker + '#Intent;'.length).split(';')) {
      if (part == 'end') break;
      final eq = part.indexOf('=');
      if (eq <= 0) continue;
      params.putIfAbsent(
        part.substring(0, eq),
        () => _decode(part.substring(eq + 1)),
      );
    }

    final fallback = _webUri(params['S.browser_fallback_url']);
    QrPayload? onlyFallback() =>
        fallback == null ? null : UrlPayload(raw, uri: fallback);

    final scheme = params['scheme']?.toLowerCase();
    if (scheme == null || !_schemeRe.hasMatch(scheme) || path.isEmpty) {
      return onlyFallback();
    }
    final uri = Uri.tryParse('$scheme:$path');
    if (uri == null) return onlyFallback();
    if (scheme == 'http' || scheme == 'https') {
      return _webUri(uri.toString()) == null
          ? onlyFallback()
          : UrlPayload(raw, uri: uri);
    }
    if (_blockedSchemes.contains(scheme)) return onlyFallback();

    final package = params['package'];
    return _create(
      raw,
      uri,
      androidPackage: package != null && _packageRe.hasMatch(package)
          ? package
          : null,
      webFallback: fallback,
    );
  }
}

Uri? _webUri(String? s) {
  if (s == null) return null;
  final uri = Uri.tryParse(s);
  if (uri == null || uri.host.isEmpty) return null;
  return uri.scheme == 'http' || uri.scheme == 'https' ? uri : null;
}

/// `Uri.https` без хвостового `?` при пустых параметрах.
Uri _https(String host, String path, [Map<String, String>? query]) =>
    Uri.https(host, path, query == null || query.isEmpty ? null : query);

/// Веб-версия ссылки приложения, где она однозначно известна.
Uri? _webFallbackFor(Uri uri) {
  try {
    final q = uri.queryParameters;
    switch (uri.scheme) {
      case 'tg':
        switch (uri.host) {
          case 'resolve':
            final domain = q['domain'];
            if (domain == null || domain.isEmpty) return null;
            final post = q['post'];
            return _https(
              't.me',
              post == null ? '/$domain' : '/$domain/$post',
              {if (q['start'] != null) 'start': q['start']!},
            );
          case 'join':
            final invite = q['invite'];
            return invite == null ? null : _https('t.me', '/+$invite');
          case 'addstickers':
            final set = q['set'];
            return set == null ? null : _https('t.me', '/addstickers/$set');
        }
      case 'whatsapp':
        final phone = q['phone']?.replaceAll(RegExp(r'\D'), '');
        if (uri.host != 'send' || phone == null || phone.isEmpty) return null;
        return _https('wa.me', '/$phone', {
          if (q['text'] != null) 'text': q['text']!,
        });
      case 'market':
        if (uri.host == 'details' && q['id'] != null) {
          return _https('play.google.com', '/store/apps/details', {
            'id': q['id']!,
          });
        }
        if (uri.host == 'search' && q['q'] != null) {
          return _https('play.google.com', '/store/search', {
            'q': q['q']!,
            'c': 'apps',
          });
        }
      case 'itms-apps' || 'itms-appss':
        if (uri.host.isEmpty) return null;
        return uri.replace(scheme: 'https');
      case 'spotify':
        // spotify:track:ID → open.spotify.com/track/ID
        final parts = uri.path.split(':');
        if (uri.host.isNotEmpty || parts.length.isOdd) return null;
        return _https('open.spotify.com', '/${parts.join('/')}');
      case 'zoommtg' || 'zoomus':
        final conf = q['confno'];
        if (conf == null || !RegExp(r'^\d+$').hasMatch(conf)) return null;
        final host = uri.host.endsWith('zoom.us') ? uri.host : 'zoom.us';
        return _https(host, '/j/$conf', {
          if (q['pwd'] != null) 'pwd': q['pwd']!,
        });
      case 'youtube' || 'vnd.youtube':
        final id =
            q['v'] ?? (uri.host.isNotEmpty ? uri.host : uri.path.split('?')[0]);
        if (!RegExp(r'^[\w-]{6,}$').hasMatch(id)) return null;
        return _https('www.youtube.com', '/watch', {'v': id});
    }
  } on FormatException {
    return null;
  }
  return null;
}
