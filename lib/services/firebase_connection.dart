import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import '../repositories/firebase_water_repository.dart';
import '../repositories/realtime_data_source.dart';
import '../repositories/water_repository.dart';
import 'hardware_connection.dart';

class FirebaseConnection extends HardwareConnection {
  FirebaseAuth? _auth;
  FirebaseDatabase? _database;
  StreamSubscription<User?>? _authSubscription;
  User? _user;
  bool _configured = false, _busy = false, _disposed = false;
  String? _message;
  Future<void>? _initializing;
  @override
  bool get emulator => const bool.fromEnvironment('FIREBASE_EMULATORS');
  @override
  bool get configured => _configured;
  @override
  bool get busy => _busy;
  @override
  bool get signedIn => _user != null;
  @override
  bool get emailVerified => _user?.emailVerified ?? false;
  @override
  String? get email => _user?.email;
  @override
  String? get userId => _user?.uid;
  @override
  String? get message => _message;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  Future<void> initialize() => _initializing ??= _initialize();
  Future<void> _initialize() async {
    _busy = true;
    _notify();
    try {
      if (emulator && kReleaseMode) {
        throw UnsupportedError('Firebase Emulator ใช้ได้เฉพาะ debug build');
      }
      if (!kIsWeb &&
          defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS &&
          defaultTargetPlatform != TargetPlatform.macOS) {
        throw UnsupportedError(
          'Phase 3 รองรับ Firebase บน Android และ Web เป็นหลัก',
        );
      }
      final options = emulator
          ? const FirebaseOptions(
              apiKey: 'demo-api-key',
              appId: '1:1234567890:web:0000000000000000000000',
              messagingSenderId: '1234567890',
              projectId: 'demo-smart-water-monitor',
              authDomain: 'demo-smart-water-monitor.firebaseapp.com',
              databaseURL: 'https://demo-smart-water-monitor-default-rtdb.firebaseio.com',
            )
          : DefaultFirebaseOptions.currentPlatform;
      const overrideUrl = String.fromEnvironment('FIREBASE_DATABASE_URL');
      final url = overrideUrl.isNotEmpty ? overrideUrl : options.databaseURL;
      final uri = url == null ? null : Uri.tryParse(url);
      if (uri == null ||
          uri.scheme != 'https' ||
          !(uri.host.endsWith('.firebaseio.com') ||
              uri.host.endsWith('.firebasedatabase.app'))) {
        throw UnsupportedError(
          'กรุณาระบุ Realtime Database URL ใน Firebase configuration หรือ --dart-define=FIREBASE_DATABASE_URL=...',
        );
      }
      final app = await Firebase.initializeApp(
        name: emulator ? 'water-monitor-local' : null,
        options: options,
      );
      _auth = FirebaseAuth.instanceFor(app: app);
      _database = FirebaseDatabase.instanceFor(app: app, databaseURL: url);
      if (emulator) {
        const host = String.fromEnvironment(
          'FIREBASE_EMULATOR_HOST',
          defaultValue: '127.0.0.1',
        );
        await _auth!.useAuthEmulator(host, 9099);
        _database!.useDatabaseEmulator(host, 9000);
      }
      await _auth!.setLanguageCode('th');
      _user = _auth!.currentUser;
      _authSubscription = _auth!.idTokenChanges().listen(
        (user) {
          _user = user;
          _notify();
        },
        onError: (Object error) {
          _message = firebaseMessage(error);
          _notify();
        },
      );
      _configured = true;
      _message = null;
    } on UnsupportedError catch (error) {
      _message = error.message?.toString();
    } on Object catch (error) {
      _message = firebaseMessage(error);
    } finally {
      _busy = false;
      _notify();
    }
  }

  Future<void> _perform(Future<void> Function() operation) async {
    if (_busy) return;
    if (!_configured) throw StateError(_message ?? 'ยังไม่ได้ตั้งค่า Firebase');
    _busy = true;
    _message = null;
    _notify();
    try {
      await operation();
    } on Object catch (error) {
      _message = firebaseMessage(error);
      rethrow;
    } finally {
      _busy = false;
      _notify();
    }
  }

  @override
  Future<void> signIn(String email, String password) => _perform(() async {
    final result = await _auth!.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    _user = result.user;
  });
  @override
  Future<void> register(String email, String password, String name) =>
      _perform(() async {
        final result = await _auth!.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        _user = result.user;
        await _user?.updateDisplayName(name.trim());
      });
  @override
  Future<void> signOut() => _perform(() async {
    await _auth!.signOut();
    _user = null;
  });
  @override
  Future<void> sendVerification() => _perform(() async {
    await _user?.sendEmailVerification();
  });
  @override
  Future<void> refreshUser() => _perform(() async {
    await _user?.reload();
    _user = _auth!.currentUser;
    await _user?.getIdToken(true);
  });
  @override
  WaterRepository createRepository(String deviceId) {
    if (!canRead) throw StateError('กรุณาลงชื่อเข้าใช้และยืนยันอีเมลก่อน');
    return FirebaseWaterRepository(
      FirebaseDatabaseSource(_database!),
      deviceId,
    );
  }

  @override
  String describeError(Object error) => firebaseMessage(error);
  @override
  void dispose() {
    _disposed = true;
    _authSubscription?.cancel();
    super.dispose();
  }
}

String firebaseMessage(Object error) {
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' =>
        'ไม่มีสิทธิ์เข้าถึงอุปกรณ์นี้ กรุณาตรวจการยืนยันอีเมลและสิทธิ์อุปกรณ์',
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => 'อีเมลหรือรหัสผ่านไม่ถูกต้อง',
      'invalid-email' => 'รูปแบบอีเมลไม่ถูกต้อง',
      'email-already-in-use' => 'อีเมลนี้มีบัญชีอยู่แล้ว',
      'weak-password' => 'รหัสผ่านไม่ตรงตามข้อกำหนด',
      'user-disabled' => 'บัญชีนี้ถูกระงับการใช้งาน',
      'too-many-requests' => 'ลองใช้งานบ่อยเกินไป กรุณารอสักครู่',
      'network-request-failed' ||
      'disconnected' => 'เชื่อมต่อ Firebase ไม่สำเร็จ กรุณาตรวจอินเทอร์เน็ต',
      'operation-not-allowed' =>
        'ยังไม่ได้เปิด Email/Password ใน Firebase Authentication',
      _ => 'Firebase ทำงานไม่สำเร็จ (${error.code})',
    };
  }
  if (error is FormatException) return error.message;
  if (error is StateError) return error.message;
  return 'เชื่อมต่อ Firebase ไม่สำเร็จ กรุณาตรวจ configuration และลองใหม่';
}

class FirebaseDatabaseSource implements RealtimeDataSource {
  final FirebaseDatabase database;
  FirebaseDatabaseSource(this.database);
  @override
  Stream<bool> get connected => database
      .ref('.info/connected')
      .onValue
      .map((e) => e.snapshot.value == true);
  @override
  Stream<Object?> latest(String deviceId) => database
      .ref('devices/$deviceId/latest')
      .onValue
      .map((e) => e.snapshot.value);
  @override
  Future<List<Object?>> history(String deviceId, DateTime since) async {
    final snapshot = await database
        .ref('devices/$deviceId/history')
        .orderByChild('timestamp')
        .startAt(since.toUtc().millisecondsSinceEpoch)
        .endAt(DateTime.now().toUtc().millisecondsSinceEpoch)
        .limitToLast(10000)
        .get();
    return snapshot.children.map((e) => e.value).toList();
  }
}
