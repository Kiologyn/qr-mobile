/// Решает, когда код «захвачен»: один и тот же код должен продержаться
/// в кадре [hold]. Если код не виден дольше [lostAfter], цель сбрасывается.
class LockOnTracker {
  LockOnTracker({
    this.hold = const Duration(milliseconds: 400),
    this.lostAfter = const Duration(milliseconds: 350),
  });

  final Duration hold;
  final Duration lostAfter;

  String? _target;
  DateTime? _since;
  DateTime? _lastSeen;

  String? get target => _target;

  /// Вызывается на каждое распознавание. Возвращает `true`, когда код захвачен.
  bool onDetected(String value, DateTime now) {
    if (value != _target) {
      _target = value;
      _since = now;
    }
    _lastSeen = now;
    return now.difference(_since!) >= hold;
  }

  /// Вызывается периодически. Возвращает `true`, если цель только что потеряна.
  bool checkLost(DateTime now) {
    final last = _lastSeen;
    if (_target == null || last == null) return false;
    if (now.difference(last) > lostAfter) {
      reset();
      return true;
    }
    return false;
  }

  void reset() {
    _target = null;
    _since = null;
    _lastSeen = null;
  }
}
