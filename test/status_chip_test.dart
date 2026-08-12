import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/widgets/common/status_chip.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('StatusChip', () {
    testWidgets('status text stays readable in light mode', (tester) async {
      for (final status in QueueStatus.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true, brightness: Brightness.light),
            home: Scaffold(body: StatusChip(status: status)),
          ),
        );

        final text = tester.widget<Text>(find.text(status.label));
        final fg = text.style!.color!;
        final bg = Colors.white;
        expect(
          _contrast(fg, bg),
          greaterThanOrEqualTo(4.5),
          reason: '${status.label} text should be readable on light background',
        );
      }
    });

    testWidgets('status text stays readable in dark mode', (tester) async {
      for (final status in QueueStatus.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
            home: Scaffold(body: StatusChip(status: status)),
          ),
        );

        final text = tester.widget<Text>(find.text(status.label));
        final fg = text.style!.color!;
        final bg = Color(0xFF1E293B);
        expect(
          _contrast(fg, bg),
          greaterThanOrEqualTo(4.5),
          reason: '${status.label} text should be readable on dark background',
        );
      }
    });
  });
}
