import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/curriculum/curriculum_controller.dart';
import '../../core/curriculum/curriculum_models.dart';
import '../../core/data/app_controller.dart';
import '../../core/theme/theme_controller.dart';
import '../auth/session_controller.dart';
import '../shared/brand_mark.dart';
import '../shared/global_search_screen.dart';
import '../shared/settings_screen.dart';
import 'dashboard_screen.dart';
import 'library_screen.dart';
import 'note_reader_screen.dart';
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

  Future<void> _resumeLearning() async {
    final app = context.read<AppController>();
    final chapterId = await app.lastChapterForProgramme(widget.programme.id);
    for (final subject in widget.programme.subjects) {
      for (final chapter in subject.chapters) {
        if (chapter.id == chapterId) {
          if (!mounted) return;
          await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => NoteReaderScreen(subject: subject, chapter: chapter),
          ));
          return;
        }
      }
    }
    _openSubject(widget.programme.subjects.first.id);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final pages = [
      DashboardScreen(
        programme: widget.programme,
        onOpenSubject: _openSubject,
        onResume: _resumeLearning,
        onOpenTests: () => setState(() => _index = 2),
        onViewProgress: () => setState(() => _index = 3),
      ),
      LibraryScreen(programme: widget.programme, initialSubjectId: _librarySubjectId),
      TestsScreen(programme: widget.programme),
      const ProgressScreen(),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final content = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: IndexedStack(index: _index, children: pages),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        titleSpacing: wide ? 24 : 16,
        title: const Row(children: [BrandMark(compact: true), SizedBox(width: 20), Expanded(child: _ProgrammeTitle())]),
        actions: [
          IconButton(
            tooltip: 'Search SHIKHAR',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => GlobalSearchScreen(programme: widget.programme)),
            ),
            icon: const Icon(Icons.search_rounded),
          ),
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
              if (value == 'signout') await context.read<SessionController>().signOut();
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
              const PopupMenuItem(value: 'settings', child: ListTile(leading: Icon(Icons.settings_outlined), title: Text('Settings'))),
              const PopupMenuItem(value: 'programme', child: ListTile(leading: Icon(Icons.swap_horiz), title: Text('Change programme'))),
              const PopupMenuItem(value: 'signout', child: ListTile(leading: Icon(Icons.logout_outlined), title: Text('Sign out'))),
            ],
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: CircleAvatar(radius: 17, child: Text(session.profile?.fullName.characters.first.toUpperCase() ?? 'S')),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: wide
            ? Row(
                children: [
                  _rail(),
                  const VerticalDivider(width: 1),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
      bottomNavigationBar: wide ? null : _navigationBar(),
    );
  }

  Widget _rail() => NavigationRail(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        labelType: NavigationRailLabelType.all,
        leading: const SizedBox(height: 12),
        destinations: const [
          NavigationRailDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: Text('Home')),
          NavigationRailDestination(icon: Icon(Icons.local_library_outlined), selectedIcon: Icon(Icons.local_library), label: Text('Library')),
          NavigationRailDestination(icon: Icon(Icons.quiz_outlined), selectedIcon: Icon(Icons.quiz), label: Text('Practice')),
          NavigationRailDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: Text('Progress')),
        ],
      );

  NavigationBar _navigationBar() => NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.local_library_outlined), selectedIcon: Icon(Icons.local_library), label: 'Library'),
          NavigationDestination(icon: Icon(Icons.quiz_outlined), selectedIcon: Icon(Icons.quiz), label: 'Practice'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Progress'),
        ],
      );

  Future<void> _showSettings() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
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
}

class _ProgrammeTitle extends StatelessWidget {
  const _ProgrammeTitle();

  @override
  Widget build(BuildContext context) {
    final programme = context.watch<CurriculumController>().programme;
    if (programme == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(programme.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
        Text(programme.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }
}
