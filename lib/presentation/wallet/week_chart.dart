import 'package:flutter/material.dart';

import '../../app/app_theme.dart';

/// Spending per weekday. Tap a day to read its amount; today is preselected.
class WeekChart extends StatefulWidget {
  final Map<int, double> days; // 1 = Monday
  final String Function(num) money;

  const WeekChart({super.key, required this.days, required this.money});

  @override
  State<WeekChart> createState() => _WeekChartState();
}

class _WeekChartState extends State<WeekChart> {
  static const _short = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _long = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday'
  ];
  static const double _plotHeight = 96;

  int _selected = DateTime.now().weekday;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final max = widget.days.values.fold<double>(0, (a, b) => a > b ? a : b);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
            '${_long[_selected - 1]}: ${widget.money(widget.days[_selected] ?? 0)}',
            style: TextStyle(fontSize: 13, color: c.sub)),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var day = 1; day <= 7; day++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: day == _selected,
                  label:
                      '${_long[day - 1]}, ${widget.money(widget.days[day] ?? 0)}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selected = day),
                    child: Column(
                      children: [
                        Container(
                          height: _plotHeight,
                          alignment: Alignment.bottomCenter,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOut,
                            width: 18,
                            // Empty days keep a hairline so the axis is readable.
                            height: max == 0
                                ? 2
                                : (_plotHeight * (widget.days[day] ?? 0) / max)
                                    .clamp(2, _plotHeight),
                            decoration: BoxDecoration(
                              color: (widget.days[day] ?? 0) == 0
                                  ? c.sub.withValues(alpha: 0.35)
                                  : AppTheme.purple.withValues(
                                      alpha: day == _selected ? 1 : 0.55),
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4)),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(_short[day - 1],
                            maxLines: 1,
                            style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: day == _selected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: day == _selected ? c.text : c.sub)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
