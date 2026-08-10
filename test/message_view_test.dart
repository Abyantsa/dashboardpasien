import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dashboard_pasien/widgets/common/message_view.dart';

void main() {
  testWidgets('renders icon, title, and subtitle', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MessageView(
            icon: Icons.event_available,
            title: 'Kosong',
            subtitle: 'Belum ada data',
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.event_available), findsOneWidget);
    expect(find.text('Kosong'), findsOneWidget);
    expect(find.text('Belum ada data'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });

  testWidgets('renders action button when provided and fires callback', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MessageView(
            icon: Icons.cloud_off,
            title: 'Gagal memuat',
            actionLabel: 'Coba lagi',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Coba lagi'));
    expect(tapped, isTrue);
  });
}
