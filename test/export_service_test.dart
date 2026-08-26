import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:dashboard_pasien/services/export_service.dart';
import 'package:dashboard_pasien/models/queue.dart';
import 'package:dashboard_pasien/models/patient.dart';

void main() {
  final date = DateTime(2024, 1, 15);

  Patient makePatient(
    String name, {
    String phone = '08123456789',
    int queueNumber = 1,
    QueueStatus status = QueueStatus.waiting,
  }) {
    return Patient(
      id: 'p-$queueNumber',
      name: name,
      nik: '1234567890123456',
      birthPlace: 'Jakarta',
      birthDate: DateTime(1994, 5, 15),
      phoneNumber: phone,
      registeredAt: DateTime(date.year, date.month, date.day, 9, 30),
      status: status,
      queueNumber: queueNumber,
      queueDate: date,
    );
  }

  DailyQueue makeQueue(List<Patient> patients) {
    return DailyQueue(date: date, patients: patients);
  }

  test('buildCsv contains header and one row per patient', () {
    final csv = ExportService.buildCsv([
      makeQueue([makePatient('Budi', queueNumber: 1)]),
    ]);

    final lines = csv.trim().split('\n');
    final header = lines.first;
    expect(header, contains('Tanggal'));
    expect(header, contains('No. Antrian'));
    expect(header, contains('Nama'));
    expect(header, contains('NIK'));
    expect(header, contains('Tempat Lahir'));
    expect(header, contains('No. HP'));
    expect(header, contains('Status'));
    expect(lines.length, equals(2));
    expect(lines[1], contains('Budi'));
    expect(lines[1], contains('1234567890123456'));
    expect(lines[1], contains('08123456789'));
  });

  test('buildCsv merges multiple queue dates in order', () {
    final date2 = DateTime(2024, 1, 16);
    final csv = ExportService.buildCsv([
      makeQueue([makePatient('Budi', queueNumber: 1)]),
      DailyQueue(date: date2, patients: [
        makePatient('Siti', queueNumber: 1)
            .copyWith(queueDate: date2),
      ]),
    ]);

    final lines = csv.trim().split('\n');
    expect(lines.length, equals(3));
    expect(lines[1], contains('Budi'));
    expect(lines[2], contains('Siti'));
  });

  test('buildCsv escapes commas, quotes and newlines', () {
    final p = makePatient('Budi, "Si Ganteng"\nX', queueNumber: 2);
    final csv = ExportService.buildCsv([makeQueue([p])]);

    expect(csv, contains('"Budi, ""Si Ganteng""'));
    expect(csv, contains('\nX'));
    expect(csv.split('\n').length, greaterThan(2));
  });

  test('writeCsv creates antrian_YYYYMMDD.csv in the given directory', () async {
    final dir = await Directory.systemTemp.createTemp('export_test');
    addTearDown(() => dir.delete(recursive: true));

    final path = await ExportService.writeCsv(
      'Tanggal,Nama\n2024-01-15,Budi',
      directory: dir,
    );

    expect(File(path).path, contains('antrian_'));
    expect(path, endsWith('.csv'));
    final fileName = path.split(Platform.pathSeparator).last;
    expect(
      fileName,
      matches(RegExp(r'^antrian_\d{8}\.csv$')),
    );

    final file = File(path);
    expect(await file.exists(), isTrue);
    expect(await file.readAsString(), 'Tanggal,Nama\n2024-01-15,Budi');
  });
}
