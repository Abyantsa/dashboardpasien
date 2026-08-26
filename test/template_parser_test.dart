import 'package:flutter_test/flutter_test.dart';
import 'package:dashboard_pasien/services/template_parser.dart';

void main() {
  group('TemplateParser', () {
    group('parse', () {
      test('parses complete template with comma delimiter', () {
        final result = TemplateParser.parse(
          'Nama: John Doe, NIK: 1234567890123456, Tempat Lahir: Jakarta, Tanggal Lahir: 15/05/1994, Dusun: Dusun 1, RT: 01, RW: 02, Desa: Desa 1, Kecamatan: Kecamatan 1, Telp: 08123456789',
        );

        expect(result.success, isTrue);
        expect(result.data!.name, equals('John Doe'));
        expect(result.data!.nik, equals('1234567890123456'));
        expect(result.data!.birthPlace, equals('Jakarta'));
        expect(result.data!.birthDate, equals('15/05/1994'));
        expect(result.data!.dusun, equals('Dusun 1'));
        expect(result.data!.rt, equals('01'));
        expect(result.data!.rw, equals('02'));
        expect(result.data!.desa, equals('Desa 1'));
        expect(result.data!.kecamatan, equals('Kecamatan 1'));
        expect(result.data!.phoneNumber, equals('08123456789'));
        expect(result.errors, isEmpty);
      });

      test('parses template with newline delimiter', () {
        final result = TemplateParser.parse(
          'Nama: Siti Aminah\nNIK: 6543210987654321\nTempat Lahir: Bandung\nTanggal Lahir: 20/10/1999\nDusun: Dusun 2\nRT: 03\nRW: 04\nDesa: Desa 2\nKecamatan: Kecamatan 2\nTelp: 0821234567',
        );

        expect(result.success, isTrue);
        expect(result.data!.name, equals('Siti Aminah'));
        expect(result.data!.nik, equals('6543210987654321'));
        expect(result.data!.birthPlace, equals('Bandung'));
        expect(result.data!.birthDate, equals('20/10/1999'));
        expect(result.data!.dusun, equals('Dusun 2'));
        expect(result.data!.rt, equals('03'));
        expect(result.data!.rw, equals('04'));
        expect(result.data!.desa, equals('Desa 2'));
        expect(result.data!.kecamatan, equals('Kecamatan 2'));
        expect(result.data!.phoneNumber, equals('0821234567'));
      });

      test('parses template with pipe delimiter', () {
        final result = TemplateParser.parse(
          'Nama: Budi | NIK: 1111111111111111 | Tempat Lahir: Surabaya | Tanggal Lahir: 01/01/2000',
        );

        expect(result.success, isTrue);
        expect(result.data!.name, equals('Budi'));
        expect(result.data!.nik, equals('1111111111111111'));
        expect(result.data!.birthPlace, equals('Surabaya'));
        expect(result.data!.birthDate, equals('01/01/2000'));
        expect(result.data!.phoneNumber, isNull);
      });

      test('accepts phone field aliases (telepon, no hp)', () {
        final viaTelepon = TemplateParser.parse(
          'Nama: A, Tempat Lahir: X, Tanggal Lahir: 01/01/2000, Telepon: 08111111',
        );
        final viaNoHp = TemplateParser.parse(
          'Nama: B, Tempat Lahir: Y, Tanggal Lahir: 01/01/2000, No HP: 08222222',
        );

        expect(viaTelepon.data!.phoneNumber, equals('08111111'));
        expect(viaNoHp.data!.phoneNumber, equals('08222222'));
      });

      test('accepts optional KTP fields', () {
        final result = TemplateParser.parse('Nama: C, Tempat Lahir: Z, Tanggal Lahir: 01/01/2000');

        expect(result.success, isTrue);
        expect(result.data!.phoneNumber, isNull);
      });

      test('trims surrounding whitespace from values', () {
        final result = TemplateParser.parse(
          'Nama:   Andi   , Tempat Lahir:  Jakarta  , Tanggal Lahir:  01/01/2000  ',
        );

        expect(result.data!.name, equals('Andi'));
        expect(result.data!.birthPlace, equals('Jakarta'));
      });

      test('handles case-insensitive field labels', () {
        final result = TemplateParser.parse(
          'NAMA: Dian, NIK: 2222222222222222, TEMPAT LAHIR: Semarang, TANGGAL LAHIR: 01/01/2000, TELP: 0833333333',
        );

        expect(result.success, isTrue);
        expect(result.data!.name, equals('Dian'));
        expect(result.data!.nik, equals('2222222222222222'));
        expect(result.data!.birthPlace, equals('Semarang'));
        expect(result.data!.birthDate, equals('01/01/2000'));
      });

      test('fails when required field nama is missing', () {
        final result = TemplateParser.parse('Tempat Lahir: Jakarta, Tanggal Lahir: 01/01/2000');

        expect(result.success, isFalse);
        expect(result.data, isNull);
        expect(result.errors.any((e) => e.contains('Nama')), isTrue);
      });

      test('fails when required field tempat lahir is missing', () {
        final result = TemplateParser.parse('Nama: John, Tanggal Lahir: 01/01/2000');

        expect(result.success, isFalse);
        expect(result.errors.any((e) => e.contains('Tempat Lahir')), isTrue);
      });

      test('fails when required field tanggal lahir is missing', () {
        final result = TemplateParser.parse('Nama: John, Tempat Lahir: Jakarta');

        expect(result.success, isFalse);
        expect(result.errors.any((e) => e.contains('Tanggal Lahir')), isTrue);
      });

      test('fails on empty input', () {
        final result = TemplateParser.parse('');

        expect(result.success, isFalse);
        expect(result.errors, isNotEmpty);
      });

      test('returns partial errors for multiple missing fields', () {
        final result = TemplateParser.parse('Telp: 08123456789');

        expect(result.success, isFalse);
        final missing = result.errors.join(' ').toLowerCase();
        expect(missing.contains('nama'), isTrue);
        expect(missing.contains('tempat lahir'), isTrue);
        expect(missing.contains('tanggal lahir'), isTrue);
      });

      test('ignores unknown fields', () {
        final result = TemplateParser.parse(
          'Nama: John, Tempat Lahir: Jakarta, Tanggal Lahir: 01/01/2000, Alamat: Jl. Merdeka',
        );

        expect(result.success, isTrue);
        expect(result.data!.name, equals('John'));
      });

      test('keeps delimiters inside a value when no label follows', () {
        final result = TemplateParser.parse(
          'Nama: John, Tempat Lahir: Jakarta, Tanggal Lahir: 01/01/2000, Keluhan: Demam, batuk, pilek',
        );

        expect(result.success, isTrue);
        expect(result.data!.birthPlace, equals('Jakarta'));
      });

      test('keeps semicolon inside a value when no label follows', () {
        final result = TemplateParser.parse(
          'Nama: John; Tempat Lahir: Jakarta; Tanggal Lahir: 01/01/2000; Keluhan: Demam; batuk',
        );

        expect(result.success, isTrue);
        expect(result.data!.birthPlace, equals('Jakarta'));
      });

      test('reports duplicate fields', () {
        final result = TemplateParser.parse(
          'Nama: John, Nama: Budi, Tempat Lahir: Jakarta, Tanggal Lahir: 01/01/2000',
        );

        expect(result.success, isFalse);
        expect(
          result.errors.any((e) => e.contains('lebih dari sekali')),
          isTrue,
        );
      });

      test('parses no-hp/wa alias with forward slash label', () {
        final result = TemplateParser.parse(
          'Nama: John, Tempat Lahir: Jakarta, Tanggal Lahir: 01/01/2000, No HP/WA: 08123456789',
        );

        expect(result.success, isTrue);
        expect(result.data!.phoneNumber, equals('08123456789'));
      });
    });
  });
}
