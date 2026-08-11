import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/viewmodels/patient_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/services/template_parser.dart';

/// Form to add a patient manually or by parsing a text template.
/// When [patient] is provided, the screen becomes an edit form.
class AddPatientScreen extends StatefulWidget {
  final Patient? patient;

  const AddPatientScreen({super.key, this.patient});

  @override
  State<AddPatientScreen> createState() => _AddPatientScreenState();
}

class _AddPatientScreenState extends State<AddPatientScreen> {
  static const _manual = 0;
  static const _template = 1;

  int _selectedIndex = _manual;
  bool _submitting = false;
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _complaintController = TextEditingController();
  final _phoneController = TextEditingController();
  final _templateController = TextEditingController();

  TemplateParseResult? _parseResult;

  bool get _isEditing => widget.patient != null;

  @override
  void initState() {
    super.initState();
    final patient = widget.patient;
    if (patient != null) {
      _nameController.text = patient.name;
      _ageController.text = '${patient.age}';
      _complaintController.text = patient.complaint;
      _phoneController.text = patient.phoneNumber;
      _selectedIndex = _manual;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _complaintController.dispose();
    _phoneController.dispose();
    _templateController.dispose();
    super.dispose();
  }

  void _parseTemplate() {
    setState(() {
      _parseResult = TemplateParser.parse(_templateController.text);
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;
    _submitting = true;
    setState(() {});
    try {
      final bool valid;
      final ParsedPatientData? templateData;

      if (_selectedIndex == _manual || _isEditing) {
        valid = _formKey.currentState!.validate();
        templateData = null;
      } else {
        if (_parseResult == null) {
          _parseTemplate();
        }
        valid = _parseResult?.success ?? false;
        templateData = _parseResult?.data;
      }

      if (!valid) return;

      final queueViewModel = context.read<QueueViewModel>();
      final patientViewModel = context.read<PatientViewModel>();

      if (_isEditing) {
        final updated = await patientViewModel.editPatient(
          widget.patient!.id,
          name: templateData?.name ?? _nameController.text.trim(),
          age: templateData?.age ?? int.parse(_ageController.text.trim()),
          complaint:
              templateData?.complaint ?? _complaintController.text.trim(),
          phoneNumber:
              templateData?.phoneNumber ?? _phoneController.text.trim(),
        );
        queueViewModel.updatePatientInQueue(updated);
        if (!mounted) return;
        Navigator.of(context).pop(updated);
        return;
      }

      if (queueViewModel.queue == null) {
        _showMessage('Antrian belum dimuat. Silakan muat ulang halaman.');
        return;
      }

      final patient = Patient.create(
        name: templateData?.name ?? _nameController.text.trim(),
        age: templateData?.age ?? int.parse(_ageController.text.trim()),
        complaint: templateData?.complaint ?? _complaintController.text.trim(),
        phoneNumber: templateData?.phoneNumber ?? _phoneController.text.trim(),
        queueNumber: queueViewModel.nextQueueNumber,
        queueDate: queueViewModel.currentDate,
      );

      final created = await patientViewModel.addPatient(patient);
      queueViewModel.addPatientToQueue(created);

      if (!mounted) return;
      Navigator.of(context).pop(created);
    } catch (_) {
      if (!mounted) return;
      _showMessage(
        _isEditing
            ? 'Gagal menyimpan perubahan. Coba lagi.'
            : 'Gagal menambahkan pasien. Coba lagi.',
      );
    } finally {
      _submitting = false;
      if (mounted) setState(() {});
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Pasien' : 'Tambah Pasien')),
      body: Column(
        children: [
          if (!_isEditing)
            Padding(
              padding: const EdgeInsets.all(12),
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: _manual, label: Text('Form Manual')),
                  ButtonSegment(value: _template, label: Text('Template Teks')),
                ],
                selected: {_selectedIndex},
                onSelectionChanged: (selection) {
                  setState(() => _selectedIndex = selection.first);
                },
              ),
            ),
          Expanded(
            child: _selectedIndex == _manual
                ? _buildManualForm()
                : _buildTemplateForm(),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('submitButton'),
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: const Text('Simpan'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManualForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              key: const ValueKey('nameField'),
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Nama wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('ageField'),
              controller: _ageController,
              decoration: const InputDecoration(
                labelText: 'Umur',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final v = value?.trim() ?? '';
                if (v.isEmpty) return 'Umur wajib diisi';
                final age = int.tryParse(v);
                if (age == null || age <= 0) {
                  return 'Umur harus berupa angka';
                }
                if (age > 120) return 'Umur tidak masuk akal';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('complaintField'),
              controller: _complaintController,
              decoration: const InputDecoration(
                labelText: 'Keluhan',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
              textInputAction: TextInputAction.newline,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Keluhan wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('phoneField'),
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'No. HP (opsional)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTemplateForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const ValueKey('templateField'),
            controller: _templateController,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Tempel teks template di sini',
              border: OutlineInputBorder(),
              hintText: 'Nama: ..., Umur: ..., Keluhan: ..., Telp: ...',
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const ValueKey('parseButton'),
            onPressed: _parseTemplate,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Parsing & Lihat'),
          ),
          const SizedBox(height: 16),
          if (_parseResult != null) _buildPreview(),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    final result = _parseResult!;
    if (result.success) {
      final data = result.data!;
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Data terdeteksi:',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _previewRow('Nama', data.name),
              _previewRow('Umur', '${data.age}'),
              _previewRow('Keluhan', data.complaint),
              if (data.phoneNumber != null && data.phoneNumber!.isNotEmpty)
                _previewRow('No. HP', data.phoneNumber!),
            ],
          ),
        ),
      );
    }
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Perbaiki data berikut:',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final error in result.errors)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('• $error'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _previewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 72,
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
}
