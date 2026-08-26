import 'dart:io';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

/// Builds and writes CSV exports of daily queues.
class ExportService {
  static const _headers = [
    'Tanggal',
    'No. Antrian',
    'Nama',
    'NIK',
    'Tempat Lahir',
    'Tanggal Lahir',
    'Dusun',
    'RT',
    'RW',
    'Desa/Kelurahan',
    'Kecamatan',
    'No. HP',
    'Status',
    'Waktu Daftar',
  ];

  /// Builds CSV content (header + one row per patient) from [queues].
  static String buildCsv(List<DailyQueue> queues) {
    final rows = <List<dynamic>>[_headers];
    for (final queue in queues) {
      for (final p in queue.patients) {
        rows.add([
          AppDateUtils.formatForApi(queue.date),
          p.queueNumber,
          p.name,
          p.nik ?? '',
          p.birthPlace ?? '',
          p.birthDate != null
              ? '${p.birthDate!.day.toString().padLeft(2, '0')}/${p.birthDate!.month.toString().padLeft(2, '0')}/${p.birthDate!.year}'
              : '',
          p.dusun ?? '',
          p.rt ?? '',
          p.rw ?? '',
          p.desa ?? '',
          p.kecamatan ?? '',
          p.phoneNumber,
          p.status.label,
          AppDateUtils.formatTime(p.registeredAt),
        ]);
      }
    }
    return const CsvEncoder().convert(rows);
  }

  /// Writes [content] to `antrian_YYYYMMDD.csv` inside [directory]
  /// (or the system temp directory when omitted) and returns the file path.
  static Future<String> writeCsv(String content, {Directory? directory}) async {
    final dir = directory ?? await getTemporaryDirectory();
    final dateStamp = AppDateUtils.formatForApi(
      AppDateUtils.today(),
    ).replaceAll('-', '');
    final file = File('${dir.path}${Platform.pathSeparator}antrian_$dateStamp.csv');
    await file.writeAsString(content);
    return file.path;
  }
}
