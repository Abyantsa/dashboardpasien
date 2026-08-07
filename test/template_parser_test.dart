import 'package:flutter_test/flutter_test.dart';
import 'package:dashboard_pasien/services/template_parser.dart';

void main() {
  group('TemplateParser', () {
    group('parse', () {
      test('parses complete template with comma delimiter', () {
        final result = TemplateParser.parse(
          'Nama: John Doe, Umur: 25, Keluhan: Demam, Telp: 08123456789',
        );

        expect(result.success, isTrue);
        expect(result.data!.name, equals('John Doe'));
        expect(result.data!.age, equals(25));
        expect(result.data!.complaint, equals('Demam'));
        expect(result.data!.phoneNumber, equals('08123456789'));
        expect(result.errors, isEmpty);
      });

      test('parses template with newline delimiter', () {
        final result = TemplateParser.parse(
          'Nama: Siti Aminah\nUmur: 30\nKeluhan: Sakit kepala\nTelp: 0821234567',
        );

        expect(result.success, isTrue);
        expect(result.data!.name, equals('Siti Aminah'));
        expect(result.data!.age, equals(30));
        expect(result.data!.complaint, equals('Sakit kepala'));
        expect(result.data!.phoneNumber, equals('0821234567'));
      });

      test('parses template with pipe delimiter', () {
        final result = TemplateParser.parse(
          'Nama: Budi | Umur: 40 | Keluhan: Batuk',
        );

        expect(result.success, isTrue);
        expect(result.data!.name, equals('Budi'));
        expect(result.data!.age, equals(40));
        expect(result.data!.complaint, equals('Batuk'));
        expect(result.data!.phoneNumber, isNull);
      });

      test('accepts phone field aliases (telepon, no hp)', () {
        final viaTelepon = TemplateParser.parse(
          'Nama: A, Umur: 20, Keluhan: X, Telepon: 08111111',
        );
        final viaNoHp = TemplateParser.parse(
          'Nama: B, Umur: 21, Keluhan: Y, No HP: 08222222',
        );

        expect(viaTelepon.data!.phoneNumber, equals('08111111'));
        expect(viaNoHp.data!.phoneNumber, equals('08222222'));
      });

      test('accepts umur aliases and treats phone as optional', () {
        final result = TemplateParser.parse('Nama: C, Umur: 33, Keluhan: Z');

        expect(result.success, isTrue);
        expect(result.data!.phoneNumber, isNull);
      });

      test('trims surrounding whitespace from values', () {
        final result = TemplateParser.parse(
          'Nama:   Andi   , Umur: 27 , Keluhan:  Pusing  ',
        );

        expect(result.data!.name, equals('Andi'));
        expect(result.data!.complaint, equals('Pusing'));
      });

      test('handles case-insensitive field labels', () {
        final result = TemplateParser.parse(
          'NAMA: Dian, UMUR: 29, KELUHAN: Mual, TELP: 0833333333',
        );

        expect(result.success, isTrue);
        expect(result.data!.name, equals('Dian'));
        expect(result.data!.age, equals(29));
      });

      test('fails when required field nama is missing', () {
        final result = TemplateParser.parse('Umur: 25, Keluhan: Demam');

        expect(result.success, isFalse);
        expect(result.data, isNull);
        expect(result.errors.any((e) => e.contains('Nama')), isTrue);
      });

      test('fails when required field umur is missing', () {
        final result = TemplateParser.parse('Nama: John, Keluhan: Demam');

        expect(result.success, isFalse);
        expect(result.errors.any((e) => e.contains('Umur')), isTrue);
      });

      test('fails when required field keluhan is missing', () {
        final result = TemplateParser.parse('Nama: John, Umur: 25');

        expect(result.success, isFalse);
        expect(result.errors.any((e) => e.contains('Keluhan')), isTrue);
      });

      test('fails when umur is not a number', () {
        final result = TemplateParser.parse(
          'Nama: John, Umur: dua puluh, Keluhan: Demam',
        );

        expect(result.success, isFalse);
        expect(result.errors.any((e) => e.contains('angka')), isTrue);
      });

      test('fails when umur is negative or zero', () {
        final negative = TemplateParser.parse(
          'Nama: John, Umur: -5, Keluhan: Demam',
        );
        final zero = TemplateParser.parse(
          'Nama: John, Umur: 0, Keluhan: Demam',
        );

        expect(negative.success, isFalse);
        expect(zero.success, isFalse);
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
        expect(missing.contains('umur'), isTrue);
        expect(missing.contains('keluhan'), isTrue);
      });

      test('ignores unknown fields', () {
        final result = TemplateParser.parse(
          'Nama: John, Umur: 25, Keluhan: Demam, Alamat: Jl. Merdeka',
        );

        expect(result.success, isTrue);
        expect(result.data!.name, equals('John'));
      });

      test('keeps delimiters inside a value when no label follows', () {
        final result = TemplateParser.parse(
          'Nama: John, Umur: 25, Keluhan: Demam, batuk, pilek',
        );

        expect(result.success, isTrue);
        expect(result.data!.complaint, equals('Demam, batuk, pilek'));
      });

      test('keeps semicolon inside a value when no label follows', () {
        final result = TemplateParser.parse(
          'Nama: John; Umur: 25; Keluhan: Demam; batuk',
        );

        expect(result.success, isTrue);
        expect(result.data!.complaint, equals('Demam; batuk'));
      });

      test('fails when umur exceeds 120', () {
        final result = TemplateParser.parse(
          'Nama: John, Umur: 200, Keluhan: Demam',
        );

        expect(result.success, isFalse);
        expect(
          result.errors.any((e) => e.contains('tidak masuk akal')),
          isTrue,
        );
      });

      test('reports duplicate fields', () {
        final result = TemplateParser.parse(
          'Nama: John, Nama: Budi, Umur: 25, Keluhan: Demam',
        );

        expect(result.success, isFalse);
        expect(
          result.errors.any((e) => e.contains('lebih dari sekali')),
          isTrue,
        );
      });

      test('parses no-hp/wa alias with forward slash label', () {
        final result = TemplateParser.parse(
          'Nama: John, Umur: 25, Keluhan: Demam, No HP/WA: 08123456789',
        );

        expect(result.success, isTrue);
        expect(result.data!.phoneNumber, equals('08123456789'));
      });
    });
  });
}
