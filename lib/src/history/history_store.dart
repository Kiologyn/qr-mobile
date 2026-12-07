import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Отсканированный код.
@immutable
class HistoryEntry {
  const HistoryEntry(this.value, this.time);

  factory HistoryEntry.fromJson(Map<String, Object?> json) => HistoryEntry(
    json['v']! as String,
    DateTime.fromMillisecondsSinceEpoch(json['t']! as int),
  );

  final String value;
  final DateTime time;

  Map<String, Object?> toJson() => {
    'v': value,
    't': time.millisecondsSinceEpoch,
  };
}

/// История сканирований: новые сверху, без повторов, хранится в JSON-файле
/// в личной папке приложения.
class HistoryStore extends ChangeNotifier {
  HistoryStore({Future<File> Function()? file, this.limit = 200})
    : _file = file ?? _defaultFile;

  static Future<File> _defaultFile() async =>
      File('${(await getApplicationSupportDirectory()).path}/history.json');

  final Future<File> Function() _file;
  final int limit;

  List<HistoryEntry> _entries = const [];
  Future<void>? _loading;

  /// После загрузки изменения применяются синхронно: Dismissible требует,
  /// чтобы удалённая строка исчезла из списка в том же кадре.
  bool _loaded = false;
  Future<void> _saving = Future.value();

  List<HistoryEntry> get entries => _entries;

  /// Читает файл один раз; повторные вызовы ждут ту же загрузку.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      final file = await _file();
      if (file.existsSync()) {
        final list = jsonDecode(await file.readAsString()) as List<Object?>;
        _entries = [
          for (final e in list)
            HistoryEntry.fromJson(e! as Map<String, Object?>),
        ];
      }
    } on Object catch (e) {
      // Повреждённый файл не должен ломать сканер: начинаем с пустой истории.
      debugPrint('История не прочитана: $e');
      _entries = const [];
    }
    _loaded = true;
    notifyListeners();
  }

  /// Добавляет код наверх; если он уже был, переносит его наверх.
  Future<void> add(String value, {DateTime? now}) async {
    if (!_loaded) await load();
    _set([
      HistoryEntry(value, now ?? DateTime.now()),
      for (final e in _entries)
        if (e.value != value) e,
    ]);
  }

  Future<void> remove(HistoryEntry entry) async {
    if (!_loaded) await load();
    _set([
      for (final e in _entries)
        if (!identical(e, entry)) e,
    ]);
  }

  /// Возвращает удалённую запись на прежнее место (кнопка «Отменить»).
  Future<void> restore(HistoryEntry entry, int index) async {
    if (!_loaded) await load();
    final list = [
      for (final e in _entries)
        if (e.value != entry.value) e,
    ];
    list.insert(index.clamp(0, list.length), entry);
    _set(list);
  }

  Future<void> clear() async {
    if (!_loaded) await load();
    _set(const []);
  }

  void _set(List<HistoryEntry> list) {
    _entries = List.unmodifiable(list.take(limit));
    notifyListeners();
    final snapshot = _entries;
    // Записи идут строго по очереди, чтобы старая не затёрла новую.
    _saving = _saving.then((_) => _write(snapshot));
  }

  Future<void> _write(List<HistoryEntry> entries) async {
    try {
      final file = await _file();
      await file.parent.create(recursive: true);
      // Через временный файл: при сбое посреди записи старая история цела.
      final json = jsonEncode([for (final e in entries) e.toJson()]);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(json, flush: true);
      await tmp.rename(file.path);
    } on Object catch (e) {
      debugPrint('История не сохранена: $e');
    }
  }

  /// Для тестов: дождаться окончания записи на диск.
  Future<void> flush() => _saving;
}
