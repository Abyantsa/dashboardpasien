import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/screens/features/add_patient/add_patient_screen.dart';
import 'package:dashboard_pasien/screens/features/patient_detail/patient_detail_screen.dart';
import 'package:dashboard_pasien/screens/features/queue_history/queue_history_screen.dart';
import 'package:dashboard_pasien/widgets/common/message_view.dart';
import 'package:dashboard_pasien/widgets/patients/patient_card.dart';
import 'package:dashboard_pasien/core/constants/app_constants.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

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
      final viewModel = context.read<QueueViewModel>();
      if (viewModel.queue == null) {
        viewModel.loadQueue(viewModel.currentDate);
      }
    });
  }

  Future<void> _pickDate(QueueViewModel viewModel) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: viewModel.currentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('id', 'ID'),
    );
    if (picked != null && picked != viewModel.currentDate) {
      await viewModel.switchDate(picked);
    }
  }

  /// Reloads the current queue so the UI reconciles with the backend.
  Future<void> _refresh() async {
    final viewModel = context.read<QueueViewModel>();
    await viewModel.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<QueueViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(appName),
            Text(
              AppDateUtils.formatForDisplay(viewModel.currentDate),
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
            onPressed: () => _pickDate(viewModel),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
            onPressed: _refresh,
          ),
        ],
      ),
      body: _buildBody(viewModel),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const AddPatientScreen()));
        },
        tooltip: 'Tambah Pasien',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody(QueueViewModel viewModel) {
    if (viewModel.isLoading && viewModel.queue == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.error != null && viewModel.queue == null) {
      return MessageView(
        icon: Icons.cloud_off,
        title: viewModel.error!,
        actionLabel: 'Coba lagi',
        onAction: _refresh,
      );
    }

    final queue = viewModel.queue;
    if (queue == null || queue.isEmpty) {
      return const MessageView(
        icon: Icons.event_available,
        title: 'Antrian masih kosong',
        subtitle: 'Tambahkan pasien dengan tombol +',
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
