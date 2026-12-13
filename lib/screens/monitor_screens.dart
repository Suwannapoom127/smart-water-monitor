import 'package:material_ui/material_ui.dart';

import '../models/water_models.dart';
import '../services/water_controller.dart';
import '../widgets/water_widgets.dart';

class MonitorShell extends StatefulWidget {
  final WaterController controller;
  final String? warning;
  const MonitorShell({super.key, required this.controller, this.warning});
  @override
  State<MonitorShell> createState() => _MonitorShellState();
}

class _MonitorShellState extends State<MonitorShell> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text(
            'Smart Water Monitor',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
          ),
          leading: const Icon(
            Icons.water_drop_rounded,
            color: Color(0xFF06B6D4),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                children: [
                  if (widget.warning != null)
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(widget.warning!),
                    ),
                  if (!c.settings.simulation)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Text(
                          'Hardware Mode • ยังไม่ได้เชื่อมต่อ Firebase / ESP32',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  Expanded(
                    child: switch (index) {
                      0 => DashboardScreen(controller: c),
                      1 => HistoryScreen(controller: c),
                      2 => NotificationsScreen(controller: c),
                      _ => SettingsScreen(controller: c),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (v) => setState(() => index = v),
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'หน้าหลัก',
            ),
            const NavigationDestination(
              icon: Icon(Icons.show_chart),
              label: 'ประวัติ',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: c.unread > 0,
                label: Text('${c.unread}'),
                child: const Icon(Icons.notifications_outlined),
              ),
              label: 'แจ้งเตือน',
            ),
            const NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              label: 'ตั้งค่า',
            ),
          ],
        ),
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Panel(
          title: s.deviceName,
          icon: Icons.sensors,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                c.offline
                    ? 'Offline • ${s.simulation ? 'Simulation' : 'Hardware'}'
                    : s.simulation
                    ? 'Simulation • ได้รับข้อมูลจำลอง'
                    : 'Online • ข้อมูลจริง',
                style: TextStyle(
                  color: c.offline ? Colors.grey : const Color(0xFF0E7490),
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text('อัปเดตล่าสุด ${formatTime(r?.timestamp)}'),
              Text('ประเภทฟาร์ม: ${s.farmLabel}'),
              if (c.offline && r != null)
                const Text('ข้อมูลล่าสุดล้าสมัย จึงไม่แสดงเป็นค่าปัจจุบัน'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, bounds) {
            final cards = [
              MetricCard(
                title: 'ความเป็นกรด–ด่าง',
                unit: 'pH',
                value: r?.ph,
                decimals: 2,
                status: c.phStatus,
                icon: Icons.water_drop_outlined,
                range: '${s.phMin}–${s.phMax}',
                detail: chemical,
              ),
              MetricCard(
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
            ];
            return bounds.maxWidth < 600
                ? Column(
                    children: [cards[0], const SizedBox(height: 16), cards[1]],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: cards[0]),
                      const SizedBox(width: 16),
                      Expanded(child: cards[1]),
                    ],
                  );
          },
        ),
        const SizedBox(height: 16),
        Panel(
          title: 'ระดับค่า pH',
          child: PhScale(ph: phAvailable ? ph : null),
        ),
        const SizedBox(height: 16),
        Panel(
          title: 'แนวโน้ม pH ล่าสุด',
          icon: Icons.insights,
          child: WaterChart(readings: recent, ph: true),
        ),
        const SizedBox(height: 16),
        Panel(
          title: 'แนวโน้มอุณหภูมิล่าสุด',
          icon: Icons.thermostat,
          child: WaterChart(readings: recent, ph: false),
        ),
        const SizedBox(height: 16),
        Panel(
          title: 'การแจ้งเตือนล่าสุด',
          icon: Icons.notifications_active_outlined,
          child: Text(
            c.alerts.isEmpty
                ? 'ยังไม่มีการแจ้งเตือน'
                : '${c.alerts.first.message}\n${formatTime(c.alerts.first.timestamp)}',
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'ประวัติการตรวจวัด',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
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
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('ค่า pH'),
              selected: ph,
              onSelected: (_) => setState(() => ph = true),
            ),
            ChoiceChip(
              label: const Text('อุณหภูมิ'),
              selected: !ph,
              onSelected: (_) => setState(() => ph = false),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Panel(
          title: ph ? 'กราฟ pH' : 'กราฟอุณหภูมิ (°C)',
          child: WaterChart(readings: data, ph: ph),
        ),
        const SizedBox(height: 16),
        Panel(
          title: 'สรุปช่วงที่เลือก',
          child: Text(
            values.isEmpty
                ? 'ยังไม่มีข้อมูลที่อ่านค่าได้'
                : 'เฉลี่ย ${(values.reduce((a, b) => a + b) / values.length).toStringAsFixed(digits)} ${ph ? 'pH' : '°C'} • ${values.length} ค่า\nไม่นับข้อมูลเซนเซอร์ขัดข้อง',
          ),
        ),
        const SizedBox(height: 16),
        if (data.isEmpty)
          const Panel(
            title: 'ยังไม่มีประวัติ',
            child: Text('โหมด Hardware ต้องเชื่อมต่อแหล่งข้อมูลจริงก่อน'),
          )
        else
          Panel(
            title: 'ตารางประวัติ • ${data.length} รายการ',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'แสดงล่าสุดไม่เกิน 200 รายการ • กราฟและสถิติใช้ข้อมูลทั้งหมดในช่วงที่เลือก',
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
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
                                Text(r.simulated ? 'จำลอง' : 'Hardware'),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  final WaterController controller;
  const NotificationsScreen({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('การแจ้งเตือน', style: Theme.of(context).textTheme.headlineSmall),
      Wrap(
        spacing: 8,
        children: [
          TextButton.icon(
            onPressed: controller.readAll,
            icon: const Icon(Icons.done_all),
            label: const Text('อ่านทั้งหมด'),
          ),
          TextButton.icon(
            onPressed: controller.clearAlerts,
            icon: const Icon(Icons.delete_outline),
            label: const Text('ล้างประวัติ'),
          ),
        ],
      ),
      const Text(
        'แจ้งเตือนเมื่อผิดปกติต่อเนื่อง 3 ครั้ง และผ่าน Cooldown • ทำงานขณะเปิดแอปเท่านั้น',
      ),
      const SizedBox(height: 16),
      if (controller.alerts.isEmpty)
        const Panel(
          title: 'ยังไม่มีการแจ้งเตือน',
          child: Text('เริ่มทดสอบสถานการณ์ได้จาก ตั้งค่า → ระบบจำลอง'),
        ),
      for (final alert in controller.alerts)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Card(
            child: ListTile(
              isThreeLine: true,
              leading: Icon(
                alert.read
                    ? Icons.notifications_none
                    : Icons.notification_important,
                color: alert.read ? Colors.grey : Colors.orange,
              ),
              title: Text(alert.message),
              subtitle: Text(
                '${formatTime(alert.timestamp)}\n${alert.simulated ? 'ข้อมูลจำลอง' : 'Hardware'} • ${alert.read ? 'อ่านแล้ว' : 'ยังไม่ได้อ่าน'}',
              ),
              onTap: () => controller.readAlert(alert),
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
  late TextEditingController name, phMin, phMax, tempMin, tempMax, cooldown;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    draft = widget.controller.settings.copy();
    name = TextEditingController();
    phMin = TextEditingController();
    phMax = TextEditingController();
    tempMin = TextEditingController();
    tempMax = TextEditingController();
    cooldown = TextEditingController();
    _fill();
  }

  void _fill() {
    name.text = draft.deviceName;
    phMin.text = '${draft.phMin}';
    phMax.text = '${draft.phMax}';
    tempMin.text = '${draft.temperatureMin}';
    tempMax.text = '${draft.temperatureMax}';
    cooldown.text = '${draft.cooldownSeconds}';
  }

  @override
  void dispose() {
    for (final c in [name, phMin, phMax, tempMin, tempMax, cooldown]) {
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
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('ตั้งค่าอุปกรณ์', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 16),
      Form(
        key: _form,
        child: Panel(
          title: 'อุปกรณ์และเกณฑ์เป้าหมาย',
          icon: Icons.tune,
          child: Column(
            children: [
              TextFormField(
                controller: name,
                maxLength: 60,
                decoration: const InputDecoration(labelText: 'ชื่ออุปกรณ์'),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'กรุณาระบุชื่ออุปกรณ์'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<FarmMode>(
                initialValue: draft.farmMode,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'ประเภทฟาร์ม'),
                items: const [
                  DropdownMenuItem(
                    value: FarmMode.fish,
                    child: Text('🐟 ฟาร์มเลี้ยงปลา'),
                  ),
                  DropdownMenuItem(
                    value: FarmMode.hydroponics,
                    child: Text('🌱 ไฮโดรโปนิกส์'),
                  ),
                  DropdownMenuItem(
                    value: FarmMode.custom,
                    child: Text('กำหนดเอง'),
                  ),
                ],
                onChanged: saving
                    ? null
                    : (v) async {
                        if (v == null) return;
                        final next = widget.controller.settings.copy()
                          ..selectFarm(v);
                        try {
                          await widget.controller.saveSettings(next);
                          if (mounted) {
                            setState(() {
                              draft.selectFarm(v);
                              phMin.text = '${draft.phMin}';
                              phMax.text = '${draft.phMax}';
                              tempMin.text = '${draft.temperatureMin}';
                              tempMax.text = '${draft.temperatureMax}';
                            });
                          }
                        } on Object {
                          if (mounted) _message('เปลี่ยนประเภทฟาร์มไม่สำเร็จ');
                        }
                      },
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'เปลี่ยนประเภทฟาร์มจะใช้เกณฑ์ทันที ช่วงค่าเป็นค่าเริ่มต้นสาธิต ปรับให้เหมาะกับชนิดปลาและพืชได้',
                ),
              ),
              _number('pH ต่ำสุด', phMin),
              _number('pH สูงสุด', phMax),
              _number('อุณหภูมิต่ำสุด (°C)', tempMin),
              _number('อุณหภูมิสูงสุด (°C)', tempMax),
              _number('Cooldown (วินาที)', cooldown, integer: true),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('เปิดการแจ้งเตือน'),
                value: draft.notifications,
                onChanged: (v) => setState(() => draft.notifications = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Dark Mode'),
                value: draft.darkMode,
                onChanged: saving ? null : _setDarkMode,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Simulation Mode'),
                subtitle: const Text(
                  'ปิดเพื่อใช้ Hardware Mode (ยังไม่เชื่อมต่อ)',
                ),
                value: draft.simulation,
                onChanged: (v) => setState(() => draft.simulation = v),
              ),
              const Text(
                'การเปลี่ยนแหล่งข้อมูลจะล้างประวัติและการแจ้งเตือนในหน่วยความจำ เพื่อแยกข้อมูลจำลองออกจากข้อมูลจริง',
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: saving ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(saving ? 'กำลังบันทึก…' : 'บันทึกการตั้งค่า'),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      Card(
        child: ListTile(
          leading: const Icon(Icons.science_outlined),
          title: const Text('ระบบจำลองข้อมูล'),
          subtitle: const Text('ปรับค่าและทดสอบเหตุการณ์ผิดปกติ'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => SimulationScreen(controller: widget.controller),
            ),
          ),
        ),
      ),
      TextButton(
        onPressed: saving
            ? null
            : () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('คืนค่าการตั้งค่าเริ่มต้น?'),
                    content: const Text(
                      'เกณฑ์ ชื่ออุปกรณ์ และโหมดจะกลับเป็นค่าเริ่มต้น',
                    ),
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
                if (confirm != true) return;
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
                }
              },
        child: const Text('คืนค่าการตั้งค่าเริ่มต้น'),
      ),
      const Panel(
        title: 'เกี่ยวกับแอป • 1.0.0',
        child: Text(
          'Smart Water Monitor\nโครงงานติดตาม pH และอุณหภูมิน้ำด้วย IoT\nการแจ้งเตือนเป็น In-App ขณะเปิดแอป ไม่มี Push Notification\nประวัติเก็บระหว่างเปิดแอป การตั้งค่าเก็บไว้ในเครื่อง',
        ),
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
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'โหมดจำลองข้อมูล',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'ข้อมูลนี้ไม่ใช่ค่าจาก ESP32 จริง ทุกตัวอย่างจะอัปเดต Dashboard ประวัติ และเงื่อนไขแจ้งเตือน',
                  ),
                  if (!c.settings.simulation)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'กรุณาเปิด Simulation Mode และบันทึกในหน้าตั้งค่าก่อน',
                      ),
                    ),
                  const SizedBox(height: 16),
                  Panel(
                    title: 'กำหนดค่าจำลอง',
                    icon: Icons.science,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('pH ${c.simulationPh.toStringAsFixed(2)}'),
                        Slider(
                          value: c.simulationPh,
                          min: 0,
                          max: 14,
                          divisions: 1400,
                          label: c.simulationPh.toStringAsFixed(2),
                          onChanged: c.settings.simulation
                              ? (v) => c.setValues(ph: v)
                              : null,
                        ),
                        Text(
                          'อุณหภูมิ ${c.simulationTemperature.toStringAsFixed(1)} °C',
                        ),
                        Slider(
                          value: c.simulationTemperature,
                          min: 0,
                          max: 60,
                          divisions: 600,
                          label: c.simulationTemperature.toStringAsFixed(1),
                          onChanged: c.settings.simulation
                              ? (v) => c.setValues(temperature: v)
                              : null,
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: c.settings.simulation && !c.running
                                  ? c.start
                                  : null,
                              icon: const Icon(Icons.play_arrow),
                              label: const Text('เริ่มจำลองอัตโนมัติ'),
                            ),
                            OutlinedButton.icon(
                              onPressed: c.running ? c.stop : null,
                              icon: const Icon(Icons.stop),
                              label: const Text('หยุดการจำลอง'),
                            ),
                            OutlinedButton(
                              onPressed: c.settings.simulation
                                  ? c.sample
                                  : null,
                              child: const Text('ส่งตัวอย่าง 1 ครั้ง'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          c.running
                              ? 'กำลังส่งข้อมูลทุก 2 วินาที ตามค่าที่กำหนด'
                              : 'หยุดส่งอัตโนมัติ • ข้อมูลจะล้าสมัยหลัง 15 วินาที',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    title: 'ทดสอบสถานการณ์',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 10,
                      children: [
                        for (final entry in {
                          'low': 'pH ต่ำผิดปกติ',
                          'high': 'pH สูงผิดปกติ',
                          'temperature': 'อุณหภูมิผิดปกติ',
                          'offline': 'ขาดการเชื่อมต่อ',
                          'sensor': 'เซนเซอร์ขัดข้อง',
                          'normal': 'คืนค่าปกติ',
                        }.entries)
                          OutlinedButton(
                            onPressed: c.settings.simulation
                                ? () => c.scenario(entry.key)
                                : null,
                            child: Text(entry.value),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'วิธีทดสอบ: เริ่มจำลองอัตโนมัติ แล้วเลือกสถานการณ์ รอให้ผิดปกติต่อเนื่อง 3 ตัวอย่าง (ประมาณ 4–6 วินาที) หรือกดส่งตัวอย่างเพิ่ม เมื่อคืนค่าปกติแล้วจึงทดสอบซ้ำได้หลัง Cooldown\nสถานะ Offline ตรวจทุก 1 วินาที ไม่สร้างตัวอย่างข้อมูลเซนเซอร์ปลอมระหว่างขาดการเชื่อมต่อ',
                  ),
                  if (c.settings.phMin == 0 || c.settings.phMax == 14)
                    const Text(
                      'หากเกณฑ์อยู่ที่ขอบ 0 หรือ 14 จะจำลอง pH นอกขอบนั้นไม่ได้',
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
