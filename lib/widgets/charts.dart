import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/format.dart';

/// شريحة في الرسم الدائري.
class DonutSlice {
  final int value;
  final Color color;
  final String label;

  const DonutSlice(this.value, this.color, this.label);
}

/// رسم دائري (Donut) مخصص — تحكم كامل بالاتجاه والألوان والوسيط.
class DonutChart extends StatelessWidget {
  final List<DonutSlice> slices;
  final String centerLabel;
  final String centerValue;

  const DonutChart({
    super.key,
    required this.slices,
    required this.centerLabel,
    required this.centerValue,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 220,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _DonutPainter(slices, v)),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(centerValue,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 2),
                Text(centerLabel,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.outline)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSlice> slices;
  final double progress;

  _DonutPainter(this.slices, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    var total = 0.0;
    for (final s in slices) {
      total += s.value;
    }
    if (total <= 0 || slices.isEmpty) return;

    final thickness = 26.0;
    final side = math.min(size.width, size.height);
    final radius = (side - thickness) / 2 - 4;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);

    final gap = slices.length > 1 ? 0.028 : 0.0;
    var start = -math.PI / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.butt;

    for (final s in slices) {
      final sweep = (s.value / total) * 2 * math.pi * progress;
      final drawable = math.max(sweep - gap, 0.001);
      paint.color = s.color;
      canvas.drawArc(rect, start, drawable, false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.slices != slices || old.progress != progress;
}

/// شهر واحد في رسم الأعمدة.
class BarMonth {
  final String label;
  final int incomeCents;
  final int expenseCents;

  const BarMonth(this.label, this.incomeCents, this.expenseCents);
}

/// أعمدة دخل/مصروف لآخر الأشهر — الأحدث على اليسار في LTR وعلى اليمين في RTL.
class MonthlyBarsChart extends StatelessWidget {
  final List<BarMonth> months;
  final String incomeLabel;
  final String expenseLabel;
  final String Function(int cents) compact;

  const MonthlyBarsChart({
    super.key,
    required this.months,
    required this.incomeLabel,
    required this.expenseLabel,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Column(
      children: [
        SizedBox(
          height: 180,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => CustomPaint(
              painter: _BarsPainter(months, v, isRtl, theme, compact),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _LegendDot(color: const Color(0xFF2E9E5B), label: incomeLabel),
            const SizedBox(width: 18),
            _LegendDot(color: const Color(0xFFE05252), label: expenseLabel),
          ],
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label, style: theme.textTheme.bodySmall),
    ]);
  }
}

class _BarsPainter extends CustomPainter {
  final List<BarMonth> months;
  final double progress;
  final bool rtl;
  final ThemeData theme;
  final String Function(int) compact;

  _BarsPainter(this.months, this.progress, this.rtl, this.theme, this.compact);

  @override
  void paint(Canvas canvas, Size size) {
    if (months.isEmpty) return;
    var maxVal = 0.0;
    for (final m in months) {
      maxVal = math.max(maxVal, math.max(m.incomeCents, m.expenseCents) / 100);
    }
    if (maxVal <= 0) maxVal = 1;

    const labelSpace = 22.0;
    const valueSpace = 16.0;
    final chartHeight = size.height - labelSpace - valueSpace;
    final slot = size.width / months.length;
    const barWidth = 12.0;
    const gap = 4.0;

    for (var i = 0; i < months.length; i++) {
      final m = months[i];
      // في RTL: أول شهر (الأقدم) يظهر في أقصى اليمين.
      final slotIndex = rtl ? months.length - 1 - i : i;
      final slotStart = slotIndex * slot;
      final centerX = slotStart + slot / 2;

      final inH = (m.incomeCents / 100) / maxVal * chartHeight * progress;
      final exH = (m.expenseCents / 100) / maxVal * chartHeight * progress;
      final baseY = size.height - labelSpace;

      if (inH > 0) {
        _bar(canvas, Rect.fromLTWH(
            centerX - barWidth - gap / 2, baseY - inH, barWidth, inH), const Color(0xFF2E9E5B));
      }
      if (exH > 0) {
        _bar(canvas, Rect.fromLTWH(
            centerX + gap / 2, baseY - exH, barWidth, exH), const Color(0xFFE05252));
      }

      _text(canvas, m.label, Offset(centerX, baseY + labelSpace / 2),
          theme.textTheme.bodySmall!.copyWith(color: theme.colorScheme.outline));

      final higher = math.max(inH, exH);
      if (higher > 0 && i == _maxIndex()) {
        _text(
            canvas,
            compact(m.expenseCents),
            Offset(centerX, baseY - higher - valueSpace / 2),
            theme.textTheme.bodySmall!
                .copyWith(color: theme.colorScheme.outline, fontSize: 9));
      }
    }
  }

  int _maxIndex() {
    var idx = 0;
    var maxV = -1;
    for (var i = 0; i < months.length; i++) {
      final v = math.max(months[i].incomeCents, months[i].expenseCents);
      if (v > maxV) {
        maxV = v;
        idx = i;
      }
    }
    return idx;
  }

  void _bar(Canvas canvas, Rect r, Color color) {
    final radius = Radius.circular(r.width / 2.5);
    canvas.drawRRect(
        RRect.fromRectAndCorners(r, topLeft: radius, topRight: radius),
        Paint()..color = color);
  }

  void _text(Canvas canvas, String text, Offset center, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout(maxWidth: 60);
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.months != months || old.progress != progress || old.rtl != rtl;
}

/// خط الصرف اليومي خلال الشهر.
class DailyLineChart extends StatelessWidget {
  final List<int> dailyValues;
  final String Function(int cents) compact;

  const DailyLineChart({
    super.key,
    required this.dailyValues,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return SizedBox(
      height: 170,
      child: CustomPaint(
        painter: _LinePainter(dailyValues, isRtl, theme, compact),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<int> values;
  final bool rtl;
  final ThemeData theme;
  final String Function(int) compact;

  _LinePainter(this.values, this.rtl, this.theme, this.compact);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const labelSpace = 18.0;
    final chartHeight = size.height - labelSpace;
    var maxV = 0.0;
    for (final v in values) {
      maxV = math.max(maxV, v / 100);
    }
    if (maxV <= 0) maxV = 1;

    final stepX = size.width / (values.length - 1 > 0 ? values.length - 1 : 1);

    Offset pointOf(int i) {
      final xLogical = i * stepX;
      final x = rtl ? size.width - xLogical : xLogical;
      final y = chartHeight - (values[i] / 100) / maxV * (chartHeight - 8);
      return Offset(x, y);
    }

    // خطوط شبكة أفقية خفيفة.
    final grid = Paint()
      ..color = theme.colorScheme.outlineVariant.withOpacity(0.4)
      ..strokeWidth = 0.7;
    for (var g = 1; g <= 3; g++) {
      final y = chartHeight * g / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    // المسار + تعبئة متدرجة.
    final path = Path()..moveTo(pointOf(0).dx, pointOf(0).dy);
    for (var i = 1; i < values.length; i++) {
      final p = pointOf(i);
      final prev = pointOf(i - 1);
      final midX = (prev.dx + p.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, p.dy, p.dx, p.dy);
    }
    final fill = Path.from(path)
      ..lineTo(rtl ? size.width : 0, chartHeight)
      ..lineTo(rtl ? 0 : size.width, chartHeight)
      ..close();
    canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.primary.withOpacity(0.22),
              theme.colorScheme.primary.withOpacity(0.02),
            ],
          ).createShader(Rect.fromLTWH(0, 0, size.width, chartHeight)));
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = theme.colorScheme.primary
          ..strokeCap = StrokeCap.round);

    // نقطة أعلى قيمة + قيمتها.
    var maxIdx = 0;
    for (var i = 0; i < values.length; i++) {
      if (values[i] > values[maxIdx]) maxIdx = i;
    }
    if (values[maxIdx] > 0) {
      final p = pointOf(maxIdx);
      canvas.drawCircle(p, 4, Paint()..color = theme.colorScheme.primary);
      canvas.drawCircle(
          p, 7, Paint()..color = theme.colorScheme.primary.withOpacity(0.25));
      _text(canvas, compact(values[maxIdx]), Offset(p.dx, p.dy - 12),
          theme.textTheme.bodySmall!.copyWith(fontSize: 9));
    }

    // تسميات الأيام (بلا تكرار وبلا تجاوز النطاق).
    final marks = <int>{0, 4, 9, 14, 19, 24, values.length - 1}
        .where((i) => i >= 0 && i < values.length)
        .toList()
      ..sort();
    for (final i in marks) {
      _text(canvas, '${i + 1}', Offset(pointOf(i).dx, chartHeight + labelSpace / 2),
          theme.textTheme.bodySmall!.copyWith(fontSize: 9, color: theme.colorScheme.outline));
    }
  }

  void _text(Canvas canvas, String text, Offset center, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.rtl,
      maxLines: 1,
    )..layout(maxWidth: 60);
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.values != values || old.rtl != rtl;
}
