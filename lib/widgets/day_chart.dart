import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/i18n.dart';
import '../core/theme.dart';

/// Sales of one bar: a day, or seven days in a long period.
class DayBar {
  const DayBar(this.from, this.to, this.amount);
  final DateTime from;
  final DateTime to;
  final double amount;

  String get label {
    final a = fmtApiDate(apiDate(from)), b = fmtApiDate(apiDate(to));
    return a == b ? a : '$a ${tr('to')} $b';
  }
}

/// One bar for each day from the first to the last date in [amounts]
/// ("2026-12-04" -> amount). Days without sales count as zero. More than 31
/// days are put together by seven, so the bars stay wide enough to see.
List<DayBar> dayBars(Map<String, double> amounts) {
  final byDate = <DateTime, double>{};
  amounts.forEach((k, v) {
    // Only the date: a time or time zone after it must not move the day.
    final d = k.length < 10 ? null : DateTime.tryParse(k.substring(0, 10));
    if (d != null) byDate[DateTime.utc(d.year, d.month, d.day)] = v;
  });
  final dates = byDate.keys.toList()..sort();
  if (dates.isEmpty) return const [];
  final days = dates.last.difference(dates.first).inDays + 1;
  final step = days > 31 ? 7 : 1;
  return [
    for (var i = 0; i < days; i += step)
      DayBar(
        dates.first.add(Duration(days: i)),
        dates.first.add(Duration(days: math.min(i + step, days) - 1)),
        [
          for (var j = i; j < math.min(i + step, days); j++)
            byDate[dates.first.add(Duration(days: j))] ?? 0.0,
        ].fold(0.0, (a, b) => a + b),
      ),
  ];
}

/// Bars side by side, so 30 days take no more room than 7. Tap or slide over
/// the bars to read one; the best one is shown first.
class DayChart extends StatefulWidget {
  const DayChart({super.key, required this.bars});
  final List<DayBar> bars;

  @override
  State<DayChart> createState() => _DayChartState();
}

class _DayChartState extends State<DayChart> {
  static const double _height = 120;
  int? _picked;

  @override
  void didUpdateWidget(DayChart old) {
    super.didUpdateWidget(old);
    if (old.bars != widget.bars) _picked = null;
  }

  @override
  Widget build(BuildContext context) {
    final bars = widget.bars;
    if (bars.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final text = theme.textTheme;
    final scheme = theme.colorScheme;
    final muted = text.bodySmall?.copyWith(color: scheme.onSurfaceVariant);

    var best = 0;
    for (var i = 1; i < bars.length; i++) {
      if (bars[i].amount > bars[best].amount) best = i;
    }
    final max = bars[best].amount;
    final shown = _picked ?? best;
    final bar = bars[shown];

    void pick(double x, double width) {
      final i = (x / width * bars.length).floor().clamp(0, bars.length - 1);
      if (i == _picked) return;
      HapticFeedback.selectionClick();
      setState(() => _picked = i);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _picked == null && max > 0 ? '${tr('Best')}: ${bar.label}' : bar.label,
          style: muted,
        ),
        Text(money(bar.amount), style: text.titleMedium?.tabular),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => pick(d.localPosition.dx, box.maxWidth),
            onHorizontalDragUpdate: (d) =>
                pick(d.localPosition.dx, box.maxWidth),
            child: SizedBox(
              height: _height,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < bars.length; i++)
                    Expanded(
                      child: Container(
                        margin: EdgeInsets.symmetric(
                            horizontal: bars.length > 10 ? 1 : 4),
                        // A day without sales is still a thin line.
                        height: max <= 0
                            ? 2
                            : math.max(2, bars[i].amount / max * _height),
                        decoration: BoxDecoration(
                          color: i == shown
                              ? scheme.primary
                              : scheme.primary.withValues(alpha: 0.35),
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(3)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_short(bars.first.from), style: muted),
            Text(_short(bars.last.to), style: muted),
          ],
        ),
      ],
    );
  }

  String _short(DateTime d) => fmtApiDate(apiDate(d)).substring(0, 5);
}
