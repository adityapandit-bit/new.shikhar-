import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/data/app_controller.dart';
import '../auth/session_controller.dart';
import '../shared/subject_icon.dart';
import 'note_reader_screen.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, required this.programme, this.initialSubjectId});

  final CurriculumProgramme programme;
  final String? initialSubjectId;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String? _subjectId;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _subjectId = widget.initialSubjectId;
  }

  @override
  void didUpdateWidget(covariant LibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialSubjectId != oldWidget.initialSubjectId && widget.initialSubjectId != null) {
      _subjectId = widget.initialSubjectId;
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final assignedClassId = context.watch<SessionController>().profile?.assignedClassId;
    final query = _query.trim().toLowerCase();
    final selectedSubjects = _subjectId == null ? widget.programme.subjects : widget.programme.subjects.where((subject) => subject.id == _subjectId).toList();
    final subjects = selectedSubjects.where((subject) {
      if (query.isEmpty) return true;
      if ('${subject.name} ${subject.description}'.toLowerCase().contains(query)) return true;
      return subject.chapters.any((chapter) => chapter.title.toLowerCase().contains(query));
    }).toList();
    final resources = app.resources
        .where((resource) => resource.programmeId == widget.programme.id)
        .where((resource) => resource.classId != null && resource.classId == assignedClassId)
        .where((resource) => query.isEmpty || '${resource.title} ${resource.description}'.toLowerCase().contains(query))
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Text(
          'Your class library',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.7),
        ),
        const SizedBox(height: 5),
        Text(
          'Admin-published notes are synced to this device. Read, revise and export a PDF anytime.',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.45),
        ),
        const SizedBox(height: 18),
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: 'Search subjects, chapters or resources',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(onPressed: () => setState(() => _query = ''), icon: const Icon(Icons.clear)),
          ),
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(label: const Text('All subjects'), selected: _subjectId == null, onSelected: (_) => setState(() => _subjectId = null)),
              ),
              ...widget.programme.subjects.map(
                (subject) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    avatar: Icon(subjectIcon(subject.icon), size: 16, color: parseColor(subject.color)),
                    label: Text(subject.name),
                    selected: _subjectId == subject.id,
                    onSelected: (_) => setState(() => _subjectId = subject.id),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        if (resources.isNotEmpty) ...[
          _LibrarySectionTitle('Shared resources', 'Links published for your approved class'),
          const SizedBox(height: 10),
          ...resources.map((resource) => _ResourceCard(resource: resource)),
          const SizedBox(height: 22),
        ],
        _LibrarySectionTitle('Chapter notes', '${subjects.fold<int>(0, (sum, subject) => sum + _chaptersFor(subject).length)} chapters in this view'),
        const SizedBox(height: 12),
          if (subjects.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('No notes or resources match your search.'),
            )
          else if (subjects.every((subject) => subject.chapters.isEmpty))
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('This programme uses full practice papers. Open the Practice tab to begin.'),
            )
          else
          ...subjects.where((subject) => subject.chapters.isNotEmpty).map(
                (subject) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _SubjectNotesCard(
                    subject: subject,
                    chapters: _chaptersFor(subject),
                    initiallyExpanded: _subjectId == subject.id,
                    isCompleted: app.isChapterCompleted,
                  ),
                ),
              ),
      ],
    );
  }

  List<CurriculumChapter> _chaptersFor(CurriculumSubject subject) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty || '${subject.name} ${subject.description}'.toLowerCase().contains(query)) {
      return subject.chapters;
    }
    return subject.chapters.where((chapter) => chapter.title.toLowerCase().contains(query)).toList();
  }
}

class _LibrarySectionTitle extends StatelessWidget {
  const _LibrarySectionTitle(this.title, this.subtitle);

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
        const SizedBox(height: 2),
        Text(subtitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
      ],
    );
  }
}

class _SubjectNotesCard extends StatelessWidget {
  const _SubjectNotesCard({required this.subject, required this.chapters, required this.initiallyExpanded, required this.isCompleted});

  final CurriculumSubject subject;
  final List<CurriculumChapter> chapters;
  final bool initiallyExpanded;
  final bool Function(String chapterId) isCompleted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = parseColor(subject.color);
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: scheme.outlineVariant)),
        child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(13)),
          child: Icon(subjectIcon(subject.icon), color: color),
        ),
        title: Text(subject.name, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text('${chapters.length} chapters', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        children: chapters
            .map(
              (chapter) => ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                leading: Icon(
                  isCompleted(chapter.id) ? Icons.check_circle : Icons.circle_outlined,
                  color: isCompleted(chapter.id) ? scheme.primary : scheme.outlineVariant,
                ),
                title: Text(chapter.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: Text(chapter.sections.isEmpty ? 'Notes not published yet' : '${chapter.sections.length} note sections', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => NoteReaderScreen(subject: subject, chapter: chapter)),
                ),
              ),
            )
            .toList(),
        ),
      ),
    );
  }
}

class _ResourceCard extends StatelessWidget {
  const _ResourceCard({required this.resource});

  final ResourceItem resource;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: scheme.outlineVariant)),
        leading: const Icon(Icons.link),
        title: Text(resource.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(resource.description.isEmpty ? resource.url : resource.description, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: IconButton(
          icon: const Icon(Icons.open_in_new),
          onPressed: () async {
            final uri = Uri.tryParse(resource.url);
            if (uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open this link.')));
            }
          },
        ),
      ),
    );
  }
}
