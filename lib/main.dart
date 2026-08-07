import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:dashboard_pasien/providers/queue_provider.dart';
import 'package:dashboard_pasien/providers/patient_provider.dart';
import 'package:dashboard_pasien/screens/home_screen.dart';
import 'package:dashboard_pasien/services/api_service.dart';
import 'package:dashboard_pasien/services/storage_service.dart';
import 'package:dashboard_pasien/utils/constants.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  assert(
    apiBaseUrl.isNotEmpty,
    'Set API_BASE_URL via --dart-define=API_BASE_URL=... saat build',
  );
  await initializeDateFormatting('id_ID', null);

  final storage = await StorageService.create();
  final api = ApiService(baseUrl: apiBaseUrl);
  final queueProvider = QueueProvider(api: api, storage: storage);
  final patientProvider = PatientProvider(api: api, storage: storage);
  await patientProvider.restorePending();
  patientProvider.sync();

  runApp(
    DashboardPasienApp(
      queueProvider: queueProvider,
      patientProvider: patientProvider,
    ),
  );
}

class DashboardPasienApp extends StatelessWidget {
  final QueueProvider queueProvider;
  final PatientProvider patientProvider;

  const DashboardPasienApp({
    super.key,
    required this.queueProvider,
    required this.patientProvider,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: queueProvider),
        ChangeNotifierProvider.value(value: patientProvider),
      ],
      child: MaterialApp(
        title: appName,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF00695C),
            brightness: Brightness.light,
          ),
          appBarTheme: const AppBarTheme(centerTitle: false),
          inputDecorationTheme: InputDecorationTheme(
            border: const OutlineInputBorder(),
            filled: true,
            fillColor: const Color(0xFFF5F5F5),
          ),
          cardTheme: CardThemeData(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
          ),
        ),
        locale: const Locale('id', 'ID'),
        supportedLocales: const [Locale('id', 'ID')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const HomeScreen(),
      ),
    );
  }
}
