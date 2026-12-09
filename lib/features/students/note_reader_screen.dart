import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/data/app_controller.dart';
import '../../core/utils/pdf_exporter.dart';
import '../shared/subject_icon.dart';

class NoteReaderScreen extends StatelessWidget {
  const NoteReaderScreen({super.key, required this.subject, required this.chapter});

  final CurriculumSubject subject;
  final CurriculumChapter chapter;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final completed = app.isChapterCompleted(chapter.id);
    WidgetsBinding.instance.addPostFrameCallback((_) => app.rememberChapter(chapter.id));
    final color = parseColor(subject.color);
    final chapterIndex = subject.chapters.indexWhere((item) => item.id == chapter.id);
    final nextChapter = chapterIndex >= 0 && chapterIndex < subject.chapters.length - 1 ? subject.chapters[chapterIndex + 1] : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(subject.name),
        actions: [
          IconButton(
            tooltip: 'Export PDF',
            onPressed: () => _exportPdf(context),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14)),
                  child: Icon(subjectIcon(subject.icon), color: color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CHAPTER ${chapterIndex + 1}', style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                      const SizedBox(height: 4),
                      Text(chapter.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(chapter.summary, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 15, height: 1.55)),
          const SizedBox(height: 24),
          ...chapter.sections.map(
            (section) => Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.auto_awesome_outlined, size: 18, color: color),
                      const SizedBox(width: 8),
                      Expanded(child: Text(section.heading, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(section.body, style: const TextStyle(fontSize: 14, height: 1.65)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            style: completed ? FilledButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.secondaryContainer, foregroundColor: Theme.of(context).colorScheme.onSecondaryContainer) : null,
            onPressed: () => app.setChapterCompleted(chapter.id, !completed),
            icon: Icon(completed ? Icons.check_circle : Icons.circle_outlined),
            label: Text(completed ? 'Chapter completed' : 'Mark as completed'),
          ),
          if (nextChapter != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => NoteReaderScreen(subject: subject, chapter: nextChapter)),
              ),
              icon: const Icon(Icons.arrow_forward),
              label: Text('Next: ${nextChapter.title}'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _exportPdf(BuildContext context) async {
    try {
      await PdfExporter.shareChapter(subject: subject, chapter: chapter);
    } catch (exception) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not create the PDF on this device.')));
      }
    }
  }
}
