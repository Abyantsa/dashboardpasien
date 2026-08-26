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
  final _nikController = TextEditingController();
  final _birthPlaceController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _dusunController = TextEditingController();
  final _rtController = TextEditingController();
  final _rwController = TextEditingController();
  final _desaController = TextEditingController();
  final _kecamatanController = TextEditingController();
  final _phoneController = TextEditingController();
  final _templateController = TextEditingController();

  TemplateParseResult? _parseResult;
  DateTime? _selectedBirthDate;

  bool get _isEditing => widget.patient != null;

  @override
  void initState() {
    super.initState();
    final patient = widget.patient;
    if (patient != null) {
      _nameController.text = patient.name;
      _nikController.text = patient.nik ?? '';
      _birthPlaceController.text = patient.birthPlace ?? '';
      if (patient.birthDate != null) {
        _selectedBirthDate = patient.birthDate;
        _birthDateController.text = _formatDate(patient.birthDate!);
      }
      _dusunController.text = patient.dusun ?? '';
      _rtController.text = patient.rt ?? '';
      _rwController.text = patient.rw ?? '';
      _desaController.text = patient.desa ?? '';
      _kecamatanController.text = patient.kecamatan ?? '';
      _phoneController.text = patient.phoneNumber;
      _selectedIndex = _manual;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nikController.dispose();
    _birthPlaceController.dispose();
    _birthDateController.dispose();
    _dusunController.dispose();
    _rtController.dispose();
    _rwController.dispose();
    _desaController.dispose();
    _kecamatanController.dispose();
    _phoneController.dispose();
    _templateController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Future<void> _pickBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? DateTime.now().subtract(const Duration(days: 365 * 20)),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedBirthDate = picked;
        _birthDateController.text = _formatDate(picked);
      });
    }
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
          nik: templateData?.nik ?? (_nikController.text.trim().isEmpty ? null : _nikController.text.trim()),
          birthPlace: templateData?.birthPlace ?? (_birthPlaceController.text.trim().isEmpty ? null : _birthPlaceController.text.trim()),
          birthDate: templateData?.birthDate != null ? _parseDate(templateData!.birthDate!) : _selectedBirthDate,
          dusun: templateData?.dusun ?? (_dusunController.text.trim().isEmpty ? null : _dusunController.text.trim()),
          rt: templateData?.rt ?? (_rtController.text.trim().isEmpty ? null : _rtController.text.trim()),
          rw: templateData?.rw ?? (_rwController.text.trim().isEmpty ? null : _rwController.text.trim()),
          desa: templateData?.desa ?? (_desaController.text.trim().isEmpty ? null : _desaController.text.trim()),
          kecamatan: templateData?.kecamatan ?? (_kecamatanController.text.trim().isEmpty ? null : _kecamatanController.text.trim()),
          phoneNumber: templateData?.phoneNumber ?? _phoneController.text.trim(),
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
        nik: templateData?.nik ?? (_nikController.text.trim().isEmpty ? null : _nikController.text.trim()),
        birthPlace: templateData?.birthPlace ?? (_birthPlaceController.text.trim().isEmpty ? null : _birthPlaceController.text.trim()),
        birthDate: templateData?.birthDate != null ? _parseDate(templateData!.birthDate!) : _selectedBirthDate,
        dusun: templateData?.dusun ?? (_dusunController.text.trim().isEmpty ? null : _dusunController.text.trim()),
        rt: templateData?.rt ?? (_rtController.text.trim().isEmpty ? null : _rtController.text.trim()),
        rw: templateData?.rw ?? (_rwController.text.trim().isEmpty ? null : _rwController.text.trim()),
        desa: templateData?.desa ?? (_desaController.text.trim().isEmpty ? null : _desaController.text.trim()),
        kecamatan: templateData?.kecamatan ?? (_kecamatanController.text.trim().isEmpty ? null : _kecamatanController.text.trim()),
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

  DateTime? _parseDate(String dateStr) {
    // Try parsing dd/MM/yyyy format
    final parts = dateStr.split('/');
    if (parts.length == 3) {
      final day = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final year = int.tryParse(parts[2]);
      if (day != null && month != null && year != null) {
        return DateTime(year, month, day);
      }
    }
    // Try parsing yyyy-MM-dd format (ISO)
    return DateTime.tryParse(dateStr);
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
                labelText: 'Nama lengkap (sesuai KTP)',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Nama wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('nikField'),
              controller: _nikController,
              decoration: const InputDecoration(
                labelText: 'NIK',
                border: OutlineInputBorder(),
                hintText: '16 digit',
              ),
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              validator: (value) {
                final v = value?.trim() ?? '';
                if (v.isNotEmpty && v.length != 16) {
                  return 'NIK harus 16 digit';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('birthPlaceField'),
              controller: _birthPlaceController,
              decoration: const InputDecoration(
                labelText: 'Tempat Lahir',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('birthDateField'),
              controller: _birthDateController,
              decoration: const InputDecoration(
                labelText: 'Tanggal Lahir',
                border: OutlineInputBorder(),
                hintText: 'DD/MM/YYYY',
                suffixIcon: Icon(Icons.calendar_today),
              ),
              readOnly: true,
              onTap: _pickBirthDate,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('dusunField'),
              controller: _dusunController,
              decoration: const InputDecoration(
                labelText: 'Dusun',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    key: const ValueKey('rtField'),
                    controller: _rtController,
                    decoration: const InputDecoration(
                      labelText: 'RT',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    key: const ValueKey('rwField'),
                    controller: _rwController,
                    decoration: const InputDecoration(
                      labelText: 'RW',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('desaField'),
              controller: _desaController,
              decoration: const InputDecoration(
                labelText: 'Desa/Kelurahan',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('kecamatanField'),
              controller: _kecamatanController,
              decoration: const InputDecoration(
                labelText: 'Kecamatan',
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const ValueKey('phoneField'),
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'No. Telpon / WA (opsional)',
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
              hintText:
                  'Nama: ..., NIK: ..., Tempat Lahir: ..., Tanggal Lahir: ..., Dusun: ..., RT: ..., RW: ..., Desa: ..., Kecamatan: ..., Telp: ...',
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
              if (data.nik != null && data.nik!.isNotEmpty)
                _previewRow('NIK', data.nik!),
              if (data.birthPlace != null && data.birthPlace!.isNotEmpty)
                _previewRow('Tempat Lahir', data.birthPlace!),
              if (data.birthDate != null && data.birthDate!.isNotEmpty)
                _previewRow('Tanggal Lahir', data.birthDate!),
              if (data.dusun != null && data.dusun!.isNotEmpty)
                _previewRow('Dusun', data.dusun!),
              if (data.rt != null && data.rt!.isNotEmpty)
                _previewRow('RT', data.rt!),
              if (data.rw != null && data.rw!.isNotEmpty)
                _previewRow('RW', data.rw!),
              if (data.desa != null && data.desa!.isNotEmpty)
                _previewRow('Desa/Kelurahan', data.desa!),
              if (data.kecamatan != null && data.kecamatan!.isNotEmpty)
                _previewRow('Kecamatan', data.kecamatan!),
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
