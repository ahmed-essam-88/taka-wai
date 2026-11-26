import 'package:flutter/material.dart';
import '../../features/academy/presentation/academy_page.dart';
import '../../features/authentication/presentation/auth_page.dart';
import '../../features/challenges/presentation/challenges_page.dart';
import '../../features/dashboard/presentation/dashboard_page.dart';
import '../../features/devices/presentation/device_form.dart';
import '../../features/devices/presentation/devices_page.dart';
import '../../features/recommendations/presentation/insights_page.dart';
import '../../features/reports/presentation/reports_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../l10n/strings.dart';
import '../constants/brand.dart';
import 'common.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final pages = <Widget>[
      DashboardPage(onSeeInsights: () => setState(() => _i = 2)),
      const DevicesPage(),
      const InsightsPage(),
      const ReportsPage(),
      const MorePage(),
    ];
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: KeyedSubtree(key: ValueKey(_i), child: pages[_i]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (v) => setState(() => _i = v),
        destinations: [
          NavigationDestination(icon: const Icon(Icons.dashboard_outlined), selectedIcon: const Icon(Icons.dashboard_rounded), label: l.t('nav_home')),
          NavigationDestination(icon: const Icon(Icons.devices_other_outlined), selectedIcon: const Icon(Icons.devices_other_rounded), label: l.t('nav_devices')),
          NavigationDestination(icon: const Icon(Icons.tips_and_updates_outlined), selectedIcon: const Icon(Icons.tips_and_updates_rounded), label: l.t('nav_insights')),
          NavigationDestination(icon: const Icon(Icons.bar_chart_outlined), selectedIcon: const Icon(Icons.bar_chart_rounded), label: l.t('nav_reports')),
          NavigationDestination(icon: const Icon(Icons.grid_view_outlined), selectedIcon: const Icon(Icons.grid_view_rounded), label: l.t('nav_more')),
        ],
      ),
    );
  }
}

class MorePage extends StatelessWidget {
  const MorePage({super.key});
  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    Widget item(IconData i, String t, Widget page, Color c) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: PremiumCard(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page)),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                child: Icon(i, color: c),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700))),
              Icon(l.ar ? Icons.chevron_left_rounded : Icons.chevron_right_rounded),
            ]),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(l.t('more_title'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        item(Icons.calculate_rounded, l.t('more_calc'), const DeviceFormPage(quick: true), Brand.blue),
        item(Icons.emoji_events_rounded, l.t('more_challenges'), const ChallengesPage(), Brand.orange),
        item(Icons.school_rounded, l.t('more_academy'), const AcademyPage(), Brand.green),
        item(Icons.person_rounded, l.t('more_account'), const AuthPage(), Brand.sky),
        item(Icons.settings_rounded, l.t('more_settings'), const SettingsPage(), Brand.navy),
      ]),
    );
  }
}
