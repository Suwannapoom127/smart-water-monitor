import '../models/water_models.dart';

class MonitoringService {
  static const staleAfter = Duration(seconds: 15);
  static bool stale(WaterReading? r, DateTime now) =>
      r == null ||
      now.difference(r.timestamp) > staleAfter ||
      r.timestamp.isAfter(now.add(const Duration(seconds: 5)));
  static ReadingStatus evaluate(
    double? value,
    double min,
    double max, {
    required bool sensorOk,
    required bool offline,
    bool ph = false,
  }) {
    if (offline) return ReadingStatus.offline;
    if (!sensorOk ||
        value == null ||
        !value.isFinite ||
        (ph && (value < 0 || value > 14))) {
      return ReadingStatus.sensorError;
    }
    if (value < min || value > max) return ReadingStatus.danger;
    final margin = (max - min) * .1;
    if (value <= min + margin || value >= max - margin) {
      return ReadingStatus.warning;
    }
    return ReadingStatus.normal;
  }

  static String label(ReadingStatus s) => switch (s) {
    ReadingStatus.normal => 'อยู่ในช่วงที่กำหนด',
    ReadingStatus.warning => 'ควรเฝ้าระวัง',
    ReadingStatus.danger => 'ค่าผิดปกติ',
    ReadingStatus.offline => 'Offline • ข้อมูลไม่เป็นปัจจุบัน',
    ReadingStatus.sensorError => 'ไม่สามารถอ่านค่าเซนเซอร์ได้',
  };
}

class NotificationService {
  final Map<String, int> _counts = {};
  final Set<String> _active = {};
  final Map<String, DateTime> _last = {};
  void reset() {
    _counts.clear();
    _active.clear();
    _last.clear();
  }

  void reconfigure() {
    // Restart confirmation for new conditions without reopening active incidents.
    _counts.clear();
  }

  /// Called once per NEW sample (or offline heartbeat), never by UI builds.
  List<WaterAlert> process(
    Map<String, String> conditions,
    FarmSettings settings,
    DateTime now, {
    required bool simulated,
  }) {
    for (final key in {..._counts.keys, ..._active}.toList()) {
      if (!conditions.containsKey(key)) {
        _counts.remove(key);
        _active.remove(key);
      }
    }
    final alerts = <WaterAlert>[];
    for (final entry in conditions.entries) {
      _counts[entry.key] = (_counts[entry.key] ?? 0) + 1;
      final last = _last[entry.key];
      if (settings.notifications &&
          _counts[entry.key]! >= 3 &&
          !_active.contains(entry.key) &&
          (last == null ||
              now.difference(last).inSeconds >= settings.cooldownSeconds)) {
        alerts.add(WaterAlert(entry.value, now, simulated: simulated));
        _active.add(entry.key);
        _last[entry.key] = now;
      }
    }
    return alerts;
  }
}
