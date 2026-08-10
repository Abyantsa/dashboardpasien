import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/patient_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/stats_viewmodel.dart';

/// Wraps a widget in provider scope with the given view models.
Widget wrapWithViewModels({
  required QueueViewModel queueViewModel,
  required PatientViewModel patientViewModel,
  StatsViewModel? statsViewModel,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: queueViewModel),
      ChangeNotifierProvider.value(value: patientViewModel),
      if (statsViewModel != null)
        ChangeNotifierProvider.value(value: statsViewModel),
    ],
    child: MaterialApp(home: child),
  );
}
