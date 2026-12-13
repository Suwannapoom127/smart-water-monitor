import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/water_models.dart';

class StorageService {
  final SharedPreferencesAsync? _injectedPreferences;
  StorageService({SharedPreferencesAsync? preferences})
    : _injectedPreferences = preferences;
  late final SharedPreferencesAsync preferences =
      _injectedPreferences ?? SharedPreferencesAsync();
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
