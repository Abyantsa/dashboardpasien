import 'package:uuid/uuid.dart';
import 'package:dashboard_pasien/core/utils/date_utils.dart';

/// Queue status enum
enum QueueStatus {
  waiting('waiting', 'Menunggu', 0xFFFFC107), // Amber
  called('called', 'Dipanggil', 0xFF2196F3), // Blue
  served('served', 'Dilayani', 0xFF4CAF50), // Green
  cancelled('cancelled', 'Batal', 0xFFF44336); // Red

  const QueueStatus(this.value, this.label, this.colorValue);

  final String value;
  final String label;
  final int colorValue;

  /// Get color from colorValue
  int get color => colorValue;

  /// Create from string value
  static QueueStatus fromString(String value) {
    return QueueStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => QueueStatus.waiting,
    );
  }

  @override
  String toString() => value;
}

/// Patient data model mapping to the `patients` table.
class Patient {
  final String id;
  final String name;
  final String? nik;
  final String? birthPlace;
  final DateTime? birthDate;
  final String? dusun;
  final String? rt;
  final String? rw;
  final String? desa;
  final String? kecamatan;
  final String phoneNumber;
  final DateTime registeredAt;
  final QueueStatus status;
  final int queueNumber;
  final DateTime queueDate;

  Patient({
    required this.id,
    required this.name,
    this.nik,
    this.birthPlace,
    this.birthDate,
    this.dusun,
    this.rt,
    this.rw,
    this.desa,
    this.kecamatan,
    required this.phoneNumber,
    required this.registeredAt,
    required this.status,
    required this.queueNumber,
    required this.queueDate,
  });

  /// Create a new patient with auto-generated ID and current timestamp
  factory Patient.create({
    required String name,
    String? nik,
    String? birthPlace,
    DateTime? birthDate,
    String? dusun,
    String? rt,
    String? rw,
    String? desa,
    String? kecamatan,
    required String phoneNumber,
    required int queueNumber,
    required DateTime queueDate,
  }) {
    return Patient(
      id: const Uuid().v4(),
      name: name,
      nik: nik,
      birthPlace: birthPlace,
      birthDate: birthDate,
      dusun: dusun,
      rt: rt,
      rw: rw,
      desa: desa,
      kecamatan: kecamatan,
      phoneNumber: phoneNumber,
      registeredAt: DateTime.now(),
      status: QueueStatus.waiting,
      queueNumber: queueNumber,
      queueDate: queueDate,
    );
  }

  /// Create from JSON (Supabase/PostgREST response, snake_case columns)
  factory Patient.fromJson(Map<String, dynamic> json) {
    return Patient(
      id: json['id'] as String,
      name: json['name'] as String,
      nik: json['nik'] as String?,
      birthPlace: json['birth_place'] as String?,
      birthDate: json['birth_date'] != null
          ? DateTime.parse(json['birth_date'] as String)
          : null,
      dusun: json['dusun'] as String?,
      rt: json['rt'] as String?,
      rw: json['rw'] as String?,
      desa: json['desa'] as String?,
      kecamatan: json['kecamatan'] as String?,
      phoneNumber: json['phone_number'] as String? ?? '',
      registeredAt: DateTime.parse(json['registered_at'] as String),
      status: QueueStatus.fromString(json['status'] as String),
      queueNumber: json['queue_number'] as int,
      queueDate: AppDateUtils.parseFromApi(json['queue_date'] as String),
    );
  }

  /// Convert to JSON for Supabase insert/update
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'nik': nik,
      'birth_place': birthPlace,
      'birth_date': birthDate?.toIso8601String().split('T').first,
      'dusun': dusun,
      'rt': rt,
      'rw': rw,
      'desa': desa,
      'kecamatan': kecamatan,
      'phone_number': phoneNumber,
      'registered_at': registeredAt.toUtc().toIso8601String(),
      'status': status.value,
      'queue_number': queueNumber,
      'queue_date': AppDateUtils.formatForApi(queueDate),
    };
  }

  /// Create a copy with updated fields
  Patient copyWith({
    String? id,
    String? name,
    String? nik,
    String? birthPlace,
    DateTime? birthDate,
    String? dusun,
    String? rt,
    String? rw,
    String? desa,
    String? kecamatan,
    String? phoneNumber,
    DateTime? registeredAt,
    QueueStatus? status,
    int? queueNumber,
    DateTime? queueDate,
  }) {
    return Patient(
      id: id ?? this.id,
      name: name ?? this.name,
      nik: nik ?? this.nik,
      birthPlace: birthPlace ?? this.birthPlace,
      birthDate: birthDate ?? this.birthDate,
      dusun: dusun ?? this.dusun,
      rt: rt ?? this.rt,
      rw: rw ?? this.rw,
      desa: desa ?? this.desa,
      kecamatan: kecamatan ?? this.kecamatan,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      registeredAt: registeredAt ?? this.registeredAt,
      status: status ?? this.status,
      queueNumber: queueNumber ?? this.queueNumber,
      queueDate: queueDate ?? this.queueDate,
    );
  }

  @override
  String toString() {
    return 'Patient(id: $id, name: $name, queueNumber: $queueNumber, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Patient && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
