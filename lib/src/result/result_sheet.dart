import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';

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
    final l = context.l10n;
    final (icon, title) = payloadHeader(l, payload);
    final fields = _fields(l, payload);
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
                  title: Text(l.sourceText, style: theme.textTheme.labelLarge),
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
              label: context.l10n.copy,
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
                label: Text(context.l10n.share),
              ),
            ),
          ),
        ],
      ),
    ];
  }

  List<_Action> _primaryActions(BuildContext context) {
    void run(Future<Object?> Function() f) => unawaited(_guard(context, f));
    final l = context.l10n;

    return switch (payload) {
      UrlPayload(:final uri) => [
        _Action(
          Icons.open_in_browser,
          l.open,
          () => run(() => actions.openUrl(uri)),
        ),
      ],
      final AppLinkPayload link => [
        _Action(
          Icons.open_in_new,
          switch (link.app) {
            final KnownApp app when app.isBrand => l.openIn(
              knownAppTitle(l, app),
            ),
            _ => l.openInApp,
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
            l.connect,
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
            l.copyPassword,
            () => run(() => actions.copy(w.password!)),
          ),
      ],
      final ContactPayload c => [
        _Action(
          Icons.person_add_alt_1,
          l.addContact,
          () => run(() => actions.addContact(c, origin: originOf(context))),
        ),
        if (c.phones.isNotEmpty)
          _Action(
            Icons.call,
            l.call,
            () => run(() => actions.call(c.phones.first)),
          ),
        if (c.emails.isNotEmpty)
          _Action(
            Icons.mail_outline,
            l.sendEmail,
            () => run(() => actions.email(c.emails.first)),
          ),
      ],
      PhonePayload(:final number) => [
        _Action(Icons.call, l.call, () => run(() => actions.call(number))),
        _Action(
          Icons.sms_outlined,
          l.writeSms,
          () => run(() => actions.sms(number)),
        ),
      ],
      SmsPayload(:final number, :final body) => [
        _Action(
          Icons.sms_outlined,
          l.sendSms,
          () => run(() => actions.sms(number, body: body)),
        ),
      ],
      EmailPayload(:final to, :final subject, :final body) => [
        _Action(
          Icons.mail_outline,
          l.sendEmail,
          () => run(() => actions.email(to, subject: subject, body: body)),
        ),
      ],
      final GeoPayload g => [
        _Action(
          Icons.map_outlined,
          l.openMap,
          () => run(() => actions.openMap(g)),
        ),
      ],
      final EventPayload e => [
        _Action(
          Icons.event,
          l.addToCalendar,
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
    final l = context.l10n;
    final install = actions.canInstall(link);
    final web = link.webFallback;
    final choice = await showDialog<_Fallback>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.openFailedTitle),
        content: Text(switch (link.app) {
          final KnownApp app when app.isBrand => l.appNotInstalled(
            knownAppTitle(l, app),
          ),
          _ => l.noAppForLink,
        }),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l.close)),
          if (web != null)
            TextButton(
              onPressed: () => Navigator.pop(c, _Fallback.web),
              child: Text(l.openInBrowser),
            ),
          if (install)
            FilledButton(
              onPressed: () => Navigator.pop(c, _Fallback.install),
              child: Text(l.install),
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
        _toast(context, context.l10n.noAppForAction);
      }
    } on Exception {
      if (context.mounted) _toast(context, context.l10n.actionFailed);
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
            child: Text(MaterialLocalizations.of(c).okButtonLabel),
          ),
        ],
      ),
    );
  }
}

/// Название приложения на языке интерфейса.
String knownAppTitle(AppLocalizations l, KnownApp app) => switch (app.id) {
  'yandexmaps' => l.appYandexMaps,
  'yandexnavi' => l.appYandexNavi,
  'bitcoin' => l.appBitcoin,
  'ethereum' => l.appEthereum,
  'torrent' => l.appTorrent,
  'otp' => l.appOtp,
  'sip' => l.appSip,
  _ => app.title,
};

/// Иконка и название типа содержимого.
(IconData, String) payloadHeader(AppLocalizations l, QrPayload p) =>
    switch (p) {
      UrlPayload() => (Icons.link, l.typeUrl),
      AppLinkPayload(:final app) => (
        Icons.apps,
        app == null ? l.typeAppLink : knownAppTitle(l, app),
      ),
      WifiPayload() => (Icons.wifi, l.typeWifi),
      ContactPayload() => (Icons.contact_page_outlined, l.typeContact),
      PhonePayload() => (Icons.call, l.typePhone),
      SmsPayload() => (Icons.sms_outlined, l.typeSms),
      EmailPayload() => (Icons.mail_outline, l.typeEmail),
      GeoPayload() => (Icons.place_outlined, l.typeGeo),
      EventPayload() => (Icons.event, l.typeEvent),
      TextPayload() => (Icons.notes, l.typeText),
    };

/// Одна строка о содержимом: для списка истории.
String payloadSummary(AppLocalizations l, QrPayload p) {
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
      if (e.start != null) _formatDate(l, e.start!, e.allDay),
    ].join(', '),
    TextPayload(:final raw) => raw,
  };
  return s.trim().replaceAll(RegExp(r'\s+'), ' ');
}

List<(String, String)> _fields(AppLocalizations l, QrPayload p) => switch (p) {
  UrlPayload(:final uri) => [(l.fieldUrl, uri.toString())],
  final AppLinkPayload link => [(l.fieldUrl, link.readable)],
  WifiPayload(:final ssid, :final password, :final security, :final hidden) => [
    (l.fieldNetwork, ssid),
    (
      l.fieldSecurity,
      switch (security) {
        WifiSecurity.open => l.securityOpen,
        WifiSecurity.wep => 'WEP',
        WifiSecurity.wpa => 'WPA/WPA2',
        WifiSecurity.wpa3 => 'WPA3',
      },
    ),
    if (password != null) (l.fieldPassword, password),
    if (hidden) (l.fieldHidden, l.yes),
  ],
  final ContactPayload c => [
    if (c.name != null) (l.fieldName, c.name!),
    if (c.organization != null) (l.fieldOrganization, c.organization!),
    if (c.title != null) (l.fieldJobTitle, c.title!),
    for (final ph in c.phones) (l.fieldPhone, ph),
    for (final e in c.emails) (l.fieldEmail, e),
    for (final u in c.urls) (l.fieldWebsite, u),
    if (c.address != null) (l.fieldAddress, c.address!),
    if (c.note != null) (l.fieldNote, c.note!),
  ],
  PhonePayload(:final number) => [(l.fieldNumber, number)],
  SmsPayload(:final number, :final body) => [
    (l.fieldNumber, number),
    if (body != null) (l.fieldMessage, body),
  ],
  EmailPayload(:final to, :final subject, :final body) => [
    (l.fieldTo, to),
    if (subject != null) (l.fieldSubject, subject),
    if (body != null) (l.fieldMessage, body),
  ],
  GeoPayload(:final latitude, :final longitude, :final query) => [
    (l.fieldCoordinates, '$latitude, $longitude'),
    if (query != null) (l.fieldPlace, query),
  ],
  final EventPayload e => [
    if (e.summary.isNotEmpty) (l.fieldTitle, e.summary),
    if (e.start != null) (l.fieldStart, _formatDate(l, e.start!, e.allDay)),
    if (e.end != null) (l.fieldEnd, _formatDate(l, e.end!, e.allDay)),
    if (e.location != null) (l.fieldPlace, e.location!),
    if (e.description != null) (l.fieldDescription, e.description!),
  ],
  TextPayload(:final raw) => [('', raw)],
};

/// Дата (и время) в формате языка интерфейса.
String _formatDate(AppLocalizations l, DateTime d, bool allDay) {
  final format = DateFormat.yMd(l.localeName);
  return (allDay ? format : format.add_Hm()).format(d.toLocal());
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
      label: Text(_copied ? context.l10n.copied : widget.label),
    );
  }
}
