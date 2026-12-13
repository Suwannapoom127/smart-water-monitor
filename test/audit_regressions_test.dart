import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:application_smart_water_monitor/app.dart';
import 'package:application_smart_water_monitor/models/water_models.dart';
import 'package:application_smart_water_monitor/services/water_controller.dart';

import 'monitoring_test.dart' show MemoryStorage;

class UnavailableStorage extends MemoryStorage {
  @override
  Future<void> save(FarmSettings settings) async =>
      throw StateError('offline storage');
}

void main() {
  testWidgets(
    'custom negative temperatures keep simulation slider inside bounds',
    (tester) async {
      final c = WaterController(
        FarmSettings(
          farmMode: FarmMode.custom,
          temperatureMin: -30,
          temperatureMax: -20,
        ),
        MemoryStorage(),
        timers: false,
      );
      await tester.pumpWidget(WaterApp(controller: c, showSplash: false));
      await tester.pumpAndSettle();
      c.scenario('temperature');
      await tester.pump();
      expect(c.simulationTemperature, inInclusiveRange(0, 60));
      expect(c.temperatureStatus, ReadingStatus.danger);
      await tester.pumpWidget(const SizedBox());
      c.dispose();
    },
  );
  testWidgets('failed farm save restores dropdown to the active farm', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = WaterController(
      FarmSettings(),
      UnavailableStorage(),
      timers: false,
    );
    await tester.pumpWidget(WaterApp(controller: c, showSplash: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ตั้งค่า'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<FarmMode>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ไฮโดรโปนิกส์').last);
    await tester.pumpAndSettle();
    expect(c.settings.farmMode, FarmMode.fish);
    expect(
      tester
          .state<FormFieldState<FarmMode>>(
            find.byType(DropdownButtonFormField<FarmMode>),
          )
          .value,
      FarmMode.fish,
    );
    expect(find.text('เปลี่ยนประเภทฟาร์มไม่สำเร็จ'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    c.dispose();
  });
}
