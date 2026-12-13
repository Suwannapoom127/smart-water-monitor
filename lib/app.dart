import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'screens/monitor_screens.dart';
import 'services/water_controller.dart';

class WaterApp extends StatefulWidget {
  final WaterController controller;
  final String? startupWarning;
  final bool showSplash;
  const WaterApp({
    super.key,
    required this.controller,
    this.startupWarning,
    this.showSplash = true,
  });
  @override
  State<WaterApp> createState() => _WaterAppState();
}

class _WaterAppState extends State<WaterApp> {
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) => MaterialApp(
      title: 'Smart Water Monitor',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: widget.controller.settings.darkMode
          ? ThemeMode.dark
          : ThemeMode.light,
      home: widget.showSplash
          ? SplashScreen(
              controller: widget.controller,
              warning: widget.startupWarning,
            )
          : MonitorShell(
              controller: widget.controller,
              warning: widget.startupWarning,
            ),
    ),
  );
  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0E7490),
        brightness: brightness,
      ),
      scaffoldBackgroundColor: Color(dark ? 0xFF0F172A : 0xFFF0F9FF),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        filled: true,
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  final WaterController controller;
  final String? warning;
  const SplashScreen({super.key, required this.controller, this.warning});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => MonitorShell(
              controller: widget.controller,
              warning: widget.warning,
            ),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.water_drop_rounded, size: 88, color: Color(0xFF06B6D4)),
            SizedBox(height: 20),
            Text(
              'Smart Water Monitor',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            Text('IoT Water Monitoring System'),
            SizedBox(height: 32),
            CircularProgressIndicator(),
          ],
        ),
      ),
    ),
  );
}
