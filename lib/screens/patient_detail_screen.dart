import 'package:flutter/material.dart';
import 'package:dashboard_pasien/models/patient.dart';

/// Shows patient details and status update actions.
class PatientDetailScreen extends StatelessWidget {
  final Patient patient;

  const PatientDetailScreen({super.key, required this.patient});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pasien')),
      body: Center(child: Text(patient.name)),
    );
  }
}