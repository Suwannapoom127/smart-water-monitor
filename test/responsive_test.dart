import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:application_smart_water_monitor/app.dart';
import 'package:application_smart_water_monitor/models/water_models.dart';
import 'package:application_smart_water_monitor/services/water_controller.dart';

import 'monitoring_test.dart' show MemoryStorage;

void main() {
  final cases = <(double, double, double)>[
    (320, 640, 1),
    (390, 844, 1),
    (640, 360, 1),
    (768, 1024, 1),
    (1440, 900, 1),
    (320, 720, 1.5),
  ];
  for (final dark in [false, true]) {
    for (final viewport in cases) {
      testWidgets(
        'all screens ${viewport.$1}x${viewport.$2} scale ${viewport.$3} dark=$dark',
        (tester) async {
          tester.view.physicalSize = Size(viewport.$1, viewport.$2);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = viewport.$3;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final c = WaterController(
            FarmSettings(
              darkMode: dark,
              deviceName:
                  'Water Monitor อุปกรณ์ตรวจวัดคุณภาพน้ำประจำฟาร์มหมายเลข 01',
            ),
            MemoryStorage(),
            timers: false,
          );
          await tester.pump();
          c.scenario('low');
          c.sample();
          c.sample();
          await tester.pump();
          final errors = <FlutterErrorDetails>[];
          final original = FlutterError.onError;
          FlutterError.onError = (details) {
            errors.add(details);
            original?.call(details);
          };
          await tester.pumpWidget(WaterApp(controller: c, showSplash: false));
          await tester.pumpAndSettle();
          for (final label in ['หน้าหลัก', 'ประวัติ', 'แจ้งเตือน', 'ตั้งค่า']) {
            await tester.tap(find.text(label));
            await tester.pumpAndSettle();
            for (var i = 0; i < 9; i++) {
              await tester.drag(
                find.byType(ListView).first,
                const Offset(0, -420),
              );
              await tester.pumpAndSettle();
            }
            if (label == 'ประวัติ') {
              await tester.drag(
                find.byType(ListView).first,
                const Offset(0, 5000),
              );
              await tester.pumpAndSettle();
              await tester.dragUntilVisible(
                find.text('อุณหภูมิ').hitTestable(),
                find.byType(ListView).first,
                const Offset(0, -200),
              );
              await tester.tap(find.text('อุณหภูมิ'));
              await tester.pumpAndSettle();
              await tester.dragUntilVisible(
                find.text('30 วัน').hitTestable(),
                find.byType(ListView).first,
                const Offset(0, 200),
              );
              await tester.tap(find.text('30 วัน'));
              await tester.pumpAndSettle();
            }
          }
          // Exercise the complete simulation page, including scenario buttons.
          tester
              .state<ScrollableState>(find.byType(Scrollable).first)
              .position
              .jumpTo(0);
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.text('ระบบจำลองข้อมูล'),
            250,
            maxScrolls: 50,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.ensureVisible(find.text('ระบบจำลองข้อมูล'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('ระบบจำลองข้อมูล'));
          await tester.pumpAndSettle();
          for (var i = 0; i < 9; i++) {
            await tester.drag(
              find.byType(ListView).first,
              const Offset(0, -420),
            );
            await tester.pumpAndSettle();
          }
          expect(
            errors,
            isEmpty,
            reason: errors.map((e) => e.toString()).join('\n'),
          );
          expect(tester.takeException(), isNull);
          if (viewport.$1 >= 1000) {
            await tester.pageBack();
            await tester.pumpAndSettle();
            expect(find.byType(NavigationRail), findsOneWidget);
          }
          await tester.pumpWidget(const SizedBox());
          c.dispose();
          FlutterError.onError = original;
        },
      );
    }
  }
}
