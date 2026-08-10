import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:dashboard_pasien/viewmodels/settings_viewmodel.dart';
import 'package:dashboard_pasien/core/constants/app_constants.dart';

/// Settings screen: theme toggle and app info.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.dark_mode_outlined),
            title: const Text('Mode Gelap'),
            subtitle: const Text('Tampilan gelap untuk kenyamanan mata'),
            trailing: Switch(
              value: settings.themeMode == ThemeMode.dark,
              onChanged: (_) => context.read<SettingsViewModel>().toggleTheme(),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Tentang'),
            subtitle: Text('$appName — v1.0.0'),
          ),
        ],
      ),
    );
  }
}
