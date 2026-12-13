import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:application_smart_water_monitor/app.dart';
import 'package:application_smart_water_monitor/models/water_models.dart';
import 'package:application_smart_water_monitor/services/water_controller.dart';
import 'package:application_smart_water_monitor/widgets/water_widgets.dart';

import 'monitoring_test.dart' show MemoryStorage;

Future<void> reveal(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    final scrolling = find
        .descendant(
          of: find.byType(ListView).first,
          matching: find.byType(Scrollable),
        )
        .first;
    // A small viewport may have disposed a target above the current cache.
    tester.state<ScrollableState>(scrolling).position.jumpTo(0);
    await tester.pumpAndSettle();
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(target, 250, scrollable: scrolling);
    }
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<void> click(WidgetTester tester, Finder target) async {
  await reveal(tester, target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

typedef Scenario = ({
  String id,
  String label,
  double? ph,
  double? temperature,
  ReadingStatus phStatus,
  ReadingStatus temperatureStatus,
  List<String> messages,
});

Future<void> openSimulation(WidgetTester tester) async {
  await click(tester, find.text('ตั้งค่า'));
  await click(tester, find.text('ระบบจำลองข้อมูล'));
}

Future<void> leaveSimulation(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

Future<void> sendSample(WidgetTester tester) async =>
    click(tester, find.text('ส่งตัวอย่าง 1 ครั้ง'));

Future<void> checkDashboard(
  WidgetTester tester,
  WaterController c,
  ReadingStatus phStatus,
  ReadingStatus temperatureStatus, {
  required bool hidden,
}) async {
  await click(tester, find.text('หน้าหลัก'));
  final phFinder = find.widgetWithText(MetricCard, 'ความเป็นกรด–ด่าง');
  await reveal(tester, phFinder);
  final phCard = tester.widget<MetricCard>(phFinder);
  expect(phCard.status, phStatus);
  expect(phCard.value, c.latest?.ph);
  expect(
    find.text(hidden ? '— pH' : '${c.latest!.ph!.toStringAsFixed(2)} pH'),
    findsOneWidget,
  );
  final temperatureFinder = find.widgetWithText(MetricCard, 'อุณหภูมิน้ำ');
  await reveal(tester, temperatureFinder);
  final temperatureCard = tester.widget<MetricCard>(temperatureFinder);
  expect(temperatureCard.status, temperatureStatus);
  expect(temperatureCard.value, c.latest?.temperature);
  expect(
    find.text(
      hidden ? '— °C' : '${c.latest!.temperature!.toStringAsFixed(1)} °C',
    ),
    findsOneWidget,
  );
}

Future<void> checkHistory(
  WidgetTester tester,
  WaterController c, {
  required int expectedValid,
}) async {
  await click(tester, find.text('ประวัติ'));
  // Returning to the pH tab also verifies that both graphs use this same stream.
  await click(tester, find.text('ค่า pH'));
  final phChart = find.byWidgetPredicate((w) => w is WaterChart && w.ph);
  await reveal(tester, phChart);
  expect(tester.widget<WaterChart>(phChart).readings, orderedEquals(c.history));
  await reveal(
    tester,
    find.text('$expectedValid ค่าที่อ่านได้ • ไม่นับข้อมูลเซนเซอร์ขัดข้อง'),
  );
  expect(
    find.text('$expectedValid ค่าที่อ่านได้ • ไม่นับข้อมูลเซนเซอร์ขัดข้อง'),
    findsOneWidget,
  );
  await reveal(tester, find.byType(DataTable));
  final table = tester.widget<DataTable>(find.byType(DataTable));
  expect(table.rows.length, c.history.length);
  final latest = c.latest!;
  expect(
    (table.rows.first.cells[0].child as Text).data,
    formatTime(latest.timestamp),
  );
  expect(
    (table.rows.first.cells[1].child as Text).data,
    latest.phSensorOk ? latest.ph!.toStringAsFixed(2) : 'อ่านไม่ได้',
  );
  expect(
    (table.rows.first.cells[2].child as Text).data,
    latest.temperatureSensorOk
        ? latest.temperature!.toStringAsFixed(1)
        : 'อ่านไม่ได้',
  );
  await click(tester, find.text('อุณหภูมิ'));
  final temperatureChart = find.byWidgetPredicate(
    (w) => w is WaterChart && !w.ph,
  );
  await reveal(tester, temperatureChart);
  expect(
    tester.widget<WaterChart>(temperatureChart).readings,
    orderedEquals(c.history),
  );
}

Future<void> checkNotifications(
  WidgetTester tester,
  WaterController c,
  List<String> messages,
) async {
  await click(tester, find.text('แจ้งเตือน'));
  expect(c.alerts.map((a) => a.message).toSet(), messages.toSet());
  expect(c.alerts.length, messages.length);
  expect(c.unread, messages.length);
  expect(find.text('${messages.length} ยังไม่ได้อ่าน'), findsOneWidget);
  for (final message in messages) {
    await reveal(tester, find.text(message));
    expect(find.text(message), findsOneWidget);
  }
  expect(c.alerts.every((a) => a.simulated), isTrue);
}

void main() {
  const scenarios = <Scenario>[
    (
      id: 'ph-low',
      label: 'pH ต่ำผิดปกติ',
      ph: 5.5,
      temperature: 27.5,
      phStatus: ReadingStatus.danger,
      temperatureStatus: ReadingStatus.normal,
      messages: ['ค่า pH ต่ำกว่าเกณฑ์'],
    ),
    (
      id: 'ph-high',
      label: 'pH สูงผิดปกติ',
      ph: 9.5,
      temperature: 27.5,
      phStatus: ReadingStatus.danger,
      temperatureStatus: ReadingStatus.normal,
      messages: ['ค่า pH สูงกว่าเกณฑ์'],
    ),
    (
      id: 'temperature-high',
      label: 'อุณหภูมิผิดปกติ',
      ph: 7.2,
      temperature: 35,
      phStatus: ReadingStatus.normal,
      temperatureStatus: ReadingStatus.danger,
      messages: ['อุณหภูมิสูงกว่าเกณฑ์'],
    ),
    (
      id: 'temperature-low',
      label: 'Slider temperature low',
      ph: 7.2,
      temperature: 0,
      phStatus: ReadingStatus.normal,
      temperatureStatus: ReadingStatus.danger,
      messages: ['อุณหภูมิต่ำกว่าเกณฑ์'],
    ),
    (
      id: 'offline',
      label: 'ขาดการเชื่อมต่อ',
      ph: 7.2,
      temperature: 27.5,
      phStatus: ReadingStatus.offline,
      temperatureStatus: ReadingStatus.offline,
      messages: ['อุปกรณ์ออฟไลน์ • ไม่ได้รับข้อมูลล่าสุด'],
    ),
    (
      id: 'sensor-error',
      label: 'เซนเซอร์ขัดข้อง',
      ph: null,
      temperature: null,
      phStatus: ReadingStatus.sensorError,
      temperatureStatus: ReadingStatus.sensorError,
      messages: ['เซนเซอร์ pH ขัดข้อง', 'เซนเซอร์อุณหภูมิขัดข้อง'],
    ),
  ];
  for (final scenario in scenarios) {
    testWidgets(
      '${scenario.id}: Dashboard, History, Notifications and recovery agree',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final now = DateTime(2026, 12, 13, 12);
        final c = WaterController(
          FarmSettings(darkMode: scenario.id == 'sensor-error'),
          MemoryStorage(),
          clock: () => now,
        );
        await tester.pumpWidget(WaterApp(controller: c, showSplash: false));
        await tester.pumpAndSettle();
        expect(c.history, hasLength(1));
        await openSimulation(tester);
        if (scenario.id == 'temperature-low') {
          final slider = find.byType(Slider).at(1);
          await reveal(tester, slider);
          final rect = tester.getRect(slider);
          await tester.tapAt(Offset(rect.left + 12, rect.center.dy));
          await tester.pump();
        } else {
          await reveal(tester, find.text(scenario.label));
          await tester.tap(find.text(scenario.label));
          await tester.pump();
        }
        expect(
          c.alerts,
          isEmpty,
          reason: 'one sample must not create an alert',
        );
        if (scenario.id == 'offline') {
          final count = c.history.length;
          await tester.pump(const Duration(seconds: 3));
          await tester.pump();
          expect(c.history.length, count);
          await sendSample(tester);
          await sendSample(tester);
          expect(
            c.history.length,
            count,
            reason: 'offline must not add fake readings',
          );
        } else {
          await sendSample(tester);
          expect(
            c.alerts,
            isEmpty,
            reason: 'two samples must not create an alert',
          );
          await sendSample(tester);
          expect(c.history, hasLength(4));
          expect(c.latest!.ph, scenario.ph);
          expect(c.latest!.temperature, scenario.temperature);
          for (var i = 0; i < 3; i++) {
            await sendSample(tester);
          }
          expect(c.history, hasLength(7));
        }
        expect(c.alerts.length, scenario.messages.length);
        await leaveSimulation(tester);
        await checkDashboard(
          tester,
          c,
          scenario.phStatus,
          scenario.temperatureStatus,
          hidden: scenario.id == 'offline' || scenario.id == 'sensor-error',
        );
        final validBeforeRecovery = scenario.id == 'sensor-error'
            ? 1
            : c.history.length;
        await checkHistory(tester, c, expectedValid: validBeforeRecovery);
        await checkNotifications(tester, c, scenario.messages);
        final alertsBeforeRecovery = c.alerts.length;
        final readingsBeforeRecovery = c.history.length;
        await openSimulation(tester);
        await click(tester, find.text('คืนค่าปกติ'));
        expect(c.offline, isFalse);
        expect(c.sensorFault, isFalse);
        expect(c.latest!.ph, 7.5);
        expect(c.latest!.temperature, 27.5);
        expect(c.latest!.phSensorOk, isTrue);
        expect(c.latest!.temperatureSensorOk, isTrue);
        expect(c.history.length, readingsBeforeRecovery + 1);
        expect(
          c.alerts.length,
          alertsBeforeRecovery,
          reason: 'normal recovery keeps previous incidents as history',
        );
        await leaveSimulation(tester);
        await checkDashboard(
          tester,
          c,
          ReadingStatus.normal,
          ReadingStatus.normal,
          hidden: false,
        );
        await checkHistory(tester, c, expectedValid: validBeforeRecovery + 1);
        await checkNotifications(tester, c, scenario.messages);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        c.dispose();
      },
    );
  }
  testWidgets(
    'stopping simulation expires current readings without fabricating History',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var now = DateTime(2026, 12, 13, 12);
      final c = WaterController(
        FarmSettings(),
        MemoryStorage(),
        clock: () => now,
      );
      await tester.pumpWidget(WaterApp(controller: c, showSplash: false));
      await tester.pumpAndSettle();
      final historyCount = c.history.length;
      now = now.add(const Duration(seconds: 16));
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await checkDashboard(
        tester,
        c,
        ReadingStatus.offline,
        ReadingStatus.offline,
        hidden: true,
      );
      expect(c.history.length, historyCount);
      await checkHistory(tester, c, expectedValid: historyCount);
      await checkNotifications(tester, c, [
        'อุปกรณ์ออฟไลน์ • ไม่ได้รับข้อมูลล่าสุด',
      ]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
  testWidgets(
    'cooldown and recovery gate repeated incidents while History keeps every sample',
    (tester) async {
      var now = DateTime(2026, 12, 13, 12);
      final c = WaterController(
        FarmSettings(cooldownSeconds: 60),
        MemoryStorage(),
        clock: () => now,
        timers: false,
      );
      await tester.pumpWidget(WaterApp(controller: c, showSplash: false));
      await tester.pumpAndSettle();
      c.scenario('low');
      c.sample();
      c.sample();
      await tester.pump();
      expect(c.alerts, hasLength(1));
      now = now.add(const Duration(seconds: 61));
      c.sample();
      c.sample();
      c.sample();
      await tester.pump();
      expect(
        c.alerts,
        hasLength(1),
        reason: 'passing cooldown alone must not repeat an active incident',
      );
      c.scenario('normal');
      await tester.pump();
      c.scenario('low');
      c.sample();
      c.sample();
      await tester.pump();
      expect(c.alerts, hasLength(2));
      c.scenario('normal');
      await tester.pump();
      c.scenario('low');
      c.sample();
      c.sample();
      await tester.pump();
      expect(
        c.alerts,
        hasLength(2),
        reason: 'new incident inside cooldown waits',
      );
      now = now.add(const Duration(seconds: 61));
      c.sample();
      await tester.pump();
      expect(c.alerts, hasLength(3));
      expect(c.history, hasLength(16));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
}
