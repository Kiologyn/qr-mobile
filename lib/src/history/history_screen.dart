import 'dart:async';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';

import '../payload/qr_payload.dart';
import '../result/qr_actions.dart';
import '../result/result_sheet.dart';
import 'history_store.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.store,
    this.actions = const QrActions(),
    this.now = DateTime.now,
  });

  final HistoryStore store;
  final QrActions actions;

  /// Текущее время: для подписей «Сегодня» и «Вчера», подменяется в тестах.
  final DateTime Function() now;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.store.load());
  }

  Future<void> _confirmClear() async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.historyClearTitle),
        content: Text(l.historyClearBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.clear),
          ),
        ],
      ),
    );
    if (ok ?? false) await widget.store.clear();
  }

  void _removed(HistoryEntry entry, int index) {
    unawaited(widget.store.remove(entry));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.historyEntryDeleted),
          action: SnackBarAction(
            label: context.l10n.undo,
            onPressed: () => unawaited(widget.store.restore(entry, index)),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final entries = widget.store.entries;
        return Scaffold(
          appBar: AppBar(
            title: Text(context.l10n.history),
            actions: [
              if (entries.isNotEmpty)
                IconButton(
                  tooltip: context.l10n.historyClearTooltip,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  onPressed: _confirmClear,
                ),
            ],
          ),
          body: entries.isEmpty
              ? const _Empty()
              : ListView.builder(
                  itemCount: entries.length,
                  itemBuilder: (context, i) {
                    final entry = entries[i];
                    return Dismissible(
                      key: ObjectKey(entry),
                      direction: DismissDirection.endToStart,
                      background: const _DeleteBackground(),
                      onDismissed: (_) => _removed(entry, i),
                      child: _EntryTile(
                        entry: entry,
                        time: _formatTime(
                          context.l10n,
                          entry.time,
                          widget.now(),
                        ),
                        onTap: () => showResultSheet(
                          context,
                          QrPayload.parse(entry.value),
                          actions: widget.actions,
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}

/// «Сегодня, 14:05», «Вчера, 09:12» или «05.12.2026, 14:05» — в формате
/// языка интерфейса.
String _formatTime(AppLocalizations l, DateTime time, DateTime now) {
  final t = time.toLocal();
  final n = now.toLocal();
  final day = DateTime(t.year, t.month, t.day);
  final today = DateTime(n.year, n.month, n.day);
  final hm = DateFormat.Hm(l.localeName).format(t);
  final days = today.difference(day).inHours ~/ 24;
  return switch (days) {
    0 => l.todayAt(hm),
    1 => l.yesterdayAt(hm),
    _ => '${DateFormat.yMd(l.localeName).format(t)}, $hm',
  };
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.time,
    required this.onTap,
  });

  final HistoryEntry entry;
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final payload = QrPayload.parse(entry.value);
    final l = context.l10n;
    final (icon, title) = payloadHeader(l, payload);
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: theme.colorScheme.primaryContainer,
        foregroundColor: theme.colorScheme.onPrimaryContainer,
        child: Icon(icon),
      ),
      title: Text(
        payloadSummary(l, payload),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text('$title · $time'),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.errorContainer,
      child: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(right: 24),
          child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history, size: 48, color: color),
            const SizedBox(height: 16),
            Text(
              context.l10n.historyEmpty,
              style: theme.textTheme.titleMedium?.copyWith(color: color),
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.historyEmptyHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
