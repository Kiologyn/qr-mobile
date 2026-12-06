import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../payload/qr_payload.dart';
import 'qr_actions.dart';

Future<void> showResultSheet(
  BuildContext context,
  QrPayload payload, {
  QrActions actions = const QrActions(),
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => ResultSheet(payload: payload, actions: actions),
  );
}

class ResultSheet extends StatelessWidget {
  const ResultSheet({super.key, required this.payload, required this.actions});

  final QrPayload payload;
  final QrActions actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (icon, title) = payloadHeader(payload);
    final fields = _fields(payload);
    final structured = switch (payload) {
      TextPayload() || UrlPayload() => false,
      // Для intent:// показываем, из чего собрана ссылка.
      AppLinkPayload(:final raw, :final uri) => raw.trim() != uri.toString(),
      _ => true,
    };

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  foregroundColor: theme.colorScheme.onPrimaryContainer,
                  child: Icon(icon),
                ),
                const SizedBox(width: 16),
                Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
              ],
            ),
            const SizedBox(height: 20),
            for (final (label, value) in fields) _Field(label, value),
            if (structured)
              Theme(
                data: theme.copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    'Исходный текст',
                    style: theme.textTheme.labelLarge,
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SelectableText(
                        payload.raw,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            ..._buildActions(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildActions(BuildContext context) {
    final primary = _primaryActions(context);
    final copyText = switch (payload) {
      UrlPayload(:final uri) || AppLinkPayload(:final uri) => uri.toString(),
      _ => payload.raw,
    };
    return [
      for (final (i, a) in primary.indexed) ...[
        if (i > 0) const SizedBox(height: 8),
        i == 0
            ? FilledButton.icon(
                onPressed: a.onTap,
                icon: Icon(a.icon),
                label: Text(a.label),
              )
            : FilledButton.tonalIcon(
                onPressed: a.onTap,
                icon: Icon(a.icon),
                label: Text(a.label),
              ),
      ],
      if (primary.isNotEmpty) const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: _CopyButton(
              label: 'Копировать',
              onCopy: () => actions.copy(copyText),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Builder(
              builder: (btnContext) => OutlinedButton.icon(
                onPressed: () =>
                    actions.share(copyText, origin: originOf(btnContext)),
                icon: const Icon(Icons.share_outlined),
                label: const Text('Поделиться'),
              ),
            ),
          ),
        ],
      ),
    ];
  }

  List<_Action> _primaryActions(BuildContext context) {
    void run(Future<Object?> Function() f) => unawaited(_guard(context, f));

    return switch (payload) {
      UrlPayload(:final uri) => [
        _Action(
          Icons.open_in_browser,
          'Открыть',
          () => run(() => actions.openUrl(uri)),
        ),
      ],
      final AppLinkPayload link => [
        _Action(
          Icons.open_in_new,
          switch (link.app) {
            KnownApp(isBrand: true, :final title) => 'Открыть в $title',
            _ => 'Открыть в приложении',
          },
          () => run(() async {
            await _openAppLink(context, link);
            return null;
          }),
        ),
      ],
      final WifiPayload w => [
        if (actions.canConnectWifi)
          _Action(
            Icons.wifi,
            'Подключиться',
            () => run(() async {
              // false: открыты настройки Wi-Fi, пароль кладём в буфер для вставки.
              final shown = await actions.connectWifi(w);
              if (!shown && w.password != null) await actions.copy(w.password!);
              return null;
            }),
          ),
        if (w.password != null)
          _Action(
            Icons.key,
            'Копировать пароль',
            () => run(() => actions.copy(w.password!)),
          ),
      ],
      final ContactPayload c => [
        _Action(
          Icons.person_add_alt_1,
          'Добавить в контакты',
          () => run(() => actions.addContact(c, origin: originOf(context))),
        ),
        if (c.phones.isNotEmpty)
          _Action(
            Icons.call,
            'Позвонить',
            () => run(() => actions.call(c.phones.first)),
          ),
        if (c.emails.isNotEmpty)
          _Action(
            Icons.mail_outline,
            'Написать письмо',
            () => run(() => actions.email(c.emails.first)),
          ),
      ],
      PhonePayload(:final number) => [
        _Action(Icons.call, 'Позвонить', () => run(() => actions.call(number))),
        _Action(
          Icons.sms_outlined,
          'Написать SMS',
          () => run(() => actions.sms(number)),
        ),
      ],
      SmsPayload(:final number, :final body) => [
        _Action(
          Icons.sms_outlined,
          'Отправить SMS',
          () => run(() => actions.sms(number, body: body)),
        ),
      ],
      EmailPayload(:final to, :final subject, :final body) => [
        _Action(
          Icons.mail_outline,
          'Написать письмо',
          () => run(() => actions.email(to, subject: subject, body: body)),
        ),
      ],
      final GeoPayload g => [
        _Action(
          Icons.map_outlined,
          'Открыть на карте',
          () => run(() => actions.openMap(g)),
        ),
      ],
      final EventPayload e => [
        _Action(
          Icons.event,
          'Добавить в календарь',
          () => run(() => actions.addEvent(e, origin: originOf(context))),
        ),
      ],
      TextPayload() => const [],
    };
  }

  /// Открывает ссылку в приложении, а если его нет — предлагает
  /// установить его или открыть веб-версию.
  Future<void> _openAppLink(BuildContext context, AppLinkPayload link) async {
    if (await actions.openAppLink(link.uri) || !context.mounted) return;
    final install = actions.canInstall(link);
    final web = link.webFallback;
    final choice = await showDialog<_Fallback>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Не удалось открыть'),
        content: Text(switch (link.app) {
          KnownApp(isBrand: true, :final title) =>
            'Приложение $title не установлено.',
          _ => 'Не найдено приложение, которое открывает такие ссылки.',
        }),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Закрыть'),
          ),
          if (web != null)
            TextButton(
              onPressed: () => Navigator.pop(c, _Fallback.web),
              child: const Text('Открыть в браузере'),
            ),
          if (install)
            FilledButton(
              onPressed: () => Navigator.pop(c, _Fallback.install),
              child: const Text('Установить'),
            ),
        ],
      ),
    );
    if (!context.mounted) return;
    switch (choice) {
      case _Fallback.web:
        await _guard(context, () => actions.openUrl(web!));
      case _Fallback.install:
        await _guard(context, () => actions.openStore(link));
      case null:
        break;
    }
  }

  static Future<void> _guard(
    BuildContext context,
    Future<Object?> Function() f,
  ) async {
    try {
      final result = await f();
      if (result == false && context.mounted) {
        _toast(context, 'Не найдено приложение для этого действия');
      }
    } on Exception {
      if (context.mounted) _toast(context, 'Не удалось выполнить действие');
    }
  }

  static void _toast(BuildContext context, String text) {
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

/// Иконка и название типа содержимого.
(IconData, String) payloadHeader(QrPayload p) => switch (p) {
  UrlPayload() => (Icons.link, 'Ссылка'),
  AppLinkPayload(:final app) => (
    Icons.apps,
    app?.title ?? 'Ссылка на приложение',
  ),
  WifiPayload() => (Icons.wifi, 'Сеть Wi-Fi'),
  ContactPayload() => (Icons.contact_page_outlined, 'Контакт'),
  PhonePayload() => (Icons.call, 'Телефон'),
  SmsPayload() => (Icons.sms_outlined, 'SMS'),
  EmailPayload() => (Icons.mail_outline, 'Электронная почта'),
  GeoPayload() => (Icons.place_outlined, 'Местоположение'),
  EventPayload() => (Icons.event, 'Событие'),
  TextPayload() => (Icons.notes, 'Текст'),
};

/// Одна строка о содержимом: для списка истории.
String payloadSummary(QrPayload p) {
  final s = switch (p) {
    UrlPayload(:final uri) => uri.toString(),
    final AppLinkPayload link => link.readable,
    WifiPayload(:final ssid) => ssid,
    ContactPayload(:final name, :final phones, :final emails) =>
      name ?? phones.firstOrNull ?? emails.firstOrNull ?? '',
    PhonePayload(:final number) => number,
    SmsPayload(:final number, :final body) =>
      body == null ? number : '$number: $body',
    EmailPayload(:final to, :final subject) =>
      subject == null ? to : '$to: $subject',
    GeoPayload(:final latitude, :final longitude, :final query) =>
      query ?? '$latitude, $longitude',
    final EventPayload e => [
      if (e.summary.isNotEmpty) e.summary,
      if (e.start != null) _formatDate(e.start!, e.allDay),
    ].join(', '),
    TextPayload(:final raw) => raw,
  };
  return s.trim().replaceAll(RegExp(r'\s+'), ' ');
}

List<(String, String)> _fields(QrPayload p) => switch (p) {
  UrlPayload(:final uri) => [('Адрес', uri.toString())],
  final AppLinkPayload link => [('Адрес', link.readable)],
  WifiPayload(:final ssid, :final password, :final security, :final hidden) => [
    ('Сеть', ssid),
    (
      'Защита',
      switch (security) {
        WifiSecurity.open => 'Без пароля',
        WifiSecurity.wep => 'WEP',
        WifiSecurity.wpa => 'WPA/WPA2',
        WifiSecurity.wpa3 => 'WPA3',
      },
    ),
    if (password != null) ('Пароль', password),
    if (hidden) ('Скрытая сеть', 'Да'),
  ],
  final ContactPayload c => [
    if (c.name != null) ('Имя', c.name!),
    if (c.organization != null) ('Организация', c.organization!),
    if (c.title != null) ('Должность', c.title!),
    for (final ph in c.phones) ('Телефон', ph),
    for (final e in c.emails) ('Почта', e),
    for (final u in c.urls) ('Сайт', u),
    if (c.address != null) ('Адрес', c.address!),
    if (c.note != null) ('Заметка', c.note!),
  ],
  PhonePayload(:final number) => [('Номер', number)],
  SmsPayload(:final number, :final body) => [
    ('Номер', number),
    if (body != null) ('Текст', body),
  ],
  EmailPayload(:final to, :final subject, :final body) => [
    ('Кому', to),
    if (subject != null) ('Тема', subject),
    if (body != null) ('Текст', body),
  ],
  GeoPayload(:final latitude, :final longitude, :final query) => [
    ('Координаты', '$latitude, $longitude'),
    if (query != null) ('Место', query),
  ],
  final EventPayload e => [
    if (e.summary.isNotEmpty) ('Название', e.summary),
    if (e.start != null) ('Начало', _formatDate(e.start!, e.allDay)),
    if (e.end != null) ('Конец', _formatDate(e.end!, e.allDay)),
    if (e.location != null) ('Место', e.location!),
    if (e.description != null) ('Описание', e.description!),
  ],
  TextPayload(:final raw) => [('', raw)],
};

String _formatDate(DateTime d, bool allDay) {
  final l = d.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  final date = '${two(l.day)}.${two(l.month)}.${l.year}';
  return allDay ? date : '$date ${two(l.hour)}:${two(l.minute)}';
}

enum _Fallback { web, install }

class _Action {
  const _Action(this.icon, this.label, this.onTap);

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _Field extends StatelessWidget {
  const _Field(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (label.isNotEmpty)
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          SelectableText(value, style: theme.textTheme.bodyLarge),
        ],
      ),
    );
  }
}

class _CopyButton extends StatefulWidget {
  const _CopyButton({required this.label, required this.onCopy});

  final String label;
  final Future<void> Function() onCopy;

  @override
  State<_CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<_CopyButton> {
  bool _copied = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () async {
        await widget.onCopy();
        if (!mounted) return;
        setState(() => _copied = true);
        _timer?.cancel();
        _timer = Timer(const Duration(seconds: 2), () {
          if (mounted) setState(() => _copied = false);
        });
      },
      icon: Icon(_copied ? Icons.check : Icons.copy),
      label: Text(_copied ? 'Скопировано' : widget.label),
    );
  }
}
