import 'package:material_ui/material_ui.dart';

import '../models/water_models.dart';
import '../services/water_controller.dart';

class RegistrationScreen extends StatefulWidget {
  final WaterController controller;
  const RegistrationScreen({super.key, required this.controller});
  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController(),
      farm = TextEditingController();
  FarmMode mode = FarmMode.fish;
  bool busy = false;

  @override
  void dispose() {
    for (final controller in [name, email, password, confirm, farm]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate() || busy) return;
    setState(() => busy = true);
    final connection = widget.controller.hardware!;
    try {
      await connection.register(email.text, password.text, name.text);
      final next = widget.controller.settings.copy()..selectFarm(mode);
      if (farm.text.trim().isNotEmpty) next.deviceName = farm.text.trim();
      try {
        await widget.controller.saveSettings(next);
      } on Object {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'สร้างบัญชีแล้ว แต่บันทึกการตั้งค่าในเครื่องไม่สำเร็จ',
              ),
            ),
          );
        }
      }
      try {
        await connection.sendVerification();
      } on Object {
        // The account exists even if sending email fails. The account screen offers retry.
      }
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              connection.message ?? 'สมัครสมาชิกไม่สำเร็จ กรุณาลองอีกครั้ง',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('สมัครสมาชิก')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.water_drop_rounded,
                    size: 50,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Smart Water Monitor',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'สร้างบัญชีเพื่อเริ่มต้นตรวจวัดคุณภาพน้ำ',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'สมัครสมาชิก',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 18),
                          TextFormField(
                            controller: name,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'ชื่อ-นามสกุล',
                              hintText: 'กรอกชื่อ-นามสกุล',
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'กรุณากรอกชื่อ'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: email,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            decoration: const InputDecoration(
                              labelText: 'อีเมล',
                              hintText: 'example@email.com',
                            ),
                            validator: (v) =>
                                RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                    .hasMatch(v?.trim() ?? '')
                                ? null
                                : 'กรุณากรอกอีเมลให้ถูกต้อง',
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: password,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'รหัสผ่าน',
                              helperText: 'อย่างน้อย 6 ตัวอักษร',
                            ),
                            validator: (v) => (v?.length ?? 0) < 6
                                ? 'รหัสผ่านต้องมีอย่างน้อย 6 ตัวอักษร'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: confirm,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'ยืนยันรหัสผ่าน',
                            ),
                            validator: (v) =>
                                v != password.text ? 'รหัสผ่านไม่ตรงกัน' : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: farm,
                            decoration: const InputDecoration(
                              labelText: 'ชื่อฟาร์ม (ไม่บังคับ)',
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text('ประเภทการใช้งาน'),
                          DropdownButtonFormField<FarmMode>(
                            initialValue: mode,
                            items: const [
                              DropdownMenuItem(
                                value: FarmMode.fish,
                                child: Text('ฟาร์มเลี้ยงปลา'),
                              ),
                              DropdownMenuItem(
                                value: FarmMode.hydroponics,
                                child: Text('ฟาร์มไฮโดรโปนิกส์'),
                              ),
                              DropdownMenuItem(
                                value: FarmMode.custom,
                                child: Text('กำหนดเอง'),
                              ),
                            ],
                            onChanged: busy
                                ? null
                                : (v) => setState(() => mode = v!),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'ชื่อฟาร์มและประเภทการใช้งานบันทึกในเครื่อง การเข้าถึงอุปกรณ์ต้องได้รับสิทธิ์จากผู้ดูแล',
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: busy ? null : submit,
                            child: Text(
                              busy ? 'กำลังสมัครสมาชิก…' : 'สมัครสมาชิก',
                            ),
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => Navigator.pop(context),
                            child: const Text('มีบัญชีอยู่แล้ว? เข้าสู่ระบบ'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
