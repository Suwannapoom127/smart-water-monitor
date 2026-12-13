import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/water_models.dart';
import '../repositories/water_repository.dart';
import 'monitoring_service.dart';
import 'storage_service.dart';
import 'hardware_connection.dart';

class WaterController extends ChangeNotifier {
  FarmSettings settings;
  final StorageService storage;
  final HardwareConnection? hardware;
  String? hardwareError, historyError;
  bool historyLoading = false, _disposed = false;
  int _sourceGeneration = 0;
  String? _hardwareSession;
  String get hardwareStatus {
    if (hardwareError != null) return hardwareError!;
    final connection = hardware;
    if (connection == null || !connection.configured) {
      return connection?.message ?? 'ยังไม่ได้ตั้งค่า Firebase';
    }
    if (!connection.signedIn) return 'กรุณาลงชื่อเข้าใช้ Firebase';
    if (!connection.emailVerified) {
      return 'กรุณายืนยันอีเมลก่อนอ่านข้อมูลอุปกรณ์';
    }
    return connection.emulator
        ? 'Firebase Emulator • ข้อมูลทดสอบในเครื่อง'
        : 'Firebase • อุปกรณ์ ${settings.deviceId}';
  }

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
  bool get offline =>
      disconnected ||
      (!settings.simulation &&
          (hardware?.canRead != true || hardwareError != null)) ||
      MonitoringService.stale(latest, clock());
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
    this.hardware,
    DateTime Function()? clock,
    bool timers = true,
  }) : clock = clock ?? DateTime.now {
    _hardwareSession = hardware?.sessionKey;
    hardware?.addListener(_hardwareChanged);
    _connect();
    if (timers) {
      _heartbeat = Timer.periodic(const Duration(seconds: 1), (_) {
        if (offline && (settings.simulation || hardware?.canRead == true)) {
          _evaluate();
        }
        notifyListeners();
      });
    }
  }
  void _hardwareChanged() {
    if (_disposed) return;
    final next = hardware?.sessionKey;
    if (next != _hardwareSession) {
      _hardwareSession = next;
      if (!settings.simulation) _replaceSource();
    }
    notifyListeners();
  }

  void _connect() {
    final generation = ++_sourceGeneration;
    repository = settings.simulation
        ? MockWaterRepository()
        : hardware?.canRead == true
        ? hardware!.createRepository(settings.deviceId)
        : UnconnectedHardwareRepository();
    _subscription = repository.readings.listen(
      (reading) {
        if (!_disposed && generation == _sourceGeneration) accept(reading);
      },
      onError: (Object error) {
        if (_disposed || generation != _sourceGeneration) return;
        hardwareError =
            hardware?.describeError(error) ?? 'อ่านข้อมูลอุปกรณ์ไม่สำเร็จ';
        notifyListeners();
      },
    );
    if (settings.simulation) {
      sample();
    } else if (hardware?.canRead == true) {
      unawaited(reloadHardwareHistory());
    }
  }

  Future<void> reloadHardwareHistory() async {
    if (settings.simulation || hardware?.canRead != true || _disposed) return;
    final generation = _sourceGeneration;
    historyLoading = true;
    historyError = null;
    try {
      final rows = await repository
          .history(clock().subtract(const Duration(days: 30)))
          .timeout(const Duration(seconds: 15));
      if (_disposed || generation != _sourceGeneration) return;
      _mergeHistory(
        rows
            .where((r) => !r.simulated && !r.timestamp.isAfter(clock()))
            .toList(),
      );
    } on Object catch (error) {
      if (!_disposed && generation == _sourceGeneration) {
        historyError = hardware?.describeError(error) ?? 'โหลดประวัติไม่สำเร็จ';
      }
    } finally {
      if (!_disposed && generation == _sourceGeneration) {
        historyLoading = false;
        notifyListeners();
      }
    }
  }

  void _mergeHistory(List<WaterReading> rows) {
    final unique = <int, WaterReading>{
      for (final r in _history) r.timestamp.millisecondsSinceEpoch: r,
    };
    for (final r in rows) {
      unique.putIfAbsent(r.timestamp.millisecondsSinceEpoch, () => r);
    }
    final sorted = unique.values.toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    _history
      ..clear()
      ..addAll(
        sorted.length > 10000 ? sorted.sublist(sorted.length - 10000) : sorted,
      );
  }

  Future<void> _release(
    WaterRepository oldRepository,
    StreamSubscription<WaterReading>? oldSubscription,
  ) async {
    try {
      await oldSubscription?.cancel();
      await oldRepository.dispose();
    } on Object {
      /* Old source is already invalidated. */
    }
  }

  void _replaceSource() {
    _sourceGeneration++;
    _auto?.cancel();
    _auto = null;
    unawaited(_release(repository, _subscription));
    latest = null;
    _history.clear();
    _alerts.clear();
    notificationService.reset();
    disconnected = false;
    sensorFault = false;
    hardwareError = null;
    historyError = null;
    historyLoading = false;
    _connect();
  }

  void retryHardware() {
    if (_disposed || settings.simulation) return;
    _replaceSource();
    notifyListeners();
  }

  void accept(WaterReading reading) {
    if (_disposed || reading.simulated != settings.simulation) return;
    if (!reading.simulated &&
        latest != null &&
        !reading.timestamp.isAfter(latest!.timestamp)) {
      if (reading.timestamp == latest!.timestamp) {
        hardwareError = null;
        notifyListeners();
      }
      return;
    }
    hardwareError = null;
    latest = reading;
    if (reading.simulated) {
      _history.add(reading);
    } else {
      _mergeHistory([reading]);
    }
    if (_history.length > 10000) _history.removeAt(0);
    _evaluate();
    notifyListeners();
  }

  void _evaluate() {
    if (!settings.simulation && hardware?.canRead != true) {
      return;
    }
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
      simulationTemperature = (settings.temperatureMax + 5).clamp(0, 60);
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
    final snapshot = next.copy();
    final error = snapshot.validate();
    if (error != null) throw ArgumentError(error);
    await storage.save(snapshot);
    if (_disposed) return;
    final changeSource =
        settings.simulation != snapshot.simulation ||
        settings.deviceId != snapshot.deviceId;
    final thresholdsChanged =
        settings.phMin != snapshot.phMin ||
        settings.phMax != snapshot.phMax ||
        settings.temperatureMin != snapshot.temperatureMin ||
        settings.temperatureMax != snapshot.temperatureMax;
    settings = snapshot;
    if (changeSource) {
      _replaceSource();
    } else if (thresholdsChanged) {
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
    _disposed = true;
    _sourceGeneration++;
    hardware?.removeListener(_hardwareChanged);
    _auto?.cancel();
    _heartbeat?.cancel();
    unawaited(_release(repository, _subscription));
    super.dispose();
  }
}
