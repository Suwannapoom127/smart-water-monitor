enum FarmMode { fish, hydroponics, custom }

enum ReadingStatus { normal, warning, danger, offline, sensorError }

class FarmSettings {
  String deviceName;
  String deviceId;
  FarmMode farmMode;
  double phMin, phMax, temperatureMin, temperatureMax;
  bool notifications, darkMode, simulation;
  int cooldownSeconds;
  FarmSettings({
    this.deviceName = 'Water Monitor 01',
    this.deviceId = 'water_monitor_001',
    this.farmMode = FarmMode.fish,
    this.phMin = 6.5,
    this.phMax = 8.5,
    this.temperatureMin = 25,
    this.temperatureMax = 30,
    this.notifications = true,
    this.darkMode = false,
    this.simulation = true,
    this.cooldownSeconds = 60,
  });
  String get farmLabel => switch (farmMode) {
    FarmMode.fish => 'ฟาร์มเลี้ยงปลา',
    FarmMode.hydroponics => 'ไฮโดรโปนิกส์',
    FarmMode.custom => 'กำหนดเอง',
  };
  void selectFarm(FarmMode mode) {
    farmMode = mode;
    if (mode == FarmMode.fish) {
      phMin = 6.5;
      phMax = 8.5;
      temperatureMin = 25;
      temperatureMax = 30;
    }
    if (mode == FarmMode.hydroponics) {
      phMin = 5.5;
      phMax = 6.5;
      temperatureMin = 18;
      temperatureMax = 25;
    }
  }

  String? validate() {
    if (!RegExp(r'^[A-Za-z0-9_-]{1,64}$').hasMatch(deviceId)) {
      return 'รหัสอุปกรณ์ใช้ได้เฉพาะ A-Z, a-z, 0-9, _ และ - ไม่เกิน 64 ตัว';
    }
    if (deviceName.trim().isEmpty) return 'กรุณาระบุชื่ออุปกรณ์';
    if (![
      phMin,
      phMax,
      temperatureMin,
      temperatureMax,
    ].every((v) => v.isFinite)) {
      return 'กรุณากรอกตัวเลขที่ถูกต้อง';
    }
    if (phMin < 0 || phMax > 14 || phMin >= phMax) {
      return 'ค่า pH ต้องอยู่ระหว่าง 0–14 และค่าต่ำสุดต้องน้อยกว่าค่าสูงสุด';
    }
    if (temperatureMin >= temperatureMax) {
      return 'อุณหภูมิต่ำสุดต้องน้อยกว่าค่าสูงสุด';
    }
    if (cooldownSeconds < 0 || cooldownSeconds > 86400) {
      return 'Cooldown ต้องอยู่ระหว่าง 0–86400 วินาที';
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'deviceName': deviceName,
    'deviceId': deviceId,
    'farmMode': farmMode.name,
    'phMin': phMin,
    'phMax': phMax,
    'temperatureMin': temperatureMin,
    'temperatureMax': temperatureMax,
    'notifications': notifications,
    'darkMode': darkMode,
    'simulation': simulation,
    'cooldownSeconds': cooldownSeconds,
  };
  factory FarmSettings.fromJson(Map<String, dynamic> j) => FarmSettings(
    deviceName: j['deviceName'] as String,
    deviceId: j['deviceId'] as String? ?? 'water_monitor_001',
    farmMode: FarmMode.values.byName(j['farmMode'] as String),
    phMin: (j['phMin'] as num).toDouble(),
    phMax: (j['phMax'] as num).toDouble(),
    temperatureMin: (j['temperatureMin'] as num).toDouble(),
    temperatureMax: (j['temperatureMax'] as num).toDouble(),
    notifications: j['notifications'] as bool,
    darkMode: j['darkMode'] as bool,
    simulation: j['simulation'] as bool,
    cooldownSeconds: j['cooldownSeconds'] as int,
  );
  FarmSettings copy() => FarmSettings.fromJson(toJson());
}

class WaterReading {
  final double? ph, temperature;
  final DateTime timestamp;
  final bool phSensorOk, temperatureSensorOk, simulated;
  const WaterReading({
    required this.ph,
    required this.temperature,
    required this.timestamp,
    this.phSensorOk = true,
    this.temperatureSensorOk = true,
    required this.simulated,
  });
  factory WaterReading.fromJson(
    Map<String, dynamic> j, {
    required bool simulated,
  }) => WaterReading(
    ph: (j['ph'] as num?)?.toDouble(),
    temperature: (j['temperature'] as num?)?.toDouble(),
    timestamp: DateTime.fromMillisecondsSinceEpoch(
      j['timestamp'] as int,
      isUtc: true,
    ),
    phSensorOk: j['phSensorOk'] == true,
    temperatureSensorOk: j['temperatureSensorOk'] == true,
    simulated: simulated,
  );
  Map<String, dynamic> toJson() => {
    'ph': ph,
    'temperature': temperature,
    'timestamp': timestamp.toUtc().millisecondsSinceEpoch,
    'phSensorOk': phSensorOk,
    'temperatureSensorOk': temperatureSensorOk,
  };
}

class WaterAlert {
  final String message;
  final DateTime timestamp;
  final bool simulated;
  bool read = false;
  WaterAlert(this.message, this.timestamp, {required this.simulated});
}

String formatTime(DateTime? value) {
  if (value == null) return 'ยังไม่มีข้อมูล';
  final t = value.toLocal();
  String pad(int n) => n.toString().padLeft(2, '0');
  return '${pad(t.day)}/${pad(t.month)}/${t.year} ${pad(t.hour)}:${pad(t.minute)}:${pad(t.second)}';
}
