import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/water_models.dart';
import '../services/monitoring_service.dart';

Color statusColor(ReadingStatus status) => switch (status) {
  ReadingStatus.normal => const Color(0xFF22C55E),
  ReadingStatus.warning => const Color(0xFFF59E0B),
  ReadingStatus.danger || ReadingStatus.sensorError => const Color(0xFFEF4444),
  ReadingStatus.offline => Colors.grey,
};

class Panel extends StatelessWidget {
  final String title;
  final Widget child;
  final IconData? icon;
  const Panel({super.key, required this.title, required this.child, this.icon});
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    ),
  );
}

class MetricCard extends StatelessWidget {
  final String title, unit, range, detail;
  final double? value;
  final int decimals;
  final ReadingStatus status;
  final IconData icon;
  const MetricCard({
    super.key,
    required this.title,
    required this.unit,
    required this.range,
    required this.detail,
    required this.value,
    required this.decimals,
    required this.status,
    required this.icon,
  });
  @override
  Widget build(BuildContext context) {
    final available =
        status != ReadingStatus.offline && status != ReadingStatus.sensorError;
    return Panel(
      title: title,
      icon: icon,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${available ? value?.toStringAsFixed(decimals) ?? '—' : '—'} $unit',
            style: TextStyle(
              fontSize: 42,
              fontWeight: FontWeight.w700,
              color: statusColor(status),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            MonitoringService.label(status),
            style: TextStyle(
              color: statusColor(status),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          Text('ช่วงเป้าหมาย $range'),
          if (available) Text(detail),
        ],
      ),
    );
  }
}

class PhScale extends StatelessWidget {
  final double? ph;
  const PhScale({super.key, this.ph});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      LayoutBuilder(
        builder: (context, size) => SizedBox(
          height: 30,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: const LinearGradient(
                      colors: [
                        Colors.red,
                        Colors.orange,
                        Colors.yellow,
                        Colors.green,
                        Colors.cyan,
                        Colors.blue,
                        Colors.purple,
                      ],
                    ),
                  ),
                ),
              ),
              if (ph != null)
                Positioned(
                  left: (size.maxWidth - 20) * (ph!.clamp(0, 14) / 14),
                  top: 0,
                  child: const Icon(Icons.arrow_drop_down, size: 20),
                ),
            ],
          ),
        ),
      ),
      const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text('0 • กรด'), Text('7 • กลาง'), Text('14 • ด่าง')],
      ),
    ],
  );
}

class WaterChart extends StatelessWidget {
  final List<WaterReading> readings;
  final bool ph;
  const WaterChart({super.key, required this.readings, required this.ph});
  @override
  Widget build(BuildContext context) {
    final valid = readings.where((r) {
      final v = ph ? r.ph : r.temperature;
      return (ph ? r.phSensorOk : r.temperatureSensorOk) &&
          v != null &&
          v.isFinite &&
          (!ph || (v >= 0 && v <= 14));
    }).toList();
    if (valid.isEmpty) {
      return const SizedBox(
        height: 160,
        child: Center(child: Text('ยังไม่มีข้อมูลการตรวจวัด')),
      );
    }
    final values = valid.map((r) => ph ? r.ph! : r.temperature!).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 170,
          width: double.infinity,
          child: CustomPaint(
            painter: _ChartPainter(
              readings: readings,
              ph: ph,
              color: ph ? const Color(0xFF06B6D4) : const Color(0xFF3B82F6),
              grid: Theme.of(context).dividerColor,
              foreground: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          '${formatTime(valid.first.timestamp)} → ${formatTime(valid.last.timestamp)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        Text(
          'ต่ำสุด ${values.reduce(min).toStringAsFixed(ph ? 2 : 1)}   •   สูงสุด ${values.reduce(max).toStringAsFixed(ph ? 2 : 1)}',
        ),
        if (values.length == 1)
          const Text('มี 1 จุดข้อมูล • เก็บข้อมูลเพิ่มเพื่อดูแนวโน้ม'),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<WaterReading> readings;
  final bool ph;
  final Color color, grid, foreground;
  _ChartPainter({
    required this.readings,
    required this.ph,
    required this.color,
    required this.grid,
    required this.foreground,
  });
  double? value(WaterReading r) {
    final v = ph ? r.ph : r.temperature;
    return (ph ? r.phSensorOk : r.temperatureSensorOk) &&
            v != null &&
            v.isFinite &&
            (!ph || (v >= 0 && v <= 14))
        ? v
        : null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final valid = readings.map(value).whereType<double>().toList();
    if (valid.isEmpty) return;
    final low = ph ? 0.0 : min(0.0, valid.reduce(min) - 2);
    final high = ph ? 14.0 : max(60.0, valid.reduce(max) + 2);
    const left = 34.0;
    final width = max(1.0, size.width - left - 8);
    final height = size.height - 12;
    for (var i = 0; i <= 4; i++) {
      final y = 6 + height * i / 4;
      canvas.drawLine(
        Offset(left, y),
        Offset(size.width, y),
        Paint()..color = grid.withValues(alpha: .25),
      );
      final text = TextPainter(
        text: TextSpan(
          text: (high - (high - low) * i / 4).toStringAsFixed(0),
          style: TextStyle(color: foreground, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(0, y - 6));
    }
    final start = readings.first.timestamp.millisecondsSinceEpoch;
    final span = max(1, readings.last.timestamp.millisecondsSinceEpoch - start);
    Offset? previous;
    DateTime? previousTime;
    for (final r in readings) {
      final v = value(r);
      if (v == null) {
        previous = null;
        previousTime = null;
        continue;
      }
      final point = Offset(
        left + width * (r.timestamp.millisecondsSinceEpoch - start) / span,
        6 + height * (1 - (v - low) / (high - low)),
      );
      if (previous != null &&
          r.timestamp.difference(previousTime!) <=
              MonitoringService.staleAfter) {
        canvas.drawLine(
          previous,
          point,
          Paint()
            ..color = color
            ..strokeWidth = 2.5
            ..strokeCap = StrokeCap.round,
        );
      }
      canvas.drawCircle(point, 3, Paint()..color = color);
      previous = point;
      previousTime = r.timestamp;
    }
  }

  @override
  bool shouldRepaint(covariant _ChartPainter oldDelegate) => true;
}
