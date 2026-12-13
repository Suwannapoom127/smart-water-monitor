import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:application_smart_water_monitor/app.dart';
import 'package:application_smart_water_monitor/models/water_models.dart';
import 'package:application_smart_water_monitor/services/water_controller.dart';

import 'monitoring_test.dart' show MemoryStorage;

Future<void> reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      300,
      scrollable: find.byType(Scrollable).first,
    );
  } else {
    await tester.ensureVisible(target);
  }
  await tester.pumpAndSettle();
}

Future<void> click(WidgetTester tester, Finder target) async {
  await reveal(tester, target);
  await tester.tap(target);
  // Stream subscription cleanup can use a Future created outside fake async.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
}

void largeViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets(
    'settings validation, saving, farm selection, hardware isolation and reset work through UI',
    (tester) async {
      largeViewport(tester);
      final storage = MemoryStorage();
      final c = WaterController(FarmSettings(), storage, timers: false);
      await tester.pumpWidget(WaterApp(controller: c, showSplash: false));
      await tester.pumpAndSettle();
      await click(tester, find.text('ตั้งค่า'));
      final phMin = find.widgetWithText(TextFormField, 'pH ต่ำสุด');
      await reveal(tester, phMin);
      await tester.enterText(phMin, '15');
      await click(tester, find.text('บันทึกการตั้งค่า'));
      expect(c.settings.phMin, 6.5);
      expect(storage.saved, isNull);
      expect(
        find.text(
          'ค่า pH ต้องอยู่ระหว่าง 0–14 และค่าต่ำสุดต้องน้อยกว่าค่าสูงสุด',
        ),
        findsOneWidget,
      );
      await reveal(tester, phMin);
      await tester.enterText(phMin, '6.2');
      final name = find.widgetWithText(TextFormField, 'ชื่ออุปกรณ์');
      await reveal(tester, name);
      await tester.enterText(name, 'Farm QA');
      await click(tester, find.text('บันทึกการตั้งค่า'));
      expect(c.settings.deviceName, 'Farm QA');
      expect(c.settings.phMin, 6.2);
      expect((await storage.load()).deviceName, 'Farm QA');
      await click(tester, find.byType(DropdownButtonFormField<FarmMode>));
      await tester.tap(find.text('ไฮโดรโปนิกส์').last);
      await tester.pumpAndSettle();
      expect(c.settings.farmMode, FarmMode.hydroponics);
      expect(c.settings.phMin, 5.5);
      await click(tester, find.text('Simulation Mode'));
      await click(tester, find.text('บันทึกการตั้งค่า'));
      expect(c.settings.simulation, isFalse);
      expect(c.history, isEmpty);
      expect(c.latest, isNull);
      await click(tester, find.text('ระบบจำลองข้อมูล'));
      expect(
        find.text('กรุณาเปิด Simulation Mode และบันทึกในหน้าตั้งค่าก่อน'),
        findsOneWidget,
      );
      expect(
        tester.widget<Slider>(find.byType(Slider).first).onChanged,
        isNull,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      // Dismiss previously verified save feedback before tapping the footer action.
      ScaffoldMessenger.of(tester.element(find.byType(NavigationBar)))
          .clearSnackBars();
      await tester.pumpAndSettle();
      await click(tester, find.text('คืนค่าการตั้งค่าเริ่มต้น'));
      await click(tester, find.text('คืนค่า'));
      expect(c.settings.toJson(), FarmSettings().toJson());
      expect(c.history, hasLength(1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );

  testWidgets(
    'history filters, temperature selection, individual read, read all and clear work',
    (tester) async {
      largeViewport(tester);
      var now = DateTime(2026, 12, 13, 12);
      final c = WaterController(
        FarmSettings(),
        MemoryStorage(),
        clock: () => now,
        timers: false,
      );
      await tester.pumpWidget(WaterApp(controller: c, showSplash: false));
      await tester.pumpAndSettle();
      now = now.add(const Duration(hours: 2));
      c.accept(
        WaterReading(ph: 7.3, temperature: 28, timestamp: now, simulated: true),
      );
      await click(tester, find.text('ประวัติ'));
      await reveal(tester, find.text('ตารางประวัติ • 1 รายการ'));
      expect(find.text('ตารางประวัติ • 1 รายการ'), findsOneWidget);
      await click(tester, find.text('24 ชั่วโมง'));
      await reveal(tester, find.text('ตารางประวัติ • 2 รายการ'));
      expect(find.text('ตารางประวัติ • 2 รายการ'), findsOneWidget);
      await click(tester, find.text('อุณหภูมิ'));
      expect(find.text('กราฟอุณหภูมิ (°C)'), findsOneWidget);
      await click(tester, find.text('7 วัน'));
      await click(tester, find.text('30 วัน'));
      c.scenario('low');
      c.sample();
      c.sample();
      await tester.pump();
      await click(tester, find.text('แจ้งเตือน'));
      expect(c.unread, 1);
      await click(tester, find.text('ค่า pH ต่ำกว่าเกณฑ์'));
      expect(c.unread, 0);
      c.scenario('normal');
      await tester.pump();
      c.scenario('temperature');
      c.sample();
      c.sample();
      await tester.pump();
      expect(c.unread, 1);
      await click(tester, find.text('อ่านทั้งหมด'));
      expect(c.unread, 0);
      await click(tester, find.text('ล้างประวัติ'));
      expect(c.alerts, isEmpty);
      expect(find.text('ยังไม่มีการแจ้งเตือน'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );

  testWidgets(
    'simulation sliders, auto start stop, all scenarios and recovery work',
    (tester) async {
      largeViewport(tester);
      final now = DateTime(2026, 12, 13, 12);
      final c = WaterController(
        FarmSettings(cooldownSeconds: 0),
        MemoryStorage(),
        clock: () => now,
      );
      await tester.pumpWidget(WaterApp(controller: c, showSplash: false));
      await tester.pumpAndSettle();
      await click(tester, find.text('ตั้งค่า'));
      await click(tester, find.text('ระบบจำลองข้อมูล'));
      final slider = find.byType(Slider).first;
      await reveal(tester, slider);
      await tester.drag(slider, const Offset(-60, 0));
      await tester.pumpAndSettle();
      expect(c.simulationPh, isNot(7.2));
      await click(tester, find.text('เริ่มจำลองอัตโนมัติ'));
      final count = c.history.length;
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(c.running, isTrue);
      expect(c.history.length, greaterThan(count));
      await click(tester, find.text('หยุดการจำลอง'));
      expect(c.running, isFalse);
      for (final scenario in [
        ('pH ต่ำผิดปกติ', ReadingStatus.danger),
        ('pH สูงผิดปกติ', ReadingStatus.danger),
        ('อุณหภูมิผิดปกติ', ReadingStatus.danger),
        ('เซนเซอร์ขัดข้อง', ReadingStatus.sensorError),
      ]) {
        await click(tester, find.text('คืนค่าปกติ'));
        await click(tester, find.text(scenario.$1));
        await click(tester, find.text('ส่งตัวอย่าง 1 ครั้ง'));
        await click(tester, find.text('ส่งตัวอย่าง 1 ครั้ง'));
        expect(
          scenario.$1 == 'อุณหภูมิผิดปกติ' ? c.temperatureStatus : c.phStatus,
          scenario.$2,
        );
      }
      await click(tester, find.text('ขาดการเชื่อมต่อ'));
      final samples = c.history.length;
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(c.offline, isTrue);
      expect(c.history.length, samples);
      expect(c.alerts.any((a) => a.message.contains('ออฟไลน์')), isTrue);
      await click(tester, find.text('คืนค่าปกติ'));
      expect(c.phStatus, ReadingStatus.normal);
      expect(c.temperatureStatus, ReadingStatus.normal);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
}
