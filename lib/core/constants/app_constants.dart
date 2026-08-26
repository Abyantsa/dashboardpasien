// Date format constants
const String dateFormatApi = 'yyyy-MM-dd';
const String dateFormatDisplay = 'dd MMMM yyyy';
const String dateFormatDisplayShort = 'dd MMM';
const String timeFormatDisplay = 'HH:mm';

// App constants
const String appName = 'Dashboard Pasien';

// Queue statuses
const List<String> queueStatuses = ['waiting', 'called', 'served', 'cancelled'];

// Template parsing
const Map<String, String> templateFieldMap = {
  'nama': 'name',
  'nik': 'nik',
  'tempat lahir': 'birthPlace',
  'tanggal lahir': 'birthDate',
  'ttl': 'birthPlace',
  'dusun': 'dusun',
  'rt': 'rt',
  'rw': 'rw',
  'desa': 'desa',
  'kelurahan': 'desa',
  'kecamatan': 'kecamatan',
  'kec': 'kecamatan',
  'no telpon': 'phoneNumber',
  'no wa': 'phoneNumber',
  'whatsapp': 'phoneNumber',
  'telp': 'phoneNumber',
  'telepon': 'phoneNumber',
  'no hp': 'phoneNumber',
  'no hp/wa': 'phoneNumber',
};
