import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:application_smart_water_monitor/models/water_models.dart';
import 'package:application_smart_water_monitor/screens/firebase_account_screen.dart';
import 'package:application_smart_water_monitor/screens/monitor_screens.dart';
import 'package:application_smart_water_monitor/services/water_controller.dart';

import 'firebase_integration_test.dart' show Connection;
import 'monitoring_test.dart' show MemoryStorage;

class Account extends Connection {
  bool ready = true;
  int logins = 0, verifications = 0;
  @override
  bool get configured => ready;
  @override
  Future<void> signIn(String email, String password) async {
    logins++;
    await super.signIn(email, password);
  }

  @override
  Future<void> sendVerification() async {
    verifications++;
  }
}

void main() {
  testWidgets(
    'returning from account preserves the selected source in Settings',
    (tester) async {
      final account = Account();
      final c = WaterController(
        FarmSettings(),
        MemoryStorage(),
        hardware: account,
        timers: false,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SettingsScreen(controller: c)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('บัญชีและการเชื่อมต่อ Firebase'),
        300,
        maxScrolls: 50,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('บัญชีและการเชื่อมต่อ Firebase'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('บัญชีและการเชื่อมต่อ Firebase'));
      await tester.pumpAndSettle();
      final activate = find.widgetWithText(FilledButton, 'เปิด Hardware Mode');
      await tester.ensureVisible(activate);
      await tester.pumpAndSettle();
      await tester.tap(activate);
      await tester.pumpAndSettle();
      account.repos.single.backfill.complete([]);
      await tester.pumpAndSettle();
      expect(c.settings.simulation, isFalse);
      await tester.pageBack();
      await tester.pumpAndSettle();
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Simulation Mode'),
        250,
        maxScrolls: 50,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Simulation Mode'),
            )
            .value,
        isFalse,
      );
      await tester.pumpWidget(const SizedBox());
      c.dispose();
      account.dispose();
    },
  );

  for (final dark in [false, true]) {
    testWidgets(
      'Firebase account handles login, verification and logout at 320px dark=$dark',
      (tester) async {
        tester.view.physicalSize = const Size(320, 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final account = Account()
          ..uid = null
          ..verified = false;
        final c = WaterController(
          FarmSettings(),
          MemoryStorage(),
          hardware: account,
          timers: false,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              brightness: dark ? Brightness.dark : Brightness.light,
            ),
            home: FirebaseAccountScreen(controller: c),
          ),
        );
        await tester.pumpAndSettle();
        Future<void> tap(Finder target) async {
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        final login = find.widgetWithText(FilledButton, 'ลงชื่อเข้าใช้');
        await tap(login);
        expect(account.logins, 0);
        expect(find.text('กรุณากรอกอีเมลให้ถูกต้อง'), findsOneWidget);
        await tester.enterText(
          find.byType(TextFormField).at(0),
          'owner@example.test',
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'test-password',
        );
        await tap(login);
        expect(account.logins, 1);
        expect(account.signedIn, isTrue);
        await tap(find.widgetWithText(OutlinedButton, 'ส่งอีเมลยืนยัน'));
        expect(account.verifications, 1);
        await tap(find.widgetWithText(OutlinedButton, 'ตรวจสอบการยืนยันอีเมล'));
        expect(account.emailVerified, isTrue);
        await tap(find.widgetWithText(TextButton, 'ลงชื่อออก'));
        expect(account.signedIn, isFalse);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        c.dispose();
        account.dispose();
      },
    );
  }
  testWidgets(
    'missing Firebase config keeps simulation usable and blocks hardware activation',
    (tester) async {
      final account = Account()..ready = false;
      final c = WaterController(
        FarmSettings(),
        MemoryStorage(),
        hardware: account,
        timers: false,
      );
      await tester.pumpWidget(
        MaterialApp(home: FirebaseAccountScreen(controller: c)),
      );
      await tester.pumpAndSettle();
      expect(find.text('เตรียมตั้งค่า Firebase'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'เปิด Hardware Mode'),
            )
            .onPressed,
        isNull,
      );
      expect(c.latest!.simulated, isTrue);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
      account.dispose();
    },
  );
  testWidgets(
    'hardware disconnect raises offline alert and fresh samples recover consistently',
    (tester) async {
      final account = Account();
      var now = DateTime.utc(2026, 12, 13);
      final c = WaterController(
        FarmSettings(simulation: false, cooldownSeconds: 0),
        MemoryStorage(),
        hardware: account,
        clock: () => now,
      );
      final repo = account.repos.single;
      repo.backfill.complete([]);
      WaterReading row(double ph) => WaterReading(
        ph: ph,
        temperature: 27,
        timestamp: now,
        simulated: false,
      );
      for (var i = 0; i < 3; i++) {
        now = now.add(const Duration(seconds: 1));
        repo.values.add(row(4));
      }
      expect(c.alerts, hasLength(1));
      expect(c.phStatus, ReadingStatus.danger);
      repo.values.addError(StateError('disconnected'));
      for (var i = 0; i < 3; i++) {
        now = now.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
      }
      expect(c.offline, isTrue);
      expect(c.alerts.any((a) => a.message.contains('ออฟไลน์')), isTrue);
      now = now.add(const Duration(seconds: 1));
      repo.values.add(row(7.2));
      expect(c.offline, isFalse);
      expect(c.phStatus, ReadingStatus.normal);
      expect(c.history.every((r) => !r.simulated), isTrue);
      c.dispose();
      account.dispose();
      await tester.pump();
    },
  );
}
