import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dashboard_pasien/providers/queue_provider.dart';
import 'package:dashboard_pasien/providers/patient_provider.dart';

/// Wraps a widget in provider scope with the given providers.
Widget wrapWithProviders({
  required QueueProvider queueProvider,
  required PatientProvider patientProvider,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: queueProvider),
      ChangeNotifierProvider.value(value: patientProvider),
    ],
    child: MaterialApp(home: child),
  );
}
