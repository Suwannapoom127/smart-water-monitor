import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/water_models.dart';
import 'firebase_account_screen.dart';
import '../services/water_controller.dart';
import '../widgets/water_widgets.dart';
import '../widgets/design_widgets.dart';

class MonitorShell extends StatefulWidget {
  final WaterController controller;
  final String? warning;
  const MonitorShell({super.key, required this.controller, this.warning});
  @override
  State<MonitorShell> createState() => _MonitorShellState();
}

class _MonitorShellState extends State<MonitorShell>
    with SingleTickerProviderStateMixin {
  int index = 0;
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  void _select(int value) {
    if (value == index) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => index = value);
    if (!MediaQuery.disableAnimationsOf(context)) _motion.forward(from: 0);
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  Widget _alertIcon(WaterController c) => Badge(
    isLabelVisible: c.unread > 0,
    label: Text(c.unread > 99 ? '99+' : '${c.unread}'),
    child: const Icon(Icons.notifications_none_rounded),
  );
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => LayoutBuilder(
        builder: (context, bounds) {
          final wide = bounds.maxWidth >= 1000;
          final extended = bounds.maxWidth >= 1250;
          final scheme = Theme.of(context).colorScheme;
          return Scaffold(
            appBar: AppBar(
              leadingWidth: 68,
              leading: Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 4, 18),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.water_drop_rounded,
                    color: scheme.onPrimary,
                    size: 23,
                  ),
                ),
              ),
              title: Text(
                'Smart Water Monitor',
                maxLines: 2,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -.3),
              ),
              actions: [
                if (bounds.maxWidth >= 600)
                  Padding(
                    padding: const EdgeInsets.only(right: 28),
                    child: ToneChip(
                      label: 'IoT Monitoring',
                      icon: Icons.sensors_rounded,
                    ),
                  ),
              ],
            ),
            body: SafeArea(
              top: false,
              child: Row(
                children: [
                  if (wide)
                    Container(
                      decoration: BoxDecoration(
                        border: Border(
                          right: BorderSide(color: scheme.outlineVariant),
                        ),
                      ),
                      child: NavigationRail(
                        extended: extended,
                        minExtendedWidth: 208,
                        selectedIndex: index,
                        labelType: extended
                            ? NavigationRailLabelType.none
                            : NavigationRailLabelType.all,
                        groupAlignment: -.8,
                        onDestinationSelected: _select,
                        destinations: [
                          const NavigationRailDestination(
                            icon: Icon(Icons.grid_view_outlined),
                            selectedIcon: Icon(Icons.grid_view_rounded),
                            label: Text('หน้าหลัก'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(Icons.insights_outlined),
                            selectedIcon: Icon(Icons.insights_rounded),
                            label: Text('ประวัติ'),
                          ),
                          NavigationRailDestination(
                            icon: _alertIcon(c),
                            label: const Text('แจ้งเตือน'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(Icons.tune_rounded),
                            label: Text('ตั้งค่า'),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1240),
                        child: Column(
                          children: [
                            if (widget.warning != null)
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: InfoNote(widget.warning!),
                              ),
                            if (!c.settings.simulation)
                              Padding(
                                padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                                child: InfoNote(
                                  'Hardware Mode • ${c.hardwareStatus}',
                                  icon: Icons.sensors_off_rounded,
                                ),
                              ),
                            Expanded(
                              child: FadeTransition(
                                opacity: _motion.drive(
                                  CurveTween(curve: Curves.easeOut),
                                ),
                                child: IndexedStack(
                                  index: index,
                                  children: [
                                    DashboardScreen(controller: c),
                                    HistoryScreen(controller: c),
                                    NotificationsScreen(controller: c),
                                    SettingsScreen(controller: c),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: wide
                ? null
                : DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: scheme.outlineVariant),
                      ),
                    ),
                    child: NavigationBar(
                      selectedIndex: index,
                      onDestinationSelected: _select,
                      destinations: [
                        const NavigationDestination(
                          icon: Icon(Icons.grid_view_outlined),
                          selectedIcon: Icon(Icons.grid_view_rounded),
                          label: 'หน้าหลัก',
                        ),
                        const NavigationDestination(
                          icon: Icon(Icons.insights_outlined),
                          selectedIcon: Icon(Icons.insights_rounded),
                          label: 'ประวัติ',
                        ),
                        NavigationDestination(
                          icon: _alertIcon(c),
                          label: 'แจ้งเตือน',
                        ),
                        const NavigationDestination(
                          icon: Icon(Icons.tune_rounded),
                          label: 'ตั้งค่า',
                        ),
                      ],
                    ),
                  ),
          );
        },
      ),
    );
  }
}

class DashboardScreen extends StatelessWidget {
  final WaterController controller;
  const DashboardScreen({super.key, required this.controller});
  @override
  Widget build(BuildContext context) {
    final c = controller, s = c.settings, r = c.latest;
    final recent = c.history.length > 60
        ? c.history.sublist(c.history.length - 60)
        : c.history;
    final phAvailable =
        c.phStatus != ReadingStatus.offline &&
        c.phStatus != ReadingStatus.sensorError;
    final ph = r?.ph;
    final chemical = !phAvailable || ph == null
        ? ''
        : ph < 7
        ? 'เป็นกรด (อ้างอิง pH 7)'
        : ph > 7
        ? 'เป็นด่าง (อ้างอิง pH 7)'
        : 'เป็นกลาง (อ้างอิง pH 7)';
    return PageScroll(
      storageKey: 'dashboard',
      children: [
        const PageHeading(
          title: 'ภาพรวมคุณภาพน้ำ',
          subtitle: 'ติดตามค่าปัจจุบันและแนวโน้มของอุปกรณ์',
        ),
        Container(
          padding: const EdgeInsets.all(24),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF086B78), Color(0xFF125164)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 14,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.sensors_rounded,
                        color: Color(0xFF94E3E5),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'อุปกรณ์ที่กำลังติดตาม',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Colors.white.withValues(alpha: .8),
                              ),
                        ),
                      ),
                    ],
                  ),
                  ToneChip(
                    label: c.offline
                        ? 'Offline'
                        : s.simulation
                        ? 'Simulation'
                        : 'Online',
                    inverted: true,
                    icon: c.offline
                        ? Icons.wifi_off_rounded
                        : Icons.circle_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                s.deviceName,
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ToneChip(
                    label: s.farmLabel,
                    inverted: true,
                    icon: s.farmMode == FarmMode.hydroponics
                        ? Icons.eco_outlined
                        : s.farmMode == FarmMode.fish
                        ? Icons.water_rounded
                        : Icons.tune_rounded,
                  ),
                  if (s.simulation)
                    const ToneChip(
                      label: 'ข้อมูลจำลอง',
                      inverted: true,
                      icon: Icons.science_outlined,
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'อัปเดตล่าสุด ${formatTime(r?.timestamp)}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Colors.white.withValues(alpha: .85)),
              ),
              if (c.offline && r != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'ข้อมูลล่าสุดล้าสมัย จึงไม่แสดงเป็นค่าปัจจุบัน',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: const Color(0xFFFCE2AD)),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ResponsivePair(
          first: MetricCard(
            title: 'ความเป็นกรด–ด่าง',
            unit: 'pH',
            value: r?.ph,
            decimals: 2,
            status: c.phStatus,
            icon: Icons.water_drop_outlined,
            range: '${s.phMin}–${s.phMax}',
            detail: chemical,
          ),
          second: MetricCard(
            title: 'อุณหภูมิน้ำ',
            unit: '°C',
            value: r?.temperature,
            decimals: 1,
            status: c.temperatureStatus,
            icon: Icons.thermostat_rounded,
            range: '${s.temperatureMin}–${s.temperatureMax} °C',
            detail: c.temperatureStatus == ReadingStatus.danger
                ? (r!.temperature! < s.temperatureMin
                      ? 'ต่ำกว่าเกณฑ์'
                      : 'สูงกว่าเกณฑ์')
                : 'อยู่ในเกณฑ์เป้าหมาย',
          ),
        ),
        const SizedBox(height: 20),
        Panel(
          title: 'ระดับค่า pH',
          icon: Icons.water_rounded,
          child: PhScale(ph: phAvailable ? ph : null),
        ),
        const SizedBox(height: 20),
        ResponsivePair(
          breakpoint: 860,
          first: Panel(
            title: 'แนวโน้ม pH ล่าสุด',
            icon: Icons.insights_rounded,
            child: WaterChart(readings: recent, ph: true),
          ),
          second: Panel(
            title: 'แนวโน้มอุณหภูมิล่าสุด',
            icon: Icons.thermostat_outlined,
            child: WaterChart(readings: recent, ph: false),
          ),
        ),
        const SizedBox(height: 20),
        Panel(
          title: 'การแจ้งเตือนล่าสุด',
          icon: Icons.notifications_active_outlined,
          child: c.alerts.isEmpty
              ? const EmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: 'ยังไม่มีการแจ้งเตือน',
                  description: 'เหตุการณ์ผิดปกติจะแสดงที่นี่เมื่อครบเงื่อนไขการแจ้งเตือน',
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.alerts.first.message,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatTime(c.alerts.first.timestamp),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class HistoryScreen extends StatefulWidget {
  final WaterController controller;
  const HistoryScreen({super.key, required this.controller});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  int hours = 1;
  bool ph = true;
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final since = c.clock().subtract(Duration(hours: hours));
    final data = c.history.where((r) => !r.timestamp.isBefore(since)).toList();
    final values = data
        .where((r) => ph ? r.phSensorOk : r.temperatureSensorOk)
        .map((r) => ph ? r.ph : r.temperature)
        .whereType<double>()
        .where((v) => v.isFinite && (!ph || (v >= 0 && v <= 14)))
        .toList();
    final digits = ph ? 2 : 1;
    String number(double value) =>
        '${value.toStringAsFixed(digits)} ${ph ? 'pH' : '°C'}';
    return PageScroll(
      storageKey: 'history',
      children: [
        const PageHeading(
          title: 'ประวัติการตรวจวัด',
          subtitle: 'สำรวจแนวโน้มและข้อมูลย้อนหลังในช่วงที่เลือก',
        ),
        Panel(
          title: 'ช่วงเวลาและประเภทข้อมูล',
          icon: Icons.filter_alt_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in {
                    1: '1 ชั่วโมง',
                    24: '24 ชั่วโมง',
                    168: '7 วัน',
                    720: '30 วัน',
                  }.entries)
                    ChoiceChip(
                      label: Text(item.value),
                      selected: hours == item.key,
                      onSelected: (_) => setState(() => hours = item.key),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    avatar: const Icon(Icons.water_drop_outlined, size: 17),
                    label: const Text('ค่า pH'),
                    selected: ph,
                    onSelected: (_) => setState(() => ph = true),
                  ),
                  ChoiceChip(
                    avatar: const Icon(Icons.thermostat_outlined, size: 17),
                    label: const Text('อุณหภูมิ'),
                    selected: !ph,
                    onSelected: (_) => setState(() => ph = false),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Panel(
          title: ph ? 'กราฟ pH' : 'กราฟอุณหภูมิ (°C)',
          icon: Icons.insights_rounded,
          child: WaterChart(readings: data, ph: ph),
        ),
        const SizedBox(height: 20),
        Panel(
          title: 'สรุปช่วงที่เลือก',
          child: values.isEmpty
              ? const Text('ยังไม่มีข้อมูลที่อ่านค่าได้')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 28,
                      runSpacing: 20,
                      children: [
                        _SummaryValue(
                          'ค่าเฉลี่ย',
                          number(
                            values.reduce((a, b) => a + b) / values.length,
                          ),
                        ),
                        _SummaryValue(
                          'ต่ำสุด',
                          number(values.reduce(math.min)),
                        ),
                        _SummaryValue(
                          'สูงสุด',
                          number(values.reduce(math.max)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${values.length} ค่าที่อ่านได้ • ไม่นับข้อมูลเซนเซอร์ขัดข้อง',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 20),
        if (data.isEmpty)
          const Panel(
            title: 'ยังไม่มีประวัติ',
            child: EmptyState(
              icon: Icons.history_rounded,
              title: 'ยังไม่มีข้อมูลในช่วงนี้',
              description: 'โหมด Hardware ต้องเชื่อมต่อแหล่งข้อมูลจริงก่อน',
            ),
          )
        else
          Panel(
            title: 'ตารางประวัติ • ${data.length} รายการ',
            icon: Icons.table_rows_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const InfoNote(
                  'แสดงล่าสุดไม่เกิน 200 รายการ • กราฟและสถิติใช้ข้อมูลทั้งหมดในช่วงที่เลือก',
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, size) => Scrollbar(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: size.maxWidth),
                        child: DataTable(
                          headingRowColor: WidgetStatePropertyAll(
                            Theme.of(context).colorScheme.primary
                                .withValues(alpha: .045),
                          ),
                          headingTextStyle: Theme.of(context)
                              .textTheme
                              .labelMedium,
                          dataTextStyle: Theme.of(context).textTheme.bodySmall,
                          columnSpacing: 28,
                          horizontalMargin: 12,
                          dataRowMinHeight: 58,
                          dataRowMaxHeight: 80,
                          columns: const [
                            DataColumn(label: Text('วันและเวลา')),
                            DataColumn(label: Text('pH')),
                            DataColumn(label: Text('°C')),
                            DataColumn(label: Text('แหล่งข้อมูล')),
                          ],
                          rows: data.reversed
                              .take(200)
                              .map(
                                (r) => DataRow(
                                  cells: [
                                    DataCell(Text(formatTime(r.timestamp))),
                                    DataCell(
                                      Text(
                                        r.phSensorOk &&
                                                r.ph != null &&
                                                r.ph!.isFinite &&
                                                r.ph! >= 0 &&
                                                r.ph! <= 14
                                            ? r.ph!.toStringAsFixed(2)
                                            : 'อ่านไม่ได้',
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        r.temperatureSensorOk &&
                                                r.temperature != null &&
                                                r.temperature!.isFinite
                                            ? r.temperature!.toStringAsFixed(1)
                                            : 'อ่านไม่ได้',
                                      ),
                                    ),
                                    DataCell(
                                      ToneChip(
                                        label: r.simulated
                                            ? 'จำลอง'
                                            : 'Hardware',
                                      ),
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SummaryValue extends StatelessWidget {
  final String label, value;
  const _SummaryValue(this.label, this.value);
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 4),
      Text(value, style: Theme.of(context).textTheme.titleLarge),
    ],
  );
}

class NotificationsScreen extends StatelessWidget {
  final WaterController controller;
  const NotificationsScreen({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => PageScroll(
    storageKey: 'notifications',
    children: [
      PageHeading(
        title: 'การแจ้งเตือน',
        subtitle: 'เหตุการณ์จากอุปกรณ์และค่าที่อยู่นอกช่วงเป้าหมาย',
        action: ToneChip(
          label: '${controller.unread} ยังไม่ได้อ่าน',
          icon: Icons.mark_email_unread_outlined,
        ),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: controller.unread > 0 ? controller.readAll : null,
            icon: const Icon(Icons.done_all_rounded, size: 19),
            label: const Text('อ่านทั้งหมด'),
          ),
          TextButton.icon(
            onPressed: controller.alerts.isNotEmpty
                ? controller.clearAlerts
                : null,
            icon: const Icon(Icons.delete_outline_rounded, size: 19),
            label: const Text('ล้างประวัติ'),
          ),
        ],
      ),
      const SizedBox(height: 20),
      const InfoNote(
        'แจ้งเตือนเมื่อผิดปกติต่อเนื่อง 3 ครั้ง และผ่าน Cooldown • ทำงานขณะเปิดแอปเท่านั้น',
      ),
      const SizedBox(height: 20),
      if (controller.alerts.isEmpty)
        const Panel(
          title: 'ศูนย์การแจ้งเตือน',
          child: EmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'ยังไม่มีการแจ้งเตือน',
            description: 'เริ่มทดสอบสถานการณ์ได้จาก ตั้งค่า → ระบบจำลอง',
          ),
        ),
      for (final alert in controller.alerts)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: () => controller.readAlert(alert),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color:
                            (alert.read
                                    ? Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant
                                    : const Color(0xFFCF7B16))
                                .withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        alert.read
                            ? Icons.notifications_none_rounded
                            : Icons.notification_important_outlined,
                        size: 21,
                        color: alert.read
                            ? Theme.of(context).colorScheme.onSurfaceVariant
                            : const Color(0xFFCF7B16),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alert.message,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 7),
                          Text(
                            formatTime(alert.timestamp),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              ToneChip(
                                label: alert.simulated
                                    ? 'ข้อมูลจำลอง'
                                    : 'Hardware',
                              ),
                              ToneChip(
                                label: alert.read
                                    ? 'อ่านแล้ว'
                                    : 'ยังไม่ได้อ่าน',
                                icon: alert.read
                                    ? Icons.done_rounded
                                    : Icons.circle_outlined,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );
}

class SettingsScreen extends StatefulWidget {
  final WaterController controller;
  const SettingsScreen({super.key, required this.controller});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late FarmSettings draft;
  final _form = GlobalKey<FormState>();
  late TextEditingController name,
      deviceId,
      phMin,
      phMax,
      tempMin,
      tempMax,
      cooldown;
  bool saving = false;
  int _farmPickerRevision = 0;
  @override
  void initState() {
    super.initState();
    draft = widget.controller.settings.copy();
    name = TextEditingController();
    deviceId = TextEditingController();
    phMin = TextEditingController();
    phMax = TextEditingController();
    tempMin = TextEditingController();
    tempMax = TextEditingController();
    cooldown = TextEditingController();
    _fill();
  }

  void _fill() {
    name.text = draft.deviceName;
    deviceId.text = draft.deviceId;
    phMin.text = '${draft.phMin}';
    phMax.text = '${draft.phMax}';
    tempMin.text = '${draft.temperatureMin}';
    tempMax.text = '${draft.temperatureMax}';
    cooldown.text = '${draft.cooldownSeconds}';
  }

  @override
  void dispose() {
    for (final c in [
      name,
      deviceId,
      phMin,
      phMax,
      tempMin,
      tempMax,
      cooldown,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final next = draft.copy()
      ..deviceName = name.text.trim()
      ..deviceId = deviceId.text.trim()
      ..phMin = double.parse(phMin.text)
      ..phMax = double.parse(phMax.text)
      ..temperatureMin = double.parse(tempMin.text)
      ..temperatureMax = double.parse(tempMax.text)
      ..cooldownSeconds = int.parse(cooldown.text);
    final error = next.validate();
    if (error != null) {
      _message(error);
      return;
    }
    setState(() => saving = true);
    try {
      await widget.controller.saveSettings(next);
      if (mounted) {
        draft = next.copy();
        _message('บันทึกการตั้งค่าแล้ว');
      }
    } on Object {
      if (mounted) _message('บันทึกไม่สำเร็จ โปรดลองอีกครั้ง');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _setDarkMode(bool value) async {
    if (saving) return;
    setState(() {
      saving = true;
      draft.darkMode = value;
    });
    try {
      // Save only the theme; leave other unsaved form fields untouched.
      await widget.controller.saveSettings(
        widget.controller.settings.copy()..darkMode = value,
      );
    } on Object {
      if (mounted) {
        draft.darkMode = widget.controller.settings.darkMode;
        _message('เปลี่ยนธีมไม่สำเร็จ โปรดลองอีกครั้ง');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _number(
    String label,
    TextEditingController c, {
    bool integer = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: c,
      decoration: InputDecoration(labelText: label),
      textInputAction: TextInputAction.next,
      keyboardType: TextInputType.numberWithOptions(
        decimal: !integer,
        signed: true,
      ),
      validator: (v) {
        final n = num.tryParse(v ?? '');
        if (n == null ||
            !n.isFinite ||
            (integer && int.tryParse(v ?? '') == null)) {
          return 'กรุณากรอก${integer ? 'จำนวนเต็ม' : 'ตัวเลข'}ที่ถูกต้อง';
        }
        return null;
      },
    ),
  );
  Future<void> _setFarm(FarmMode? mode) async {
    if (mode == null || saving) return;
    setState(() => saving = true);
    try {
      await widget.controller.saveSettings(
        widget.controller.settings.copy()..selectFarm(mode),
      );
      if (mounted) {
        setState(() {
          draft.selectFarm(mode);
          phMin.text = '${draft.phMin}';
          phMax.text = '${draft.phMax}';
          tempMin.text = '${draft.temperatureMin}';
          tempMax.text = '${draft.temperatureMax}';
        });
      }
    } on Object {
      if (mounted) {
        setState(() => _farmPickerRevision++);
        _message('เปลี่ยนประเภทฟาร์มไม่สำเร็จ');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _reset() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('คืนค่าการตั้งค่าเริ่มต้น?'),
        content: const Text('เกณฑ์ ชื่ออุปกรณ์ และโหมดจะกลับเป็นค่าเริ่มต้น'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('คืนค่า'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => saving = true);
    try {
      await widget.controller.saveSettings(FarmSettings());
      if (mounted) {
        setState(() {
          draft = widget.controller.settings.copy();
          _fill();
        });
      }
    } on Object {
      if (mounted) _message('คืนค่าไม่สำเร็จ');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PageScroll(
    storageKey: 'settings',
    children: [
      const PageHeading(
        title: 'ตั้งค่าอุปกรณ์',
        subtitle: 'ปรับเกณฑ์ การแจ้งเตือน และรูปแบบการใช้งาน',
      ),
      Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Panel(
              title: 'อุปกรณ์และประเภทฟาร์ม',
              icon: Icons.sensors_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: name,
                    maxLength: 60,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'ชื่ออุปกรณ์',
                      prefixIcon: Icon(Icons.edit_outlined, size: 20),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'กรุณาระบุชื่ออุปกรณ์'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: deviceId,
                    enabled: !saving,
                    maxLength: 64,
                    decoration: const InputDecoration(
                      labelText: 'รหัสอุปกรณ์ Firebase',
                      helperText: 'เช่น water_monitor_001',
                      prefixIcon: Icon(Icons.tag_rounded),
                    ),
                    validator: (v) =>
                        RegExp(r'^[A-Za-z0-9_-]{1,64}$')
                            .hasMatch(v?.trim() ?? '')
                        ? null
                        : 'ใช้ A-Z, a-z, 0-9, _ และ - ไม่เกิน 64 ตัว',
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<FarmMode>(
                    initialValue: draft.farmMode,
                    key: ValueKey((draft.farmMode, _farmPickerRevision)),
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'ประเภทฟาร์ม',
                      prefixIcon: Icon(Icons.eco_outlined, size: 20),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: FarmMode.fish,
                        child: Text('ฟาร์มเลี้ยงปลา'),
                      ),
                      DropdownMenuItem(
                        value: FarmMode.hydroponics,
                        child: Text('ไฮโดรโปนิกส์'),
                      ),
                      DropdownMenuItem(
                        value: FarmMode.custom,
                        child: Text('กำหนดเอง'),
                      ),
                    ],
                    onChanged: saving ? null : _setFarm,
                  ),
                  const SizedBox(height: 16),
                  const InfoNote(
                    'เปลี่ยนประเภทฟาร์มจะใช้เกณฑ์ทันที ช่วงค่าเป็นค่าเริ่มต้นสาธิต ปรับให้เหมาะกับชนิดปลาและพืชได้',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Panel(
              title: 'เกณฑ์เป้าหมาย',
              icon: Icons.tune_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ResponsivePair(
                    breakpoint: 550,
                    first: _number('pH ต่ำสุด', phMin),
                    second: _number('pH สูงสุด', phMax),
                  ),
                  const SizedBox(height: 8),
                  ResponsivePair(
                    breakpoint: 550,
                    first: _number('อุณหภูมิต่ำสุด (°C)', tempMin),
                    second: _number('อุณหภูมิสูงสุด (°C)', tempMax),
                  ),
                  Text(
                    'ค่า pH อยู่ระหว่าง 0–14 และค่าต่ำสุดต้องน้อยกว่าค่าสูงสุด',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Panel(
              title: 'การแจ้งเตือน',
              icon: Icons.notifications_none_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('เปิดการแจ้งเตือน'),
                    subtitle: const Text('แจ้งเตือนเหตุการณ์ผิดปกติภายในแอป'),
                    value: draft.notifications,
                    onChanged: saving
                        ? null
                        : (v) => setState(() => draft.notifications = v),
                  ),
                  const SizedBox(height: 20),
                  _number('Cooldown (วินาที)', cooldown, integer: true),
                  const InfoNote(
                    'ลดการแจ้งเตือนซ้ำด้วย Cooldown และข้อมูลผิดปกติต่อเนื่องอย่างน้อย 3 ครั้ง',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Panel(
              title: 'รูปแบบและแหล่งข้อมูล',
              icon: Icons.palette_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Dark Mode'),
                    subtitle: const Text('เปลี่ยนธีมและบันทึกอัตโนมัติทันที'),
                    value: draft.darkMode,
                    onChanged: saving ? null : _setDarkMode,
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Simulation Mode'),
                    subtitle: const Text(
                      'ปิดเพื่ออ่านข้อมูลจาก Firebase ของอุปกรณ์',
                    ),
                    value: draft.simulation,
                    onChanged: saving
                        ? null
                        : (v) => setState(() => draft.simulation = v),
                  ),
                  const SizedBox(height: 16),
                  const InfoNote(
                    'การเปลี่ยนแหล่งข้อมูลจะล้างประวัติและการแจ้งเตือนในหน่วยความจำ เพื่อแยกข้อมูลจำลองออกจากข้อมูลจริง',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: saving ? null : _save,
              icon: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded, size: 20),
              label: Text(saving ? 'กำลังบันทึก…' : 'บันทึกการตั้งค่า'),
            ),
            const SizedBox(height: 10),
            Text(
              'การเปลี่ยนเกณฑ์และตัวเลือกอื่นจะมีผลเมื่อบันทึก',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Card(
        child: ListTile(
          leading: const Icon(Icons.cloud_outlined),
          title: const Text('บัญชีและการเชื่อมต่อ Firebase'),
          subtitle: Text(
            widget.controller.hardware?.signedIn == true
                ? 'บัญชี: ${widget.controller.hardware!.email ?? "Firebase"}'
                : 'ตั้งค่าบัญชีและสิทธิ์เข้าถึงอุปกรณ์',
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () async {
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    FirebaseAccountScreen(controller: widget.controller),
              ),
            );
            if (mounted) {
              setState(
                () => draft.simulation = widget.controller.settings.simulation,
              );
            }
          },
        ),
      ),
      const SizedBox(height: 24),
      Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 12,
          ),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.science_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          title: const Text('ระบบจำลองข้อมูล'),
          subtitle: const Text('ปรับค่าและทดสอบเหตุการณ์ผิดปกติ'),
          trailing: const Icon(Icons.arrow_forward_rounded, size: 20),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SimulationScreen(controller: widget.controller),
            ),
          ),
        ),
      ),
      const SizedBox(height: 20),
      const Panel(
        title: 'เกี่ยวกับแอป • 1.0.0',
        icon: Icons.water_drop_outlined,
        child: Text(
          'Smart Water Monitor\nโครงงานติดตาม pH และอุณหภูมิน้ำด้วย IoT\nการแจ้งเตือนเป็น In-App ขณะเปิดแอป ไม่มี Push Notification\nประวัติจำลองอยู่ระหว่างเปิดแอป Hardware โหลดจาก Firebase เมื่อเชื่อมต่อ การตั้งค่าเก็บในเครื่อง',
        ),
      ),
      const SizedBox(height: 16),
      TextButton.icon(
        onPressed: saving ? null : _reset,
        icon: const Icon(Icons.restart_alt_rounded, size: 19),
        label: const Text('คืนค่าการตั้งค่าเริ่มต้น'),
      ),
    ],
  );
}

class SimulationScreen extends StatelessWidget {
  final WaterController controller;
  const SimulationScreen({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final c = controller;
      return Scaffold(
        appBar: AppBar(title: const Text('ระบบจำลองข้อมูล')),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: PageScroll(
                storageKey: 'simulation',
                children: [
                  PageHeading(
                    title: 'โหมดจำลองข้อมูล',
                    subtitle: 'ทดลองการทำงานของระบบก่อนเชื่อมต่ออุปกรณ์จริง',
                    action: ToneChip(
                      label: c.running ? 'กำลังจำลอง' : 'หยุดการจำลอง',
                      icon: c.running
                          ? Icons.play_circle_outline_rounded
                          : Icons.pause_circle_outline_rounded,
                    ),
                  ),
                  const InfoNote(
                    'ข้อมูลนี้ไม่ใช่ค่าจาก ESP32 จริง ทุกตัวอย่างจะอัปเดต Dashboard ประวัติ และเงื่อนไขแจ้งเตือน',
                    icon: Icons.science_outlined,
                  ),
                  if (!c.settings.simulation)
                    Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: InfoNote(
                        'กรุณาเปิด Simulation Mode และบันทึกในหน้าตั้งค่าก่อน',
                      ),
                    ),
                  const SizedBox(height: 20),
                  ResponsivePair(
                    breakpoint: 700,
                    first: Panel(
                      title: 'ปรับค่า pH',
                      icon: Icons.water_drop_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${c.simulationPh.toStringAsFixed(2)} pH',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                          Slider(
                            value: c.simulationPh,
                            min: 0,
                            max: 14,
                            divisions: 1400,
                            semanticFormatterCallback: (v) =>
                                '${v.toStringAsFixed(2)} pH',
                            label: c.simulationPh.toStringAsFixed(2),
                            onChanged: c.settings.simulation
                                ? (v) => c.setValues(ph: v)
                                : null,
                          ),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [Text('0 pH'), Text('14 pH')],
                          ),
                        ],
                      ),
                    ),
                    second: Panel(
                      title: 'ปรับอุณหภูมิ',
                      icon: Icons.thermostat_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${c.simulationTemperature.toStringAsFixed(1)} °C',
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                          ),
                          Slider(
                            value: c.simulationTemperature,
                            min: 0,
                            max: 60,
                            divisions: 600,
                            semanticFormatterCallback: (v) =>
                                '${v.toStringAsFixed(1)} องศาเซลเซียส',
                            label: c.simulationTemperature.toStringAsFixed(1),
                            onChanged: c.settings.simulation
                                ? (v) => c.setValues(temperature: v)
                                : null,
                          ),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [Text('0 °C'), Text('60 °C')],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Panel(
                    title: 'การส่งข้อมูล',
                    icon: Icons.play_circle_outline_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            FilledButton.icon(
                              onPressed: c.settings.simulation && !c.running
                                  ? c.start
                                  : null,
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: const Text('เริ่มจำลองอัตโนมัติ'),
                            ),
                            OutlinedButton.icon(
                              onPressed: c.running ? c.stop : null,
                              icon: const Icon(Icons.stop_rounded),
                              label: const Text('หยุดการจำลอง'),
                            ),
                            OutlinedButton.icon(
                              onPressed: c.settings.simulation
                                  ? c.sample
                                  : null,
                              icon: const Icon(Icons.send_outlined, size: 18),
                              label: const Text('ส่งตัวอย่าง 1 ครั้ง'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          c.running
                              ? 'กำลังส่งข้อมูลทุก 2 วินาที ตามค่าที่กำหนด'
                              : 'หยุดส่งอัตโนมัติ • ข้อมูลจะล้าสมัยหลัง 15 วินาที',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Panel(
                    title: 'ทดสอบสถานการณ์',
                    icon: Icons.bolt_outlined,
                    child: LayoutBuilder(
                      builder: (context, bounds) {
                        final columns = bounds.maxWidth >= 600
                            ? 3
                            : bounds.maxWidth >= 400
                            ? 2
                            : 1;
                        final width =
                            (bounds.maxWidth - 12 * (columns - 1)) / columns;
                        final scenarios = <(String, String, IconData)>[
                          ('low', 'pH ต่ำผิดปกติ', Icons.south_rounded),
                          ('high', 'pH สูงผิดปกติ', Icons.north_rounded),
                          (
                            'temperature',
                            'อุณหภูมิผิดปกติ',
                            Icons.thermostat_rounded,
                          ),
                          (
                            'offline',
                            'ขาดการเชื่อมต่อ',
                            Icons.wifi_off_rounded,
                          ),
                          (
                            'sensor',
                            'เซนเซอร์ขัดข้อง',
                            Icons.sensors_off_rounded,
                          ),
                          ('normal', 'คืนค่าปกติ', Icons.restart_alt_rounded),
                        ];
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            for (final item in scenarios)
                              SizedBox(
                                width: width,
                                child: OutlinedButton.icon(
                                  onPressed: c.settings.simulation
                                      ? () => c.scenario(item.$1)
                                      : null,
                                  icon: Icon(item.$3, size: 18),
                                  label: Text(
                                    item.$2,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Panel(
                    title: 'วิธีทดสอบการแจ้งเตือน',
                    icon: Icons.help_outline_rounded,
                    child: Text(
                      '1. เริ่มจำลองอัตโนมัติ แล้วเลือกสถานการณ์\n2. รอให้ผิดปกติต่อเนื่อง 3 ตัวอย่าง (ประมาณ 4–6 วินาที) หรือส่งตัวอย่างเพิ่ม\n3. เปิดหน้าแจ้งเตือนเพื่อตรวจสอบเหตุการณ์\n4. คืนค่าปกติและรอ Cooldown ก่อนทดสอบเหตุการณ์เดิมอีกครั้ง\n\nสถานะ Offline ตรวจทุก 1 วินาที ไม่สร้างตัวอย่างข้อมูลเซนเซอร์ระหว่างขาดการเชื่อมต่อ',
                    ),
                  ),
                  if (c.settings.phMin == 0 || c.settings.phMax == 14)
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: InfoNote(
                        'หากเกณฑ์อยู่ที่ขอบ 0 หรือ 14 จะจำลอง pH นอกขอบนั้นไม่ได้',
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
