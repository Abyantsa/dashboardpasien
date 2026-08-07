import 'package:dashboard_pasien/utils/constants.dart';

/// Result of parsing a text template
class TemplateParseResult {
  final ParsedPatientData? data;
  final List<String> errors;

  TemplateParseResult._(this.data, this.errors);

  bool get success => errors.isEmpty && data != null;
}

/// Parsed patient data from text template
class ParsedPatientData {
  final String name;
  final int age;
  final String complaint;
  final String? phoneNumber;

  ParsedPatientData({
    required this.name,
    required this.age,
    required this.complaint,
    this.phoneNumber,
  });
}

/// Parses patient text templates like "Nama: John, Umur: 25, Keluhan: Demam"
class TemplateParser {
  /// Delimiters separating key-value pairs
  static const List<String> _delimiters = [',', '\n', '|', ';'];

  /// Parses a text template into structured patient data
  ///
  /// Accepts delimiters: comma, newline, pipe, semicolon.
  /// Field labels are case-insensitive with alias support
  /// (e.g. "telp", "telepon", "no hp" → phoneNumber).
  static TemplateParseResult parse(String input) {
    if (input.trim().isEmpty) {
      return TemplateParseResult._(null, const ['Teks template kosong']);
    }

    final fields = _splitFields(input);
    final values = <String, String>{};

    for (final field in fields) {
      final match = _parseField(field);
      if (match != null) {
        values[match.$1] = match.$2;
      }
    }

    final errors = <String>[];
    final name = values['name'];
    final ageStr = values['age'];
    final complaint = values['complaint'];
    final phone = values['phoneNumber'];

    if (name == null || name.isEmpty) {
      errors.add('Field "Nama" wajib diisi');
    }
    if (complaint == null || complaint.isEmpty) {
      errors.add('Field "Keluhan" wajib diisi');
    }

    int? age;
    if (ageStr == null || ageStr.isEmpty) {
      errors.add('Field "Umur" wajib diisi');
    } else {
      final parsedAge = int.tryParse(ageStr);
      if (parsedAge == null) {
        errors.add('Field "Umur" harus berupa angka');
      } else if (parsedAge <= 0) {
        errors.add('Field "Umur" harus lebih dari 0');
      } else {
        age = parsedAge;
      }
    }

    if (errors.isNotEmpty) {
      return TemplateParseResult._(null, errors);
    }

    return TemplateParseResult._(
      ParsedPatientData(
        name: name!,
        age: age!,
        complaint: complaint!,
        phoneNumber: phone,
      ),
      const [],
    );
  }

  /// Splits raw input into individual field segments
  static List<String> _splitFields(String input) {
    final fields = <String>[];
    var current = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final char = input[i];
      final isDelimiter = _delimiters.contains(char);
      if (isDelimiter) {
        if (current.toString().trim().isNotEmpty) {
          fields.add(current.toString().trim());
        }
        current.clear();
      } else {
        current.write(char);
      }
    }
    final last = current.toString().trim();
    if (last.isNotEmpty) {
      fields.add(last);
    }
    return fields;
  }

  /// Parses a single "Key: Value" segment into a normalized (key, value) tuple
  static (String, String)? _parseField(String field) {
    final colonIndex = field.indexOf(':');
    if (colonIndex == -1) return null;

    final key = field.substring(0, colonIndex).trim().toLowerCase();
    final value = field.substring(colonIndex + 1).trim();
    if (value.isEmpty) return null;

    final mappedKey = templateFieldMap[key];
    if (mappedKey == null) return null;

    return (mappedKey, value);
  }
}
