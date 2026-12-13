import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/app_theme.dart';
import 'screens/monitor_screens.dart';
import 'services/water_controller.dart';

class WaterApp extends StatelessWidget {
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
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => MaterialApp(
      title: 'Smart Water Monitor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      themeAnimationDuration:
          MediaQuery.maybeOf(context)?.disableAnimations == true
          ? Duration.zero
          : AppTheme.motion,
      themeMode: controller.settings.darkMode
          ? ThemeMode.dark
          : ThemeMode.light,
      home: showSplash
          ? SplashScreen(controller: controller, warning: startupWarning)
          : MonitorShell(controller: controller, warning: startupWarning),
    ),
  );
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
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 650),
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 16 * (1 - value)),
                child: child,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF087E8B), Color(0xFF15B8BC)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.teal.withValues(alpha: .18),
                        blurRadius: 35,
                        offset: const Offset(0, 16),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.water_drop_rounded,
                    size: 58,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Smart Water Monitor',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'IoT Water Monitoring System',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 40),
                const SizedBox(
                  width: 120,
                  child: LinearProgressIndicator(
                    minHeight: 3,
                    borderRadius: BorderRadius.all(Radius.circular(3)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
