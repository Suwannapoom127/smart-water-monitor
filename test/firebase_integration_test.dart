import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:application_smart_water_monitor/models/water_models.dart';
import 'package:application_smart_water_monitor/repositories/firebase_water_repository.dart';
import 'package:application_smart_water_monitor/repositories/realtime_data_source.dart';
import 'package:application_smart_water_monitor/repositories/water_repository.dart';
import 'package:application_smart_water_monitor/services/hardware_connection.dart';
import 'package:application_smart_water_monitor/services/water_controller.dart';

import 'monitoring_test.dart' show MemoryStorage;

class Source implements RealtimeDataSource {
  final values = StreamController<Object?>.broadcast(sync: true);
  final online = StreamController<bool>.broadcast(sync: true);
  List<Object?> rows = [];
  @override
  Stream<bool> get connected => online.stream;
  @override
  Stream<Object?> latest(String deviceId) => values.stream;
  @override
  Future<List<Object?>> history(String deviceId, DateTime since) async => rows;
  Future<void> close() async {
    await values.close();
    await online.close();
  }
}

class Repo implements WaterRepository {
  final values = StreamController<WaterReading>.broadcast(sync: true);
  final backfill = Completer<List<WaterReading>>();
  @override
  Stream<WaterReading> get readings => values.stream;
  @override
  Future<List<WaterReading>> history(DateTime since) => backfill.future;
  @override
  Future<void> dispose() => values.close();
}

class Connection extends HardwareConnection {
  bool verified = true;
  String? uid = 'owner';
  final repos = <Repo>[];
  @override
  bool get configured => true;
  @override
  bool get busy => false;
  @override
  bool get signedIn => uid != null;
  @override
  bool get emailVerified => verified;
  @override
  String? get email => 'owner@example.test';
  @override
  String? get userId => uid;
  @override
  String? get message => null;
  @override
  bool get emulator => true;
  @override
  Future<void> initialize() async {}
  @override
  Future<void> signIn(String email, String password) async {
    uid = 'owner';
    notifyListeners();
  }

  @override
  Future<void> signOut() async {
    uid = null;
    notifyListeners();
  }

  @override
  Future<void> sendVerification() async {}
  @override
  Future<void> refreshUser() async {
    verified = true;
    notifyListeners();
  }

  @override
  WaterRepository createRepository(String deviceId) {
    final r = Repo();
    repos.add(r);
    return r;
  }
}

Map<String, Object?> data(int timestamp, {double ph = 7.2}) => {
  'timestamp': timestamp,
  'ph': ph,
  'temperature': 27,
  'phSensorOk': true,
  'temperatureSensorOk': true,
};
WaterReading reading(DateTime time, {double ph = 7.2}) =>
    FirebaseReadingCodec.decode(data(time.millisecondsSinceEpoch, ph: ph));
Future<void> tick() => Future<void>.delayed(Duration.zero);
void main() {
  test('codec rejects malformed timestamps and marks invalid sensors', () {
    for (final raw in [
      null,
      {},
      data(0),
      {...data(1), 'timestamp': double.nan},
      {...data(1), 'timestamp': 1.5},
    ]) {
      expect(() => FirebaseReadingCodec.decode(raw), throwsFormatException);
    }
    final invalid = FirebaseReadingCodec.decode({
      ...data(1, ph: 15),
      'temperature': double.infinity,
    });
    expect(invalid.ph, isNull);
    expect(invalid.phSensorOk, isFalse);
    expect(invalid.temperature, isNull);
    expect(invalid.temperatureSensorOk, isFalse);
    final valid = FirebaseReadingCodec.decode(data(1));
    expect(valid.simulated, isFalse);
    expect(valid.ph, 7.2);
  });
  test('transport waits for connection, deduplicates and recovers after disconnect', () async {
    final source = Source();
    final repo = FirebaseWaterRepository(source, 'device_1');
    final rows = <WaterReading>[];
    final errors = <Object>[];
    final sub = repo.readings.listen(rows.add, onError: errors.add);
    source.values.add(data(1000));
    await tick();
    expect(rows, isEmpty);
    source.online.add(true);
    await tick();
    expect(rows, hasLength(1));
    source.values.add(data(1000));
    await tick();
    expect(rows, hasLength(1));
    source.online.add(false);
    source.values.add(data(2000));
    await tick();
    expect(errors, hasLength(1));
    expect(rows, hasLength(1));
    source.online.add(true);
    await tick();
    expect(rows.last.timestamp.millisecondsSinceEpoch, 2000);
    source.values.add(null);
    await tick();
    expect(errors, hasLength(2));
    await sub.cancel();
    await repo.dispose();
    await source.close();
  });
  test(
    'history removes malformed timestamps, sorts and deduplicates',
    () async {
      final source = Source()
        ..rows = [data(3000), data(1000), null, data(2000, ph: 15), data(3000)];
      final repo = FirebaseWaterRepository(source, 'device_1');
      final rows = await repo.history(
        DateTime.fromMillisecondsSinceEpoch(2000, isUtc: true),
      );
      expect(rows.map((r) => r.timestamp.millisecondsSinceEpoch), [2000, 3000]);
      expect(rows.first.phSensorOk, isFalse);
      await repo.dispose();
      await source.close();
    },
  );
  test('hardware backfill produces no historical alerts and logout invalidates in-flight work', () async {
    final connection = Connection();
    final now = DateTime.utc(2026, 12, 13);
    final c = WaterController(
      FarmSettings(simulation: false),
      MemoryStorage(),
      hardware: connection,
      clock: () => now,
      timers: false,
    );
    final repo = connection.repos.single;
    repo.values.add(reading(now));
    repo.backfill.complete(
      List.generate(
        3,
        (i) => reading(now.subtract(Duration(seconds: i + 1)), ph: 4),
      ),
    );
    await tick();
    expect(c.history, hasLength(4));
    expect(c.alerts, isEmpty);
    expect(c.offline, isFalse);
    await connection.signOut();
    expect(c.latest, isNull);
    expect(c.history, isEmpty);
    expect(c.alerts, isEmpty);
    expect(c.offline, isTrue);
    await connection.signIn('', '');
    final next = connection.repos.last;
    await connection.signOut();
    next.backfill.complete([reading(now)]);
    await tick();
    expect(c.history, isEmpty);
    expect(c.latest, isNull);
    c.dispose();
    connection.dispose();
    await tick();
  });
  test('hardware errors force offline; fresh data recovers; simulated input ignored', () async {
    final connection = Connection();
    var now = DateTime.utc(2026, 12, 13);
    final c = WaterController(
      FarmSettings(simulation: false),
      MemoryStorage(),
      hardware: connection,
      clock: () => now,
      timers: false,
    );
    final repo = connection.repos.single;
    repo.backfill.complete([]);
    await tick();
    repo.values.add(reading(now));
    expect(c.offline, isFalse);
    repo.values.addError(StateError('offline'));
    expect(c.offline, isTrue);
    now = now.add(const Duration(seconds: 1));
    repo.values.add(reading(now));
    expect(c.offline, isFalse);
    c.accept(
      WaterReading(
        ph: 4,
        temperature: 28,
        timestamp: now.add(const Duration(seconds: 1)),
        simulated: true,
      ),
    );
    expect(c.latest!.ph, 7.2);
    c.dispose();
    connection.dispose();
    await tick();
  });
  test('simulation survives authentication changes and switching clears all sources', () async {
    final connection = Connection();
    final c = WaterController(
      FarmSettings(),
      MemoryStorage(),
      hardware: connection,
      timers: false,
    );
    await tick();
    final initial = c.latest;
    await connection.signOut();
    expect(c.latest, same(initial));
    final settings = FarmSettings.fromJson(c.settings.toJson())
      ..simulation = false;
    await c.saveSettings(settings);
    expect(c.latest, isNull);
    expect(c.history, isEmpty);
    expect(c.offline, isTrue);
    await c.saveSettings(FarmSettings());
    await tick();
    expect(c.latest!.simulated, isTrue);
    c.dispose();
    connection.dispose();
    await tick();
  });
  test('legacy settings acquire a valid device ID; invalid IDs rejected', () {
    final json = FarmSettings().toJson()..remove('deviceId');
    expect(FarmSettings.fromJson(json).deviceId, 'water_monitor_001');
    expect((FarmSettings()..deviceId = '../bad').validate(), isNotNull);
  });
}
