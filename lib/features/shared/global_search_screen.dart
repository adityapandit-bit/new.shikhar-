import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/data/app_controller.dart';
import '../auth/session_controller.dart';
import '../students/note_reader_screen.dart';
import '../students/practice_test_runner_screen.dart';
import 'subject_icon.dart';

class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key, required this.programme});

  final CurriculumProgramme programme;

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final assignedClassId = context.watch<SessionController>().profile?.assignedClassId;
    final query = _query.trim().toLowerCase();
    final entries = _entries(app.resources, assignedClassId: assignedClassId);
    final results = query.isEmpty
        ? entries.take(6).toList()
        : entries.where((entry) => '${entry.title} ${entry.subtitle} ${entry.type}'.toLowerCase().contains(query)).take(40).toList();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Search SHIKHAR'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(76),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
            child: TextField(
              controller: _controller,
              autofocus: true,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Chapters, tests, resources…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Row(
              children: [
                Text(query.isEmpty ? 'Quick access' : '${results.length} result${results.length == 1 ? '' : 's'}', style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                if (query.isEmpty) Text('${widget.programme.title} only', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 12),
            if (results.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(color: scheme.surfaceContainerHighest.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(20)),
                child: Column(
                  children: [
                    Icon(Icons.search_off_outlined, size: 34, color: scheme.onSurfaceVariant),
                    const SizedBox(height: 12),
                    Text('Nothing found for “${_query.trim()}”', style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
                    const SizedBox(height: 6),
                    Text('Try a chapter name, subject or test title.', textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant)),
                  ],
                ),
              )
            else
              ...results.map((entry) => _ResultTile(entry: entry)),
          ],
        ),
      ),
    );
  }

  List<_SearchEntry> _entries(List<ResourceItem> resources, {required String? assignedClassId}) {
    final entries = <_SearchEntry>[];
    for (final subject in widget.programme.subjects) {
      final color = parseColor(subject.color);
      for (final chapter in subject.chapters) {
        entries.add(_SearchEntry(
          title: chapter.title,
          subtitle: '${subject.name} · Chapter note',
          type: 'Note',
          icon: subjectIcon(subject.icon),
          color: color,
          onTap: () => _openNote(subject, chapter),
        ));
      }
      for (final test in subject.tests) {
        entries.add(_SearchEntry(
          title: test.title,
          subtitle: '${test.subjectName} · ${test.totalQuestions} MCQs · ${test.durationMinutes} min',
          type: 'Test',
          icon: Icons.quiz_outlined,
          color: color,
          onTap: () => _openTest(test),
        ));
      }
    }
    for (final resource in resources.where((item) => item.programmeId == widget.programme.id && item.classId != null && item.classId == assignedClassId)) {
      entries.add(_SearchEntry(
        title: resource.title,
        subtitle: resource.description.isEmpty ? 'Shared resource' : resource.description,
        type: 'Resource',
        icon: Icons.link_outlined,
        color: Theme.of(context).colorScheme.tertiary,
        onTap: () => _openResource(resource),
      ));
    }
    return entries;
  }

  void _openNote(CurriculumSubject subject, CurriculumChapter chapter) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NoteReaderScreen(subject: subject, chapter: chapter)));
  }

  void _openTest(PracticeTest test) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PracticeTestRunnerScreen(test: test)));
  }

  Future<void> _openResource(ResourceItem resource) async {
    final uri = Uri.tryParse(resource.url);
    if (uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open this resource.')));
  }
}

class _SearchEntry {
  const _SearchEntry({required this.title, required this.subtitle, required this.type, required this.icon, required this.color, required this.onTap});

  final String title;
  final String subtitle;
  final String type;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.entry});

  final _SearchEntry entry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(17), border: Border.all(color: scheme.outlineVariant)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: entry.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(13)),
          child: Icon(entry.icon, color: entry.color, size: 20),
        ),
        title: Text(entry.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(entry.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11.5)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: scheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(999)),
          child: Text(entry.type, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: scheme.onSurfaceVariant)),
        ),
        onTap: entry.onTap,
      ),
    );
  }
}
