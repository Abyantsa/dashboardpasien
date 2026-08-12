import 'package:flutter/material.dart';
import 'package:dashboard_pasien/models/patient.dart';

/// Colored chip showing a patient's queue status.
class StatusChip extends StatelessWidget {
  final QueueStatus status;

  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = Color(status.colorValue);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: base.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: _readableText(base, isDark),
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  /// Blends [color] toward black (light mode) or white (dark mode) until the
  /// text reaches WCAG AA contrast against the surrounding surface.
  Color _readableText(Color color, bool isDark) {
    const target = 4.5;
    final targetBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    var t = 0.0;
    while (t <= 1.0) {
      final candidate = Color.lerp(
        color,
        isDark ? Colors.white : Colors.black,
        t,
      )!;
      if (_contrastRatio(candidate, targetBg) >= target) {
        return candidate;
      }
      t += 0.05;
    }
    return isDark ? Colors.white : Colors.black;
  }

  double _contrastRatio(Color a, Color b) {
    final la = a.computeLuminance();
    final lb = b.computeLuminance();
    final lighter = la > lb ? la : lb;
    final darker = la > lb ? lb : la;
    return (lighter + 0.05) / (darker + 0.05);
  }
}
