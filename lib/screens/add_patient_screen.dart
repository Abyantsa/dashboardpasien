import 'package:flutter/material.dart';

/// Form to add a patient manually or from a text template.
class AddPatientScreen extends StatelessWidget {
  const AddPatientScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Pasien')),
      body: const Center(child: Text('Tambah Pasien')),
    );
  }
}