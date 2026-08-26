import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/viewmodels/patient_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/screens/features/add_patient/add_patient_screen.dart';
import 'package:dashboard_pasien/widgets/common/status_chip.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

/// Shows patient details and status update actions.
class PatientDetailScreen extends StatefulWidget {
  final Patient patient;

  const PatientDetailScreen({super.key, required this.patient});

  @override
  State<PatientDetailScreen> createState() => _PatientDetailScreenState();
}

class _PatientDetailScreenState extends State<PatientDetailScreen> {
  late Patient _patient = widget.patient;

  Future<void> _openEdit() async {
    final updated = await Navigator.of(context).push<Patient>(
      MaterialPageRoute(
        builder: (_) => AddPatientScreen(patient: _patient),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _patient = updated);
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Pasien'),
        content: const Text(
          'Pasien akan dihapus permanen. Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _deletePatient();
  }

  Future<void> _deletePatient() async {
    final id = _patient.id;
    final patientViewModel = context.read<PatientViewModel>();
    final queueViewModel = context.read<QueueViewModel>();
    await patientViewModel.deletePatient(id);
    queueViewModel.removePatientFromQueue(id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _setStatus(QueueStatus status) async {
    final id = _patient.id;
    final patientViewModel = context.read<PatientViewModel>();
    final queueViewModel = context.read<QueueViewModel>();
    await patientViewModel.updateStatus(id, status);
    queueViewModel.applyStatusChange(id, status);
    if (!mounted) return;
    setState(() => _patient = _patient.copyWith(status: status));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pasien'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Edit',
            onPressed: _openEdit,
          ),
          IconButton(
            icon: const Icon(Icons.delete),
            tooltip: 'Hapus',
            onPressed: _confirmDelete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildHeader(),
          const SizedBox(height: 16),
          _buildDetails(),
          const SizedBox(height: 24),
          _buildActions(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: colorScheme.primaryContainer,
              child: Text(
                '${_patient.queueNumber}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _patient.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  StatusChip(status: _patient.status),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetails() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            if (_patient.nik != null && _patient.nik!.isNotEmpty)
              _detailRow('NIK', _patient.nik!),
            if (_patient.birthPlace != null && _patient.birthPlace!.isNotEmpty)
              _detailRow('Tempat Lahir', _patient.birthPlace!),
            if (_patient.birthDate != null)
              _detailRow(
                'Tanggal Lahir',
                '${_patient.birthDate!.day.toString().padLeft(2, '0')}/${_patient.birthDate!.month.toString().padLeft(2, '0')}/${_patient.birthDate!.year}',
              ),
            if (_patient.dusun != null && _patient.dusun!.isNotEmpty)
              _detailRow('Dusun', _patient.dusun!),
            if (_patient.rt != null && _patient.rt!.isNotEmpty)
              _detailRow('RT', _patient.rt!),
            if (_patient.rw != null && _patient.rw!.isNotEmpty)
              _detailRow('RW', _patient.rw!),
            if (_patient.desa != null && _patient.desa!.isNotEmpty)
              _detailRow('Desa/Kelurahan', _patient.desa!),
            if (_patient.kecamatan != null && _patient.kecamatan!.isNotEmpty)
              _detailRow('Kecamatan', _patient.kecamatan!),
            _detailRow(
              'No. HP',
              _patient.phoneNumber.isEmpty ? '-' : _patient.phoneNumber,
            ),
            _detailRow(
              'Waktu Daftar',
              AppDateUtils.formatTime(_patient.registeredAt),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildActions() {
    switch (_patient.status) {
      case QueueStatus.waiting:
        return Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _setStatus(QueueStatus.called),
                icon: const Icon(Icons.notifications_active),
                label: const Text('Panggil'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _setStatus(QueueStatus.cancelled),
                icon: const Icon(Icons.close),
                label: const Text('Batal'),
              ),
            ),
          ],
        );
      case QueueStatus.called:
        return Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => _setStatus(QueueStatus.served),
                icon: const Icon(Icons.check_circle),
                label: const Text('Layani'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _setStatus(QueueStatus.cancelled),
                icon: const Icon(Icons.close),
                label: const Text('Batal'),
              ),
            ),
          ],
        );
      case QueueStatus.served:
      case QueueStatus.cancelled:
        return const SizedBox.shrink();
    }
  }
}
