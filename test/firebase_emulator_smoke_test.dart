import 'package:flutter_test/flutter_test.dart';
import 'package:application_smart_water_monitor/services/firebase_connection.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'real FlutterFire SDK authenticates verified user and reads RTDB emulator',
    () async {
      final connection = FirebaseConnection();
      await connection.initialize();
      expect(connection.configured, isTrue, reason: connection.message);
      await connection.signIn(
        'flutter-smoke@example.test',
        'LocalDemoOnly123!',
      );
      expect(connection.emailVerified, isTrue);
      final repo = connection.createRepository('flutter_smoke');
      final latest = await repo.readings
          .handleError((Object _) {})
          .first
          .timeout(const Duration(seconds: 15));
      expect(latest.ph, 7.2);
      expect(latest.simulated, isFalse);
      final history = await repo.history(
        DateTime.now().subtract(const Duration(days: 1)),
      );
      expect(history, isNotEmpty);
      expect(history.last.ph, 7.2);
      await repo.dispose();
      await connection.signOut();
      expect(connection.canRead, isFalse);
      connection.dispose();
    },
    skip: !const bool.fromEnvironment('FIREBASE_EMULATORS'),
    timeout: const Timeout(Duration(seconds: 45)),
  );
}
