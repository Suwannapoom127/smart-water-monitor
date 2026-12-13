import 'package:flutter_test/flutter_test.dart';
import 'package:application_smart_water_monitor/models/water_models.dart';
import 'package:application_smart_water_monitor/services/monitoring_service.dart';
import 'package:application_smart_water_monitor/services/storage_service.dart';
import 'package:application_smart_water_monitor/services/water_controller.dart';

class MemoryStorage extends StorageService {
  FarmSettings? saved;
  @override
  Future<void> save(FarmSettings s) async {
    saved = s.copy();
  }

  @override
  Future<FarmSettings> load() async => saved?.copy() ?? FarmSettings();
}

void main() {
  test('thresholds, warning edges, invalid sensors and stale precedence', () {
    ReadingStatus check(double? n, {bool ok = true, bool offline = false}) =>
        MonitoringService.evaluate(
          n,
          5.5,
          6.5,
          sensorOk: ok,
          offline: offline,
          ph: true,
        );
    expect(check(6), ReadingStatus.normal);
    expect(check(5.5), ReadingStatus.warning);
    expect(check(6.5), ReadingStatus.warning);
    expect(check(7), ReadingStatus.danger);
    expect(check(double.nan), ReadingStatus.sensorError);
    expect(check(15), ReadingStatus.sensorError);
    expect(check(null), ReadingStatus.sensorError);
    expect(check(6, ok: false), ReadingStatus.sensorError);
    expect(check(6, offline: true), ReadingStatus.offline);
  });
  test('three consecutive samples, recovery, per-condition cooldown and disabled alerts', () {
    final service = NotificationService();
    final settings = FarmSettings(cooldownSeconds: 60);
    var now = DateTime(2026, 12, 13);
    List<WaterAlert> run(Map<String, String> c) =>
        service.process(c, settings, now, simulated: true);
    final abnormal = {'phLow': 'ค่า pH ต่ำกว่าเกณฑ์'};
    expect(run(abnormal), isEmpty);
    expect(run(abnormal), isEmpty);
    expect(run({}), isEmpty);
    expect(run(abnormal), isEmpty);
    expect(run(abnormal), isEmpty);
    expect(run(abnormal), hasLength(1));
    now = now.add(const Duration(minutes: 2));
    expect(
      run(abnormal),
      isEmpty,
    ); // no repeats while same incident remains active
    run({});
    run(abnormal);
    run(abnormal);
    expect(run(abnormal), hasLength(1));
    run({});
    run(abnormal);
    run(abnormal);
    expect(run(abnormal), isEmpty);
    now = now.add(const Duration(seconds: 61));
    expect(run(abnormal), hasLength(1));
    settings.notifications = false;
    for (var i = 0; i < 4; i++) {
      expect(run({'sensor': 'ขัดข้อง'}), isEmpty);
    }
  });
  test(
    'settings validation rejects invalid ranges and persists copies',
    () async {
      final settings = FarmSettings();
      settings.phMin = 14;
      expect(settings.validate(), isNotNull);
      settings.selectFarm(FarmMode.hydroponics);
      expect(settings.validate(), isNull);
      expect(settings.phMin, 5.5);
      expect(settings.temperatureMax, 25);
      final storage = MemoryStorage();
      await storage.save(settings);
      expect((await storage.load()).toJson(), settings.toJson());
      settings.temperatureMin = double.infinity;
      expect(settings.validate(), isNotNull);
    },
  );
  test('controller joins simulation history, alerts, settings and isolated hardware', () async {
    var now = DateTime(2026, 12, 13, 12);
    final storage = MemoryStorage();
    final c = WaterController(
      FarmSettings(),
      storage,
      clock: () => now,
      timers: false,
    );
    await Future<void>.delayed(Duration.zero);
    expect(c.history, hasLength(1));
    expect(c.latest!.simulated, isTrue);
    c.scenario('low');
    c.sample();
    c.sample();
    await Future<void>.delayed(Duration.zero);
    expect(c.alerts, hasLength(1));
    expect(c.unread, 1);
    c.readAll();
    expect(c.unread, 0);
    c.scenario('sensor');
    await Future<void>.delayed(Duration.zero);
    expect(c.phStatus, ReadingStatus.sensorError);
    c.scenario('normal');
    await Future<void>.delayed(Duration.zero);
    now = now.add(const Duration(seconds: 16));
    expect(c.phStatus, ReadingStatus.offline);
    final next = c.settings.copy()..selectFarm(FarmMode.hydroponics);
    await c.saveSettings(next);
    expect(c.settings.phMin, 5.5);
    await c.saveSettings(c.settings.copy()..simulation = false);
    expect(c.latest, isNull);
    expect(c.history, isEmpty);
    expect(c.alerts, isEmpty);
    c.sample();
    expect(c.history, isEmpty);
    expect(c.offline, isTrue);
    expect((await storage.load()).simulation, isFalse);
    c.dispose();
  });
  test('timestamps and sensor fields round trip for Firebase schema', () {
    final r = WaterReading(
      ph: 7.2,
      temperature: 27.5,
      timestamp: DateTime.utc(2026, 12, 13),
      simulated: false,
    );
    final decoded = WaterReading.fromJson(r.toJson(), simulated: false);
    expect(decoded.timestamp, r.timestamp);
    expect(decoded.ph, 7.2);
    expect(decoded.phSensorOk, isTrue);
    expect(
      MonitoringService.stale(
        decoded,
        r.timestamp.add(const Duration(seconds: 16)),
      ),
      isTrue,
    );
  });
}
