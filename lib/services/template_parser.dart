import 'package:dashboard_pasien/core/constants/app_constants.dart';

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

  /// Matches a known field label at the start of a segment.
  static final RegExp _labelStart = RegExp(
    _labelPattern(),
    caseSensitive: false,
  );

  static String _labelPattern() {
    final labels = templateFieldMap.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    return '^\\s*(?:${labels.join('|')})\\s*:';
  }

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
    final errors = <String>[];

    for (final field in fields) {
      final match = _parseField(field);
      if (match != null) {
        if (values.containsKey(match.$1)) {
          errors.add('Field "${_labelFor(match.$1)}" diisi lebih dari sekali');
        } else {
          values[match.$1] = match.$2;
        }
      }
    }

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
      } else if (parsedAge > 120) {
        errors.add('Field "Umur" tidak masuk akal');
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

  static String _labelFor(String normalized) {
    for (final entry in templateFieldMap.entries) {
      if (entry.value == normalized) return entry.key;
    }
    return normalized;
  }

  /// Splits raw input into individual field segments.
  ///
  /// A delimiter only starts a new segment when the following text begins with
  /// a known field label, so delimiters inside a value (e.g. a complaint with
  /// commas) are kept.
  static List<String> _splitFields(String input) {
    final normalized = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final fields = <String>[];
    final buffer = StringBuffer();
    for (var i = 0; i < normalized.length; i++) {
      final char = normalized[i];
      if (_delimiters.contains(char)) {
        final rest = normalized.substring(i + 1);
        if (_labelStart.hasMatch(rest)) {
          _flush(buffer, fields);
        } else {
          buffer.write(char);
        }
      } else {
        buffer.write(char);
      }
    }
    _flush(buffer, fields);
    return fields;
  }

  static void _flush(StringBuffer buffer, List<String> fields) {
    final text = buffer.toString().trim();
    buffer.clear();
    if (text.isNotEmpty) {
      fields.add(text);
    }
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
