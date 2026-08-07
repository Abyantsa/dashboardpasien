import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dashboard_pasien/providers/queue_provider.dart';
import 'package:dashboard_pasien/screens/add_patient_screen.dart';
import 'package:dashboard_pasien/screens/patient_detail_screen.dart';
import 'package:dashboard_pasien/screens/queue_history_screen.dart';
import 'package:dashboard_pasien/widgets/patient_card.dart';
import 'package:dashboard_pasien/utils/constants.dart';
import 'package:dashboard_pasien/utils/date_utils.dart';

/// Main dashboard showing the current day's queue.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<QueueProvider>();
      if (provider.queue == null) {
        provider.loadQueue(provider.currentDate);
      }
    });
  }

  Future<void> _pickDate(QueueProvider provider) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: provider.currentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('id', 'ID'),
    );
    if (picked != null && picked != provider.currentDate) {
      await provider.switchDate(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<QueueProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(appName),
            Text(
              AppDateUtils.formatForDisplay(provider.currentDate),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Riwayat',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const QueueHistoryScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.calendar_today),
            tooltip: 'Pilih tanggal',
            onPressed: () => _pickDate(provider),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
            onPressed: () => provider.refresh(),
          ),
        ],
      ),
      body: _buildBody(provider),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddPatientScreen()),
          );
        },
        tooltip: 'Tambah Pasien',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody(QueueProvider provider) {
    if (provider.isLoading && provider.queue == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.error != null && provider.queue == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              Text(
                provider.error!,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => provider.refresh(),
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final queue = provider.queue;
    if (queue == null || queue.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.event_available, size: 64),
            const SizedBox(height: 12),
            const Text('Antrian masih kosong'),
            const SizedBox(height: 4),
            Text(
              'Tambahkan pasien dengan tombol +',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: queue.patients.length,
      itemBuilder: (context, index) {
        final patient = queue.patients[index];
        return PatientCard(
          patient: patient,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PatientDetailScreen(patient: patient),
              ),
            );
          },
        );
      },
    );
  }
}