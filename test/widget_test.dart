import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:application_smart_water_monitor/app.dart';
import 'package:application_smart_water_monitor/models/water_models.dart';
import 'package:application_smart_water_monitor/services/water_controller.dart';

import 'monitoring_test.dart' show MemoryStorage;

class FailingStorage extends MemoryStorage {
  @override
  Future<void> save(FarmSettings settings) async {
    throw StateError('storage unavailable');
  }
}

void main() {
  testWidgets(
    'Dark Mode changes immediately, persists both ways, and preserves other edits',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final storage = MemoryStorage();
      final c = WaterController(FarmSettings(), storage, timers: false);
      await tester.pumpWidget(WaterApp(controller: c, showSplash: false));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ตั้งค่า'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).first,
        'ชื่อที่ยังไม่บันทึก',
      );
      await tester.scrollUntilVisible(
        find.text('Dark Mode'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Dark Mode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark Mode'));
      await tester.pumpAndSettle();
      expect(c.settings.darkMode, isTrue);
      expect((await storage.load()).darkMode, isTrue);
      expect(c.settings.deviceName, 'Water Monitor 01');
      expect(
        Theme.of(tester.element(find.text('Dark Mode'))).brightness,
        Brightness.dark,
      );
      await tester.ensureVisible(find.text('Dark Mode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark Mode'));
      await tester.pumpAndSettle();
      expect(c.settings.darkMode, isFalse);
      expect((await storage.load()).darkMode, isFalse);
      expect(
        Theme.of(tester.element(find.text('Dark Mode'))).brightness,
        Brightness.light,
      );
      await tester.scrollUntilVisible(
        find.text('ตั้งค่าอุปกรณ์'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        tester
            .widget<TextFormField>(find.byType(TextFormField).first)
            .controller!
            .text,
        'ชื่อที่ยังไม่บันทึก',
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );

  testWidgets(
    'Dark Mode restores switch and shows error when persistence fails',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c = WaterController(
        FarmSettings(),
        FailingStorage(),
        timers: false,
      );
      await tester.pumpWidget(WaterApp(controller: c, showSplash: false));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ตั้งค่า'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Dark Mode'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Dark Mode'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark Mode'));
      await tester.pumpAndSettle();
      expect(c.settings.darkMode, isFalse);
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'Dark Mode'),
            )
            .value,
        isFalse,
      );
      expect(find.text('เปลี่ยนธีมไม่สำเร็จ โปรดลองอีกครั้ง'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
  for (final dark in [false, true]) {
    testWidgets(
      '320px layout, navigation and simulation in ${dark ? 'dark' : 'light'} mode',
      (tester) async {
        tester.view.physicalSize = const Size(320, 720);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final c = WaterController(
          FarmSettings(darkMode: dark),
          MemoryStorage(),
          timers: false,
        );
        await tester.pumpWidget(WaterApp(controller: c, showSplash: false));
        await tester.pumpAndSettle();
        expect(find.text('7.20 pH'), findsOneWidget);
        expect(find.text('27.5 °C'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('ประวัติ'));
        await tester.pumpAndSettle();
        expect(find.text('ประวัติการตรวจวัด'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('แจ้งเตือน'));
        await tester.pumpAndSettle();
        expect(find.text('ยังไม่มีการแจ้งเตือน'), findsOneWidget);
        await tester.tap(find.text('ตั้งค่า'));
        await tester.pumpAndSettle();
        expect(find.text('ตั้งค่าอุปกรณ์'), findsOneWidget);
        final scroll = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.text('ระบบจำลองข้อมูล'),
          350,
          scrollable: scroll,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('ระบบจำลองข้อมูล'));
        await tester.pumpAndSettle();
        expect(find.text('โหมดจำลองข้อมูล'), findsOneWidget);
        expect(tester.takeException(), isNull);
        c.scenario('low');
        c.sample();
        c.sample();
        await tester.pumpAndSettle();
        expect(c.unread, 1);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.text('หน้าหลัก'));
        await tester.pumpAndSettle();
        expect(find.text('5.50 pH'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        c.dispose();
      },
    );
  }
  testWidgets('splash opens dashboard and hardware mode has empty history', (
    tester,
  ) async {
    final c = WaterController(
      FarmSettings(simulation: false),
      MemoryStorage(),
      timers: false,
    );
    await tester.pumpWidget(WaterApp(controller: c));
    expect(find.text('IoT Water Monitoring System'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hardware Mode'), findsOneWidget);
    await tester.tap(find.text('ประวัติ'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('ยังไม่มีประวัติ'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('ยังไม่มีประวัติ'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });
}
