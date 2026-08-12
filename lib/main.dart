import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/supabase_config.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_store.dart';
import 'screens/main/main_navigation_screen.dart';
import 'services/patient_service.dart';
import 'services/queue_service.dart';
import 'services/realtime_service.dart';
import 'viewmodels/patient_viewmodel.dart';
import 'viewmodels/queue_viewmodel.dart';
import 'viewmodels/settings_viewmodel.dart';
import 'viewmodels/stats_viewmodel.dart';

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

  final prefs = await SharedPreferences.getInstance();
  final queueService = SupabaseQueueService();
  final queueViewModel = QueueViewModel(
    service: queueService,
    realtime: SupabaseRealtimeService(),
  );
  final patientViewModel = PatientViewModel(service: SupabasePatientService());
  final statsViewModel = StatsViewModel(service: queueService);
  final settingsViewModel = SettingsViewModel(store: ThemeModeStore(prefs));

  runApp(
    DashboardPasienApp(
      queueViewModel: queueViewModel,
      patientViewModel: patientViewModel,
      statsViewModel: statsViewModel,
      settingsViewModel: settingsViewModel,
    ),
  );
}

class DashboardPasienApp extends StatelessWidget {
  final QueueViewModel queueViewModel;
  final PatientViewModel patientViewModel;
  final StatsViewModel statsViewModel;
  final SettingsViewModel settingsViewModel;

  const DashboardPasienApp({
    super.key,
    required this.queueViewModel,
    required this.patientViewModel,
    required this.statsViewModel,
    required this.settingsViewModel,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: queueViewModel),
        ChangeNotifierProvider.value(value: patientViewModel),
        ChangeNotifierProvider.value(value: statsViewModel),
        ChangeNotifierProvider.value(value: settingsViewModel),
      ],
      child: Builder(
        builder: (context) {
          final themeMode = context.watch<SettingsViewModel>().themeMode;
          return MaterialApp(
            title: appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            locale: const Locale('id', 'ID'),
            supportedLocales: const [Locale('id', 'ID')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const MainNavigationScreen(),
          );
        },
      ),
    );
  }
}
