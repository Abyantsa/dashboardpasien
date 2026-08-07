import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/providers/queue_provider.dart';
import 'package:dashboard_pasien/widgets/patient_card.dart';
import 'package:dashboard_pasien/utils/date_utils.dart';

/// Shows past daily queues for the last week.
class QueueHistoryScreen extends StatefulWidget {
  const QueueHistoryScreen({super.key});

  @override
  State<QueueHistoryScreen> createState() => _QueueHistoryScreenState();
}

class _QueueHistoryScreenState extends State<QueueHistoryScreen> {
  bool _loading = true;
  String? _error;
  List<DailyQueue> _queues = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final to = AppDateUtils.today();
      final from = to.subtract(const Duration(days: 6));
      final queues =
          await context.read<QueueProvider>().loadHistory(from: from, to: to);
      if (!mounted) return;
      setState(() {
        _queues = queues;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Gagal memuat riwayat. Periksa koneksi internet.';
      });
    }
  }

  void _showDayQueue(DailyQueue queue) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (context, scrollController) {
            return Column(
              children: [
                Text(
                  AppDateUtils.formatForDisplay(queue.date),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  '${queue.patientCount} pasien',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Expanded(
                  child: queue.isEmpty
                      ? const Center(child: Text('Tidak ada pasien hari ini'))
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: queue.patients.length,
                          itemBuilder: (context, index) {
                            return PatientCard(patient: queue.patients[index]);
                          },
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Antrian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (_queues.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.history, size: 64),
            SizedBox(height: 12),
            Text('Riwayat masih kosong'),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _queues.length,
      itemBuilder: (context, index) {
        final queue = _queues[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.calendar_today)),
            title: Text(AppDateUtils.formatForDisplay(queue.date)),
            subtitle: Text('${queue.patientCount} pasien'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showDayQueue(queue),
          ),
        );
      },
    );
  }
}