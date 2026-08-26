import 'package:flutter/material.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/widgets/common/status_chip.dart';

/// Card displaying a patient in the queue with queue number and status.
class PatientCard extends StatelessWidget {
  final Patient patient;
  final VoidCallback? onTap;

  const PatientCard({super.key, required this.patient, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Text(
            '${patient.queueNumber}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
          ),
        ),
        title: Text(patient.name),
        subtitle: Text(
          _buildSubtitle(),
        ),
        trailing: StatusChip(status: patient.status),
        onTap: onTap,
      ),
    );
  }

  String _buildSubtitle() {
    final parts = <String>[];
    if (patient.birthPlace != null && patient.birthPlace!.isNotEmpty) {
      parts.add('Lahir: ${patient.birthPlace}');
    }
    if (patient.birthDate != null) {
      parts.add(
        'Tgl: ${patient.birthDate!.day.toString().padLeft(2, '0')}/${patient.birthDate!.month.toString().padLeft(2, '0')}/${patient.birthDate!.year}',
      );
    }
    if (patient.desa != null && patient.desa!.isNotEmpty) {
      parts.add('Desa: ${patient.desa}');
    }
    return parts.isEmpty ? '-' : parts.join(' | ');
  }
}
