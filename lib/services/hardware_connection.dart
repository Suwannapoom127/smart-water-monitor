import 'package:flutter/foundation.dart';

import '../repositories/water_repository.dart';

/// The app can keep running in Simulation without initializing a Firebase SDK.
abstract class HardwareConnection extends ChangeNotifier {
  bool get configured;
  bool get busy;
  bool get signedIn;
  bool get emailVerified;
  String? get email;
  String? get userId;
  String? get message;
  bool get emulator;
  bool get canRead => configured && signedIn && emailVerified;
  String get sessionKey => '$configured:$userId:$emailVerified';
  Future<void> initialize();
  Future<void> signIn(String email, String password);
  Future<void> register(String email, String password, String name) =>
      Future.error(UnsupportedError('ไม่รองรับการสมัครสมาชิก'));
  Future<void> signOut();
  Future<void> sendVerification();
  Future<void> refreshUser();
  WaterRepository createRepository(String deviceId);
  String describeError(Object error) =>
      error is FormatException ? error.message : 'เชื่อมต่ออุปกรณ์ไม่สำเร็จ';
}
