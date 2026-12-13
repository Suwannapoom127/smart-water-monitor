import 'dart:async';

import 'package:flutter/foundation.dart'
    show LicenseRegistry, LicenseEntryWithLineBreaks;
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'models/water_models.dart';
import 'services/storage_service.dart';
import 'services/firebase_connection.dart';
import 'services/water_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Noto Sans Thai'], license);
  });
  final storage = StorageService();
  FarmSettings settings;
  String? warning;
  try {
    settings = await storage.load();
  } on Object {
    settings = FarmSettings();
    warning = 'อ่านการตั้งค่าไม่ได้ ใช้ค่าเริ่มต้นชั่วคราว';
  }
  final hardware = FirebaseConnection();
  runApp(
    WaterApp(
      controller: WaterController(settings, storage, hardware: hardware),
      startupWarning: warning,
    ),
  );
  unawaited(hardware.initialize());
}
