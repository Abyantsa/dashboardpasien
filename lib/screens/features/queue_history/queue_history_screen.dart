import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/widgets/common/message_view.dart';
import 'package:dashboard_pasien/widgets/patients/patient_card.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';
import 'package:dashboard_pasien/services/export_service.dart';
import 'package:dashboard_pasien/screens/features/queue_history/export_dialog.dart';

/// Shows past daily queues for the last week.
class QueueHistoryScreen extends StatefulWidget {
  const QueueHistoryScreen({
    super.key,
    this.exportDirectory,
    this.shareFile,
  });

  /// Directory to write exported CSV files (defaults to system temp).
  final Directory? exportDirectory;

  /// Handles a generated CSV file. Defaults to the share sheet.
  final Future<void> Function(String filePath)? shareFile;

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
      final queues = await context.read<QueueViewModel>().loadHistory(
        from: from,
        to: to,
      );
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

  void _showDayQueue(DailyQueue queue) {    showModalBottomSheet<void>(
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
                            return PatientCard(
                              patient: queue.patients[index],
                            );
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

  Future<void> _showExportDialog() async {
    final range = await showExportDateRangeDialog(context);
    if (range == null || !mounted) return;
    await _export(range);
  }

  Future<void> _export(DateTimeRange range) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final queues = await context.read<QueueViewModel>().loadHistory(
        from: range.start,
        to: range.end,
      );
      if (!mounted) return;
      final patients = queues.expand((q) => q.patients).toList();
      if (patients.isEmpty) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Tidak ada data pada rentang tanggal.'),
          ),
        );
        return;
      }
      final content = ExportService.buildCsv(queues);
      final path = await ExportService.writeCsv(
        content,
        directory: widget.exportDirectory,
      );
      if (!mounted) return;
      final share = widget.shareFile ?? _shareCsv;
      await share(path);
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Gagal mengekspor data.')),
      );
    }
  }

  Future<void> _shareCsv(String path) {
    return SharePlus.instance.share(
      ShareParams(files: [XFile(path)], text: 'Laporan antrian'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Antrian'),
        actions: [
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: 'Export CSV',
            onPressed: _loading ? null : _showExportDialog,
          ),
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
      return MessageView(
        icon: Icons.cloud_off,
        title: _error!,
        actionLabel: 'Coba lagi',
        onAction: _load,
      );
    }

    if (_queues.isEmpty) {
      return const MessageView(
        icon: Icons.history,
        title: 'Riwayat masih kosong',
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
