import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:application_smart_water_monitor/models/water_models.dart';
import 'package:application_smart_water_monitor/services/monitoring_service.dart';
import 'package:application_smart_water_monitor/services/storage_service.dart';

class FakePreferences extends Fake implements SharedPreferencesAsync {
  final Map<String, String> data = {};
  @override
  Future<String?> getString(String key) async => data[key];
  @override
  Future<void> setString(String key, String value) async {
    data[key] = value;
  }
}

void main() {
  test('threshold edits do not resend an unresolved incident', () {
    final service = NotificationService();
    final settings = FarmSettings(cooldownSeconds: 0);
    final now = DateTime(2026, 12, 13);
    List<WaterAlert> run(Map<String, String> c) =>
        service.process(c, settings, now, simulated: true);
    const conditions = {'phLow': 'ค่า pH ต่ำกว่าเกณฑ์'};
    run(conditions);
    run(conditions);
    expect(run(conditions), hasLength(1));
    service.reconfigure();
    for (var i = 0; i < 5; i++) {
      expect(run(conditions), isEmpty);
    }
    run({});
    expect(run(conditions), isEmpty);
    expect(run(conditions), isEmpty);
    expect(run(conditions), hasLength(1));
  });
  test('new thresholds still require three fresh samples', () {
    final service = NotificationService();
    final settings = FarmSettings(cooldownSeconds: 0);
    List<WaterAlert> run() => service.process(
      {'phLow': 'ต่ำ'},
      settings,
      DateTime(2026),
      simulated: true,
    );
    run();
    run();
    service.reconfigure();
    expect(run(), isEmpty);
    expect(run(), isEmpty);
    expect(run(), hasLength(1));
  });
  test('production settings JSON survives a new StorageService and rejects corruption', () async {
    final preferences = FakePreferences();
    final settings = FarmSettings(
      deviceName: 'ฟาร์มทดสอบ',
      darkMode: true,
      simulation: false,
      cooldownSeconds: 123,
    )..selectFarm(FarmMode.hydroponics);
    await StorageService(preferences: preferences).save(settings);
    final reloaded = await StorageService(preferences: preferences).load();
    expect(reloaded.toJson(), settings.toJson());
    preferences.data['water_settings_v1'] = '{broken json';
    expect(
      (await StorageService(preferences: preferences).load()).toJson(),
      FarmSettings().toJson(),
    );
    preferences.data['water_settings_v1'] = '[]';
    expect(
      (await StorageService(preferences: preferences).load()).toJson(),
      FarmSettings().toJson(),
    );
  });
}
