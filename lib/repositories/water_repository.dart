import 'dart:async';

import '../models/water_models.dart';

/// Firebase can implement this interface without changing the screens.
abstract class WaterRepository {
  Stream<WaterReading> get readings;
  Future<List<WaterReading>> history(DateTime since);
  Future<void> dispose();
}

class MockWaterRepository implements WaterRepository {
  final _stream = StreamController<WaterReading>.broadcast();
  final List<WaterReading> _history = [];
  void emit(WaterReading reading) {
    if (!reading.simulated) {
      throw ArgumentError('Mock accepts simulated data only');
    }
    _history.add(reading);
    if (_history.length > 10000) _history.removeAt(0);
    _stream.add(reading);
  }

  @override
  Stream<WaterReading> get readings => _stream.stream;
  @override
  Future<List<WaterReading>> history(DateTime since) async =>
      _history.where((r) => !r.timestamp.isBefore(since)).toList();
  @override
  Future<void> dispose() => _stream.close();
}

/// Empty source while Firebase configuration or an authenticated session is unavailable.
class UnconnectedHardwareRepository implements WaterRepository {
  @override
  Stream<WaterReading> get readings => const Stream.empty();
  @override
  Future<List<WaterReading>> history(DateTime since) async => [];
  @override
  Future<void> dispose() async {}
}
