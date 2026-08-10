import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'screens/main/home_screen.dart';
import 'services/patient_service.dart';
import 'services/queue_service.dart';
import 'viewmodels/patient_viewmodel.dart';
import 'viewmodels/queue_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  assert(
    supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty,
    'Set SUPABASE_URL & SUPABASE_ANON_KEY via --dart-define saat build',
  );
  await initializeDateFormatting('id_ID', null);

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseAnonKey,
  );

  final queueViewModel = QueueViewModel(service: SupabaseQueueService());
  final patientViewModel = PatientViewModel(service: SupabasePatientService());

  runApp(
    DashboardPasienApp(
      queueViewModel: queueViewModel,
      patientViewModel: patientViewModel,
    ),
  );
}

class DashboardPasienApp extends StatelessWidget {
  final QueueViewModel queueViewModel;
  final PatientViewModel patientViewModel;

  const DashboardPasienApp({
    super.key,
    required this.queueViewModel,
    required this.patientViewModel,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: queueViewModel),
        ChangeNotifierProvider.value(value: patientViewModel),
      ],
      child: MaterialApp(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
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
