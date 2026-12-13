import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/water_models.dart';
import '../repositories/water_repository.dart';
import 'monitoring_service.dart';
import 'storage_service.dart';

class WaterController extends ChangeNotifier {
  FarmSettings settings;
  final StorageService storage;
  final DateTime Function() clock;
  late WaterRepository repository;
  StreamSubscription<WaterReading>? _subscription;
  Timer? _auto, _heartbeat;
  final NotificationService notificationService = NotificationService();
  final List<WaterReading> _history = [];
  final List<WaterAlert> _alerts = [];
  List<WaterReading> get history => List.unmodifiable(_history);
  List<WaterAlert> get alerts => List.unmodifiable(_alerts);
  WaterReading? latest;
  bool disconnected = false;
  bool sensorFault = false;
  double simulationPh = 7.2, simulationTemperature = 27.5;
  bool get running => _auto != null;
  bool get offline => disconnected || MonitoringService.stale(latest, clock());
  int get unread => _alerts.where((a) => !a.read).length;
  ReadingStatus get phStatus => MonitoringService.evaluate(
    latest?.ph,
    settings.phMin,
    settings.phMax,
    sensorOk: latest?.phSensorOk ?? false,
    offline: offline,
    ph: true,
  );
  ReadingStatus get temperatureStatus => MonitoringService.evaluate(
    latest?.temperature,
    settings.temperatureMin,
    settings.temperatureMax,
    sensorOk: latest?.temperatureSensorOk ?? false,
    offline: offline,
  );
  WaterController(
    this.settings,
    this.storage, {
    DateTime Function()? clock,
    bool timers = true,
  }) : clock = clock ?? DateTime.now {
    _connect();
    if (timers) {
      _heartbeat = Timer.periodic(const Duration(seconds: 1), (_) {
        if (offline) _evaluate();
        notifyListeners();
      });
    }
  }
  void _connect() {
    repository = settings.simulation
        ? MockWaterRepository()
        : UnconnectedHardwareRepository();
    _subscription = repository.readings.listen(accept);
    if (settings.simulation) sample();
  }

  void accept(WaterReading reading) {
    if (reading.simulated != settings.simulation) return;
    latest = reading;
    _history.add(reading);
    if (_history.length > 10000) _history.removeAt(0);
    _evaluate();
    notifyListeners();
  }

  void _evaluate() {
    final conditions = <String, String>{};
    if (offline) {
      conditions['offline'] = 'อุปกรณ์ออฟไลน์ • ไม่ได้รับข้อมูลล่าสุด';
    } else {
      if (phStatus == ReadingStatus.sensorError) {
        conditions['phSensor'] = 'เซนเซอร์ pH ขัดข้อง';
      } else if (phStatus == ReadingStatus.danger) {
        final low = latest!.ph! < settings.phMin;
        conditions[low ? 'phLow' : 'phHigh'] = low
            ? 'ค่า pH ต่ำกว่าเกณฑ์'
            : 'ค่า pH สูงกว่าเกณฑ์';
      }
      if (temperatureStatus == ReadingStatus.sensorError) {
        conditions['temperatureSensor'] = 'เซนเซอร์อุณหภูมิขัดข้อง';
      } else if (temperatureStatus == ReadingStatus.danger) {
        final low = latest!.temperature! < settings.temperatureMin;
        conditions[low ? 'temperatureLow' : 'temperatureHigh'] = low
            ? 'อุณหภูมิต่ำกว่าเกณฑ์'
            : 'อุณหภูมิสูงกว่าเกณฑ์';
      }
    }
    _alerts.insertAll(
      0,
      notificationService.process(
        conditions,
        settings,
        clock(),
        simulated: settings.simulation,
      ),
    );
    if (_alerts.length > 1000) _alerts.removeRange(1000, _alerts.length);
  }

  void sample() {
    if (!settings.simulation || disconnected) return;
    (repository as MockWaterRepository).emit(
      WaterReading(
        ph: sensorFault ? null : simulationPh,
        temperature: sensorFault ? null : simulationTemperature,
        timestamp: clock(),
        phSensorOk: !sensorFault,
        temperatureSensorOk: !sensorFault,
        simulated: true,
      ),
    );
  }

  void start() {
    if (!settings.simulation || running) return;
    sample();
    _auto = Timer.periodic(const Duration(seconds: 2), (_) => sample());
    notifyListeners();
  }

  void stop() {
    _auto?.cancel();
    _auto = null;
    notifyListeners();
  }

  void setValues({double? ph, double? temperature}) {
    if (!settings.simulation) return;
    simulationPh = (ph ?? simulationPh).clamp(0, 14);
    simulationTemperature = (temperature ?? simulationTemperature).clamp(0, 60);
    sample();
    notifyListeners();
  }

  void scenario(String kind) {
    if (!settings.simulation) return;
    disconnected = kind == 'offline';
    sensorFault = kind == 'sensor';
    if (kind == 'low') simulationPh = max(0, settings.phMin - 1);
    if (kind == 'high') simulationPh = min(14, settings.phMax + 1);
    if (kind == 'temperature') {
      simulationTemperature = min(60, settings.temperatureMax + 5);
    }
    if (kind == 'normal') {
      simulationPh = (settings.phMin + settings.phMax) / 2;
      simulationTemperature =
          ((settings.temperatureMin + settings.temperatureMax) / 2).clamp(
            0,
            60,
          );
    }
    if (disconnected) {
      _evaluate();
    } else {
      sample();
    }
    notifyListeners();
  }

  Future<void> saveSettings(FarmSettings next) async {
    final error = next.validate();
    if (error != null) throw ArgumentError(error);
    await storage.save(next);
    final changeSource = settings.simulation != next.simulation;
    final thresholdsChanged =
        settings.phMin != next.phMin ||
        settings.phMax != next.phMax ||
        settings.temperatureMin != next.temperatureMin ||
        settings.temperatureMax != next.temperatureMax;
    settings = next.copy();
    if (changeSource) {
      stop();
      await _subscription?.cancel();
      await repository.dispose();
      latest = null;
      _history.clear();
      _alerts.clear();
      notificationService.reset();
      disconnected = false;
      sensorFault = false;
      _connect();
    } else if (thresholdsChanged) {
      // Reassess immediately; new alerts still require three fresh samples.
      notificationService.reconfigure();
    }
    notifyListeners();
  }

  void readAlert(WaterAlert alert) {
    alert.read = true;
    notifyListeners();
  }

  void readAll() {
    for (final a in _alerts) {
      a.read = true;
    }
    notifyListeners();
  }

  void clearAlerts() {
    _alerts.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _auto?.cancel();
    _heartbeat?.cancel();
    _subscription?.cancel();
    repository.dispose();
    super.dispose();
  }
}
