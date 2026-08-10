import 'package:flutter/material.dart';
import 'package:dashboard_pasien/models/daily_count.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

/// Simple vertical bar chart for the last 7 days of patient counts.
class WeeklyBarChart extends StatelessWidget {
  final List<DailyCount> counts;

  const WeeklyBarChart({super.key, required this.counts});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final maxCount = counts.fold<int>(1, (m, c) => c.count > m ? c.count : m);
    const maxBarHeight = 56.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final c in counts)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${c.count}',
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    key: ValueKey(
                      'bar-${AppDateUtils.formatForApi(c.date)}',
                    ),
                    height: maxBarHeight * (c.count / maxCount),
                    width: 14,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppDateUtils.formatForDisplayShort(c.date),
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
