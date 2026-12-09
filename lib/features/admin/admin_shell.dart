import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/curriculum/curriculum_controller.dart';
import '../../core/data/app_controller.dart';
import '../../core/theme/theme_controller.dart';
import '../auth/session_controller.dart';
import '../shared/settings_screen.dart';
import 'admin_reports_screen.dart';
import 'resource_management_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    return Scaffold(
      appBar: AppBar(
        title: Text(['Admin overview', 'Resources', 'Reports'][_index]),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: () => context.read<ThemeController>().toggle(),
            icon: Icon(Theme.of(context).brightness == Brightness.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Admin menu',
            onSelected: (value) async {
              if (value == 'settings') {
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
              }
              if (value == 'programme') await context.read<SessionController>().clearProgramme();
              if (value == 'signout') await context.read<SessionController>().signOut();
            },
            itemBuilder: (context) => [
              PopupMenuItem(enabled: false, child: Text(session.profile?.fullName ?? 'Admin')),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'settings', child: Text('Settings')),
              const PopupMenuItem(value: 'programme', child: Text('Change programme')),
              const PopupMenuItem(value: 'signout', child: Text('Sign out')),
            ],
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: CircleAvatar(child: Text(session.profile?.fullName.characters.first.toUpperCase() ?? 'A')),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [
            _AdminDashboard(onResources: () => setState(() => _index = 1), onReports: () => setState(() => _index = 2)),
            const ResourceManagementScreen(),
            const AdminReportsScreen(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.admin_panel_settings_outlined), selectedIcon: Icon(Icons.admin_panel_settings), label: 'Overview'),
          NavigationDestination(icon: Icon(Icons.link_outlined), selectedIcon: Icon(Icons.link), label: 'Resources'),
          NavigationDestination(icon: Icon(Icons.analytics_outlined), selectedIcon: Icon(Icons.analytics), label: 'Reports'),
        ],
      ),
    );
  }
}

class _AdminDashboard extends StatelessWidget {
  const _AdminDashboard({required this.onResources, required this.onReports});

  final VoidCallback onResources;
  final VoidCallback onReports;

  @override
  Widget build(BuildContext context) {
    final curriculum = context.watch<CurriculumController>();
    final app = context.watch<AppController>();
    final programmes = curriculum.manifest?.programmes ?? const [];
    final packCount = programmes.fold<int>(0, (sum, programme) => sum + programme.packs.length);
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Text('Content command centre', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.7)),
        const SizedBox(height: 5),
        Text('Manage local resources and monitor learning activity. No AI, no external backend.', style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45)),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [const Color(0xFF064E3B), const Color(0xFF087F5B)]),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.verified_outlined, color: Colors.white, size: 30),
              const SizedBox(height: 16),
              const Text('Built for focused learning', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.6)),
              const SizedBox(height: 8),
              Text('$packCount offline packs across ${programmes.length} programmes, with strict programme separation and local data storage.', style: TextStyle(color: Colors.white.withValues(alpha: 0.78), height: 1.5)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _DashboardMetric(label: 'Programmes', value: '${programmes.length}', icon: Icons.school_outlined),
            _DashboardMetric(label: 'Content packs', value: '$packCount', icon: Icons.inventory_2_outlined),
            _DashboardMetric(label: 'Resources', value: '${app.resources.length}', icon: Icons.link_outlined),
          ],
        ),
        const SizedBox(height: 24),
        Text('Quick actions', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        _QuickAction(
          icon: Icons.link_outlined,
          title: 'Manage resources',
          subtitle: 'Add or remove programme links, PDFs and videos',
          onTap: onResources,
        ),
        const SizedBox(height: 10),
        _QuickAction(
          icon: Icons.analytics_outlined,
          title: 'View learning reports',
          subtitle: 'See local profiles, attempts and accuracy',
          onTap: onReports,
        ),
        const SizedBox(height: 24),
        Text('Programme coverage', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        ...programmes.map(
          (programme) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: scheme.outlineVariant)),
            child: Row(
              children: [
                Icon(programme.id == 'nda' ? Icons.shield_outlined : Icons.school_outlined, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(programme.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(programme.subtitle, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
                    ],
                  ),
                ),
                Text('${programme.packs.length} packs', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardMetric extends StatelessWidget {
  const _DashboardMetric({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: scheme.outlineVariant)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(height: 12),
          Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900)),
          Text(label, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.title, required this.subtitle, required this.onTap});

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: scheme.outlineVariant)),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(subtitle, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
