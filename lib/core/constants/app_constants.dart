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
  'umur': 'age',
  'keluhan': 'complaint',
  'telp': 'phoneNumber',
  'telepon': 'phoneNumber',
  'no hp': 'phoneNumber',
  'no hp/wa': 'phoneNumber',
};
