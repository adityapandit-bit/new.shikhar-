import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/curriculum/curriculum_controller.dart';
import '../../core/theme/theme_controller.dart';
import '../auth/session_controller.dart';
import '../shared/settings_screen.dart';
import '../students/library_screen.dart';
import 'whiteboard_screen.dart';

class TeacherShell extends StatefulWidget {
  const TeacherShell({super.key});

  @override
  State<TeacherShell> createState() => _TeacherShellState();
}

class _TeacherShellState extends State<TeacherShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final programme = context.watch<CurriculumController>().programme!;
    final session = context.watch<SessionController>();
    return Scaffold(
      appBar: AppBar(
        title: Text(_index == 0 ? 'Teaching studio' : 'Programme library'),
        actions: [
          IconButton(
            tooltip: 'Toggle theme',
            onPressed: () => context.read<ThemeController>().toggle(),
            icon: Icon(Theme.of(context).brightness == Brightness.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'settings') {
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
              }
              if (value == 'programme') await context.read<SessionController>().clearProgramme();
              if (value == 'signout') await context.read<SessionController>().signOut();
            },
            itemBuilder: (context) => [
              PopupMenuItem(enabled: false, child: Text(session.profile?.fullName ?? 'Teacher')),
              const PopupMenuDivider(),
              const PopupMenuItem(value: 'settings', child: Text('Settings')),
              const PopupMenuItem(value: 'programme', child: Text('Change programme')),
              const PopupMenuItem(value: 'signout', child: Text('Sign out')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [
            WhiteboardScreen(programmeId: programme.id),
            LibraryScreen(programme: programme),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.draw_outlined), label: 'Whiteboard'),
          NavigationDestination(icon: Icon(Icons.local_library_outlined), selectedIcon: Icon(Icons.local_library), label: 'Library'),
        ],
      ),
    );
  }
}
