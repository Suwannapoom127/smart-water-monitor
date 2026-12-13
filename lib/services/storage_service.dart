import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/water_models.dart';

class StorageService {
  late final SharedPreferencesAsync preferences = SharedPreferencesAsync();
  Future<FarmSettings> load() async {
    final raw = await preferences.getString('water_settings_v1');
    if (raw == null) return FarmSettings();
    try {
      final settings = FarmSettings.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      return settings.validate() == null ? settings : FarmSettings();
    } on Object {
      return FarmSettings();
    }
  }

  Future<void> save(FarmSettings settings) =>
      preferences.setString('water_settings_v1', jsonEncode(settings.toJson()));
}
