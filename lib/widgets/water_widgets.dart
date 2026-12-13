import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/water_models.dart';
import '../services/monitoring_service.dart';
import 'design_widgets.dart';

Color statusColor(ReadingStatus status, [BuildContext? context]) {
  final dark =
      context != null && Theme.of(context).brightness == Brightness.dark;
  return switch (status) {
    ReadingStatus.normal =>
      dark ? const Color(0xFF6EE7B7) : const Color(0xFF087F5B),
    ReadingStatus.warning =>
      dark ? const Color(0xFFFCD34D) : const Color(0xFF946200),
    ReadingStatus.danger || ReadingStatus.sensorError =>
      dark ? const Color(0xFFFCA5A5) : const Color(0xFFCB3949),
    ReadingStatus.offline =>
      dark ? const Color(0xFFA1B5C1) : const Color(0xFF647985),
  };
}

class Panel extends StatelessWidget {
  final String title;
  final Widget child;
  final IconData? icon;
  final Widget? trailing;
  const Panel({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.trailing,
  });
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 360 ? 18 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary
                        .withValues(alpha: .07),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ],
          ),
          const SizedBox(height: 20),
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
    final color = statusColor(status, context);
    final metric =
        '${available ? value?.toStringAsFixed(decimals) ?? '—' : '—'} $unit';
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .025),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 360 ? 18 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .09),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 23),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Align(
            alignment: Alignment.centerLeft,
            child: AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              child: FittedBox(
                key: ValueKey(metric),
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  metric,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    fontSize: 46,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    letterSpacing: -1.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: color,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          ToneChip(
            label: MonitoringService.label(status),
            color: color,
            icon: switch (status) {
              ReadingStatus.normal => Icons.check_circle_outline_rounded,
              ReadingStatus.warning => Icons.visibility_outlined,
              ReadingStatus.offline => Icons.wifi_off_rounded,
              _ => Icons.error_outline_rounded,
            },
          ),
          const SizedBox(height: 18),
          Text(
            'ช่วงเป้าหมาย $range',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (available) ...[
            const SizedBox(height: 4),
            Text(detail, style: Theme.of(context).textTheme.bodySmall),
          ],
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
          height: 32,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFEF6464),
                        Color(0xFFF4AD5A),
                        Color(0xFFDBCE65),
                        Color(0xFF6ABF92),
                        Color(0xFF3DADCC),
                        Color(0xFF7185DA),
                        Color(0xFFAB72CE),
                      ],
                    ),
                  ),
                ),
              ),
              if (ph != null)
                AnimatedPositioned(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 250),
                  left: (size.maxWidth - 22) * (ph!.clamp(0, 14) / 14),
                  top: 0,
                  child: Icon(
                    Icons.arrow_drop_down_rounded,
                    size: 22,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 10),
      DefaultTextStyle(
        style: Theme.of(context).textTheme.bodySmall!
            .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text('0 • กรด')),
            Expanded(child: Text('7 • กลาง', textAlign: TextAlign.center)),
            Expanded(child: Text('14 • ด่าง', textAlign: TextAlign.right)),
          ],
        ),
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
      return const EmptyState(
        icon: Icons.show_chart_rounded,
        title: 'ยังไม่มีข้อมูลการตรวจวัด',
        description: 'กราฟจะแสดงเมื่อได้รับตัวอย่างข้อมูลที่อ่านค่าได้',
      );
    }
    final values = valid.map((r) => ph ? r.ph! : r.temperature!).toList();
    final color = ph
        ? Theme.of(context).colorScheme.primary
        : const Color(0xFF6091E7);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 185,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _ChartPainter(
                readings: readings,
                ph: ph,
                color: color,
                grid: Theme.of(context).dividerColor,
                foreground: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ToneChip(
              label: 'ต่ำสุด ${values.reduce(min).toStringAsFixed(ph ? 2 : 1)}',
              color: color,
            ),
            ToneChip(
              label: 'สูงสุด ${values.reduce(max).toStringAsFixed(ph ? 2 : 1)}',
              color: color,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '${formatTime(valid.first.timestamp)} → ${formatTime(valid.last.timestamp)}',
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        if (values.length == 1)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'มี 1 จุดข้อมูล • เก็บข้อมูลเพิ่มเพื่อดูแนวโน้ม',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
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
