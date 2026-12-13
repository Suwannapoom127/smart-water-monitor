import 'package:material_ui/material_ui.dart';

import '../services/water_controller.dart';
import '../widgets/design_widgets.dart';
import '../widgets/water_widgets.dart';
import 'registration_screen.dart';

class FirebaseAccountScreen extends StatefulWidget {
  final WaterController controller;
  const FirebaseAccountScreen({super.key, required this.controller});
  @override
  State<FirebaseAccountScreen> createState() => _FirebaseAccountScreenState();
}

class _FirebaseAccountScreenState extends State<FirebaseAccountScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController();
  bool _showPassword = false, _working = false;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.controller.hardware?.message ??
                  'ดำเนินการไม่สำเร็จ กรุณาลองใหม่',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final c = widget.controller, connection = c.hardware;
      final busy = _working || (connection?.busy ?? false);
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'บัญชีและ Firebase',
            style: TextStyle(fontSize: 18),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: PageScroll(
                children: [
                  const PageHeading(
                    title: 'เชื่อมต่ออุปกรณ์ออนไลน์',
                    subtitle:
                        'ลงชื่อเข้าใช้ด้วยบัญชีที่ได้รับสิทธิ์ในอุปกรณ์ของคุณ',
                  ),
                  if (connection?.emulator == true)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 20),
                      child: InfoNote(
                        'Firebase Emulator • ใช้ข้อมูลทดสอบในเครื่อง ไม่ใช่อุปกรณ์จริง',
                      ),
                    ),
                  if (connection?.configured != true)
                    Panel(
                      title: 'เตรียมตั้งค่า Firebase',
                      icon: Icons.cloud_outlined,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            connection?.message ?? 'ยังไม่ได้ตั้งค่า Firebase กรุณาทำตามคู่มือ Phase 3',
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'สร้าง Firebase Project เปิด Email/Password และ Realtime Database แล้วใช้ FlutterFire CLI เพื่อสร้างไฟล์ตั้งค่า ตามคู่มือ docs/FIREBASE_SETUP_TH.md',
                          ),
                          const SizedBox(height: 16),
                          const InfoNote(
                            'Simulation Mode ใช้งานได้ตามปกติระหว่างเตรียม Firebase',
                          ),
                        ],
                      ),
                    )
                  else if (!connection!.signedIn)
                    Panel(
                      title: 'ลงชื่อเข้าใช้',
                      icon: Icons.lock_outline_rounded,
                      child: Form(
                        key: _form,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _email,
                              enabled: !busy,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.username],
                              autocorrect: false,
                              decoration: const InputDecoration(
                                labelText: 'อีเมล',
                                prefixIcon: Icon(Icons.mail_outline_rounded),
                              ),
                              validator: (value) =>
                                  RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                      .hasMatch(value?.trim() ?? '')
                                  ? null
                                  : 'กรุณากรอกอีเมลให้ถูกต้อง',
                            ),
                            const SizedBox(height: 18),
                            TextFormField(
                              controller: _password,
                              enabled: !busy,
                              obscureText: !_showPassword,
                              autocorrect: false,
                              enableSuggestions: false,
                              autofillHints: const [AutofillHints.password],
                              textInputAction: TextInputAction.done,
                              decoration: InputDecoration(
                                labelText: 'รหัสผ่าน',
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                ),
                                suffixIcon: IconButton(
                                  tooltip: _showPassword
                                      ? 'ซ่อนรหัสผ่าน'
                                      : 'แสดงรหัสผ่าน',
                                  onPressed: () => setState(
                                    () => _showPassword = !_showPassword,
                                  ),
                                  icon: Icon(
                                    _showPassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                  ),
                                ),
                              ),
                              validator: (value) =>
                                  value == null || value.isEmpty
                                  ? 'กรุณากรอกรหัสผ่าน'
                                  : null,
                            ),
                            const SizedBox(height: 24),
                            FilledButton.icon(
                              onPressed: busy
                                  ? null
                                  : () {
                                      if (_form.currentState!.validate()) {
                                        _run(() async {
                                          await connection.signIn(
                                            _email.text,
                                            _password.text,
                                          );
                                          _password.clear();
                                        }, 'ลงชื่อเข้าใช้แล้ว');
                                      }
                                    },
                              icon: const Icon(Icons.login_rounded),
                              label: Text(
                                busy ? 'กำลังลงชื่อเข้าใช้…' : 'ลงชื่อเข้าใช้',
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            RegistrationScreen(controller: c),
                                      ),
                                    ),
                              child: const Text('ยังไม่มีบัญชี? สมัครสมาชิก'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Panel(
                      title: 'บัญชีที่ลงชื่อเข้าใช้',
                      icon: Icons.person_outline_rounded,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            connection.email ?? 'บัญชี Firebase',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 16),
                          ToneChip(
                            label: connection.emailVerified
                                ? 'ยืนยันอีเมลแล้ว'
                                : 'รอยืนยันอีเมล',
                            icon: connection.emailVerified
                                ? Icons.verified_outlined
                                : Icons.mail_outline_rounded,
                          ),
                          if (!connection.emailVerified) ...[
                            const SizedBox(height: 16),
                            const Text(
                              'เปิดลิงก์ยืนยันในอีเมล แล้วกลับมากดตรวจสอบอีกครั้งเพื่อเริ่มอ่านข้อมูลอุปกรณ์',
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton(
                              onPressed: busy
                                  ? null
                                  : () => _run(
                                      connection.sendVerification,
                                      'ส่งอีเมลยืนยันแล้ว',
                                    ),
                              child: const Text('ส่งอีเมลยืนยัน'),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: busy
                                  ? null
                                  : () => _run(
                                      connection.refreshUser,
                                      'อัปเดตสถานะบัญชีแล้ว',
                                    ),
                              child: const Text('ตรวจสอบการยืนยันอีเมล'),
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: busy
                                ? null
                                : () =>
                                      _run(connection.signOut, 'ลงชื่อออกแล้ว'),
                            icon: const Icon(Icons.logout_rounded),
                            label: const Text('ลงชื่อออก'),
                          ),
                        ],
                      ),
                    ),
                  if (connection?.message != null &&
                      connection?.configured == true)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: InfoNote(connection!.message!),
                    ),
                  const SizedBox(height: 20),
                  Panel(
                    title: 'แหล่งข้อมูลและอุปกรณ์',
                    icon: Icons.sensors_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('รหัสอุปกรณ์: ${c.settings.deviceId}'),
                        const SizedBox(height: 10),
                        Text(c.hardwareStatus),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed:
                              busy ||
                                  connection?.canRead != true ||
                                  !c.settings.simulation
                              ? null
                              : () => _run(
                                  () => c.saveSettings(
                                    c.settings.copy()..simulation = false,
                                  ),
                                  'เปิด Hardware Mode แล้ว',
                                ),
                          child: const Text('เปิด Hardware Mode'),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: busy || c.settings.simulation
                              ? null
                              : () => _run(
                                  () => c.saveSettings(
                                    c.settings.copy()..simulation = true,
                                  ),
                                  'เปิด Simulation Mode แล้ว',
                                ),
                          child: const Text('ใช้ Simulation Mode'),
                        ),
                        if (!c.settings.simulation) ...[
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: busy ? null : c.retryHardware,
                            child: const Text('ลองเชื่อมต่ออุปกรณ์อีกครั้ง'),
                          ),
                        ],
                        const SizedBox(height: 16),
                        const Text(
                          'เปลี่ยนรหัสอุปกรณ์ได้ในหน้าตั้งค่า ต้องได้รับสิทธิ์จากผู้ดูแลก่อนอ่านข้อมูล การเปลี่ยนแหล่งข้อมูลจะเริ่มประวัติในแอปใหม่',
                        ),
                      ],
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
