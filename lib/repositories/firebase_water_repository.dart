import 'dart:async';

import '../models/water_models.dart';
import 'water_repository.dart';
import 'realtime_data_source.dart';

class FirebaseReadingCodec {
  static WaterReading decode(Object? value) {
    if (value is! Map) throw const FormatException('ไม่พบข้อมูลการตรวจวัด');
    final timestamp = value['timestamp'];
    if (timestamp is! num ||
        !timestamp.isFinite ||
        timestamp <= 0 ||
        timestamp != timestamp.truncateToDouble()) {
      throw const FormatException('เวลาในข้อมูล Firebase ไม่ถูกต้อง');
    }
    DateTime time;
    try {
      time = DateTime.fromMillisecondsSinceEpoch(
        timestamp.toInt(),
        isUtc: true,
      );
    } on Object {
      throw const FormatException('เวลาในข้อมูล Firebase ไม่ถูกต้อง');
    }
    double? number(Object? raw) =>
        raw is num && raw.isFinite ? raw.toDouble() : null;
    final ph = number(value['ph']);
    final temperature = number(value['temperature']);
    final phOk =
        value['phSensorOk'] == true && ph != null && ph >= 0 && ph <= 14;
    final temperatureOk =
        value['temperatureSensorOk'] == true && temperature != null;
    return WaterReading(
      ph: phOk ? ph : null,
      temperature: temperatureOk ? temperature : null,
      timestamp: time,
      phSensorOk: phOk,
      temperatureSensorOk: temperatureOk,
      simulated: false,
    );
  }
}

class FirebaseWaterRepository implements WaterRepository {
  final RealtimeDataSource source;
  final String deviceId;
  final _output = StreamController<WaterReading>.broadcast();
  StreamSubscription<Object?>? _latest;
  StreamSubscription<bool>? _connection;
  Object? _cached;
  bool _connected = false, _disposed = false;
  int? _publishedTimestamp;
  FirebaseWaterRepository(this.source, this.deviceId) {
    if (!RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(deviceId)) {
      throw ArgumentError('รหัสอุปกรณ์ไม่ถูกต้อง');
    }
    _connection = source.connected.listen((connected) {
      _connected = connected;
      if (!connected) {
        _publishedTimestamp = null;
        _error(StateError('ขาดการเชื่อมต่อ Firebase'));
      } else {
        _publish();
      }
    }, onError: _error);
    _latest = source.latest(deviceId).listen((value) {
      _cached = value;
      if (value == null && _connected) {
        _error(StateError('ยังไม่มีข้อมูลล่าสุดของอุปกรณ์นี้'));
      } else {
        _publish();
      }
    }, onError: _error);
  }
  void _error(Object error) {
    if (!_disposed) _output.addError(error);
  }

  void _publish() {
    if (_disposed || !_connected || _cached == null) return;
    try {
      final reading = FirebaseReadingCodec.decode(_cached);
      final timestamp = reading.timestamp.millisecondsSinceEpoch;
      if (timestamp == _publishedTimestamp) return;
      _publishedTimestamp = timestamp;
      _output.add(reading);
    } on Object catch (error) {
      _error(error);
    }
  }

  @override
  Stream<WaterReading> get readings => _output.stream;
  @override
  Future<List<WaterReading>> history(DateTime since) async {
    final raw = await source.history(deviceId, since);
    final unique = <int, WaterReading>{};
    for (final value in raw) {
      // Invalid sensor values remain flagged records; malformed timestamps cannot be charted.
      try {
        final r = FirebaseReadingCodec.decode(value);
        if (!r.timestamp.isBefore(since)) {
          unique[r.timestamp.millisecondsSinceEpoch] = r;
        }
      } on FormatException {
        continue;
      }
    }
    return unique.values.toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _latest?.cancel();
    await _connection?.cancel();
    await _output.close();
  }
}
