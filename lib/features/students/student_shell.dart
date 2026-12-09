import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/theme/theme_controller.dart';
import '../auth/session_controller.dart';
import 'dashboard_screen.dart';
import 'library_screen.dart';
import 'progress_screen.dart';
import 'tests_screen.dart';

class StudentShell extends StatefulWidget {
  const StudentShell({super.key, required this.programme});

  final CurriculumProgramme programme;

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _index = 0;
  String? _librarySubjectId;

  void _openSubject(String subjectId) {
    setState(() {
      _librarySubjectId = subjectId;
      _index = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final pages = [
      DashboardScreen(programme: widget.programme, onOpenSubject: _openSubject),
      LibraryScreen(programme: widget.programme, initialSubjectId: _librarySubjectId),
      TestsScreen(programme: widget.programme),
      const ProgressScreen(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(['Dashboard', 'Library', 'Practice', 'Progress'][_index]),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: () => context.read<ThemeController>().toggle(),
            icon: Icon(Theme.of(context).brightness == Brightness.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Profile and settings',
            onSelected: (value) async {
              if (value == 'settings') await _showSettings();
              if (value == 'programme') await _changeProgramme();
              if (value == 'signout') await _signOut();
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                enabled: false,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(child: Text(session.profile?.fullName.characters.first.toUpperCase() ?? 'S')),
                  title: Text(session.profile?.fullName ?? 'Student'),
                  subtitle: Text(session.profile?.email ?? ''),
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'settings', child: ListTile(leading: Icon(Icons.palette_outlined), title: Text('Appearance'))),
              const PopupMenuItem(value: 'programme', child: ListTile(leading: Icon(Icons.swap_horiz), title: Text('Change programme'))),
              const PopupMenuItem(value: 'signout', child: ListTile(leading: Icon(Icons.logout_outlined), title: Text('Sign out'))),
            ],
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: CircleAvatar(
                radius: 17,
                child: Text(session.profile?.fullName.characters.first.toUpperCase() ?? 'S'),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(child: IndexedStack(index: _index, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.local_library_outlined), selectedIcon: Icon(Icons.local_library), label: 'Library'),
          NavigationDestination(icon: Icon(Icons.quiz_outlined), selectedIcon: Icon(Icons.quiz), label: 'Practice'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Progress'),
        ],
      ),
    );
  }

  Future<void> _showSettings() async {
    final theme = context.read<ThemeController>();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text('Appearance', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
            RadioListTile<ThemeMode>(
              title: const Text('System'),
              value: ThemeMode.system,
              groupValue: theme.mode,
              onChanged: (value) => theme.setMode(value!),
            ),
            RadioListTile<ThemeMode>(
              title: const Text('Light'),
              value: ThemeMode.light,
              groupValue: theme.mode,
              onChanged: (value) => theme.setMode(value!),
            ),
            RadioListTile<ThemeMode>(
              title: const Text('Dark'),
              value: ThemeMode.dark,
              groupValue: theme.mode,
              onChanged: (value) => theme.setMode(value!),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changeProgramme() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change programme?'),
        content: const Text('Your progress stays saved for each programme. You will return to programme selection.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Change')),
        ],
      ),
    );
    if (confirmed == true) await context.read<SessionController>().clearProgramme();
  }

  Future<void> _signOut() async {
    await context.read<SessionController>().signOut();
  }
}
