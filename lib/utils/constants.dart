// API Configuration
// Set via --dart-define=API_BASE_URL=https://script.google.com/macros/s/DEPLOYMENT_ID/exec
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: '',
);

// Date format constants
const String dateFormatApi = 'yyyy-MM-dd';
const String dateFormatDisplay = 'dd MMMM yyyy';
const String dateFormatDisplayShort = 'dd MMM';
const String timeFormatDisplay = 'HH:mm';

// App constants
const String appName = 'Dashboard Pasien';
const String queueDateKey = 'current_queue_date';
const String cachedQueuePrefix = 'cached_queue_';
const String cachedPatientsPrefix = 'cached_patients_';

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
