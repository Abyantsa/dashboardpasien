import 'package:flutter/material.dart';
import 'package:dashboard_pasien/screens/main/home_screen.dart';
import 'package:dashboard_pasien/screens/features/queue_history/queue_history_screen.dart';
import 'package:dashboard_pasien/screens/features/settings/settings_screen.dart';

/// Root scaffold with bottom navigation between main features.
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _index = 0;
  final Set<int> _visited = {0};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const HomeScreen(),
          if (_visited.contains(1))
            const QueueHistoryScreen()
          else
            const SizedBox.shrink(),
          if (_visited.contains(2))
            const SettingsScreen()
          else
            const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() {
            _visited.add(i);
            _index = i;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.queue_outlined),
            selectedIcon: Icon(Icons.queue),
            label: 'Antrian',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'Riwayat',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
