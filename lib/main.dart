import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'models/water_models.dart';
import 'services/storage_service.dart';
import 'services/water_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = StorageService();
  FarmSettings settings;
  String? warning;
  try {
    settings = await storage.load();
  } on Object {
    settings = FarmSettings();
    warning = 'อ่านการตั้งค่าไม่ได้ ใช้ค่าเริ่มต้นชั่วคราว';
  }
  runApp(
    WaterApp(
      controller: WaterController(settings, storage),
      startupWarning: warning,
    ),
  );
}
