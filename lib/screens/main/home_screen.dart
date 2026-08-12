import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dashboard_pasien/viewmodels/queue_viewmodel.dart';
import 'package:dashboard_pasien/viewmodels/stats_viewmodel.dart';
import 'package:dashboard_pasien/screens/features/add_patient/add_patient_screen.dart';
import 'package:dashboard_pasien/screens/features/patient_detail/patient_detail_screen.dart';
import 'package:dashboard_pasien/widgets/common/message_view.dart';
import 'package:dashboard_pasien/widgets/common/stat_card.dart';
import 'package:dashboard_pasien/widgets/common/weekly_bar_chart.dart';
import 'package:dashboard_pasien/widgets/common/filter_chips.dart';
import 'package:dashboard_pasien/widgets/patients/patient_card.dart';
import 'package:dashboard_pasien/core/constants/app_constants.dart';
import 'package:dashboard_pasien/core/theme/app_colors.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';
import 'package:dashboard_pasien/models/patient.dart';
import 'package:dashboard_pasien/models/queue.dart';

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
      final statsViewModel = context.read<StatsViewModel>();
      if (statsViewModel.dailyCounts.isEmpty && !statsViewModel.isLoading) {
        statsViewModel.load7Days();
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
    final statsViewModel = context.watch<StatsViewModel>();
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
      body: _buildBody(viewModel, statsViewModel),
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

  Widget _buildBody(QueueViewModel viewModel, StatsViewModel statsViewModel) {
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
    return Column(
      children: [
        _buildStatsHeader(queue, statsViewModel),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: FilterChips(
            searchQuery: viewModel.searchQuery,
            onSearchChanged: (v) => viewModel.searchQuery = v,
            selectedFilter: viewModel.statusFilter,
            onFilterChanged: (f) => viewModel.statusFilter = f,
          ),
        ),
        Expanded(
          child: queue == null || queue.isEmpty
              ? const MessageView(
                  icon: Icons.event_available,
                  title: 'Antrian masih kosong',
                  subtitle: 'Tambahkan pasien dengan tombol +',
                )
              : viewModel.filteredPatients.isEmpty
              ? const MessageView(
                  icon: Icons.search_off,
                  title: 'Tidak ada pasien yang cocok',
                  subtitle: 'Ubah kata kunci atau filter status',
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(top: 12, bottom: 88),
                  itemCount: viewModel.filteredPatients.length,
                  itemBuilder: (context, index) {
                    final patient = viewModel.filteredPatients[index];
                    return PatientCard(
                      patient: patient,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                PatientDetailScreen(patient: patient),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildStatsHeader(DailyQueue? queue, StatsViewModel statsViewModel) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final waiting =
        queue == null
            ? 0
            : queue.patients
                  .where((p) => p.status == QueueStatus.waiting)
                  .length;
    final served =
        queue == null
            ? 0
            : queue.patients
                  .where((p) => p.status == QueueStatus.served)
                  .length;
    final cancelled =
        queue == null
            ? 0
            : queue.patients
                  .where((p) => p.status == QueueStatus.cancelled)
                  .length;
    final total = queue?.patientCount ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: 'Total',
                  value: total,
                  icon: Icons.groups,
                  color: isDark ? AppDarkColors.primary : AppColors.primary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatCard(
                  label: 'Menunggu',
                  value: waiting,
                  icon: Icons.schedule,
                  color: isDark ? AppDarkColors.warning : AppColors.warning,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatCard(
                  label: 'Dilayani',
                  value: served,
                  icon: Icons.check_circle,
                  color: isDark ? AppDarkColors.success : AppColors.success,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: StatCard(
                  label: 'Batal',
                  value: cancelled,
                  icon: Icons.cancel,
                  color: isDark ? AppDarkColors.error : AppColors.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '7 Hari Terakhir',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildChart(statsViewModel),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(StatsViewModel statsViewModel) {
    if (statsViewModel.isLoading) {
      return const SizedBox(
        height: 80,
        child: Center(
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    if (statsViewModel.error != null) {
      return SizedBox(
        height: 80,
        child: Center(
          child: Text(
            statsViewModel.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      );
    }
    if (statsViewModel.dailyCounts.isEmpty) {
      return const SizedBox(
        height: 80,
        child: Center(child: Text('Belum ada data')),
      );
    }
    return SizedBox(
      height: 80,
      child: WeeklyBarChart(counts: statsViewModel.dailyCounts),
    );
  }
}
