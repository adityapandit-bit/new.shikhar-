import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/data/app_controller.dart';
import '../../core/utils/pdf_exporter.dart';
import '../shared/subject_icon.dart';
import 'practice_test_runner_screen.dart';

class NoteReaderScreen extends StatefulWidget {
  const NoteReaderScreen({super.key, required this.subject, required this.chapter});

  final CurriculumSubject subject;
  final CurriculumChapter chapter;

  @override
  State<NoteReaderScreen> createState() => _NoteReaderScreenState();
}

class _NoteReaderScreenState extends State<NoteReaderScreen> {
  final _scrollController = ScrollController();
  double _progress = 0;
  double _textScale = 1;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    final value = max <= 0 ? 1.0 : (_scrollController.offset / max).clamp(0, 1).toDouble();
    if ((value - _progress).abs() > 0.005) setState(() => _progress = value);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final completed = app.isChapterCompleted(widget.chapter.id);
    WidgetsBinding.instance.addPostFrameCallback((_) => app.rememberChapter(widget.chapter.id));
    final color = parseColor(widget.subject.color);
    final scheme = Theme.of(context).colorScheme;
    final chapterTests = widget.subject.testsForChapter(widget.chapter.id);
    final chapterIndex = widget.subject.chapters.indexWhere((item) => item.id == widget.chapter.id);
    final nextChapter = chapterIndex >= 0 && chapterIndex < widget.subject.chapters.length - 1 ? widget.subject.chapters[chapterIndex + 1] : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.subject.name),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(value: _progress, minHeight: 3, backgroundColor: scheme.surfaceContainerHighest, valueColor: AlwaysStoppedAnimation(color)),
        ),
        actions: [
          IconButton(
            tooltip: 'Adjust text size',
            onPressed: () => setState(() => _textScale = _textScale >= 1.3 ? 1.0 : _textScale + 0.15),
            icon: const Icon(Icons.text_increase_outlined),
          ),
          IconButton(
            tooltip: 'Export PDF',
            onPressed: widget.chapter.sections.isEmpty ? null : () => _exportPdf(context),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [color.withValues(alpha: 0.16), color.withValues(alpha: 0.05)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: color.withValues(alpha: 0.16)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(color: color.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(15)),
                      child: Icon(subjectIcon(widget.subject.icon), color: color),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('CHAPTER ${chapterIndex + 1} OF ${widget.subject.chapters.length}', style: TextStyle(color: color, fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 1.1)),
                          const SizedBox(height: 4),
                          Text('${(widget.chapter.summary.split(' ').length / 200).ceil()} min read · Synced note', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(widget.chapter.title, style: Theme.of(context).textTheme.headlineSmall),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(widget.chapter.summary, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant, fontSize: 15 * _textScale, height: 1.6)),
          const SizedBox(height: 24),
          if (widget.chapter.sections.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 20),
              child: Text('Notes are not published for this chapter yet.'),
            ),
          ...widget.chapter.sections.asMap().entries.map((entry) {
            final index = entry.key;
            final section = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: scheme.outlineVariant)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(color: color.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(10)),
                        child: Center(child: Text('${index + 1}', style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 12))),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(section.heading, style: Theme.of(context).textTheme.titleMedium)),
                    ],
                  ),
                  const SizedBox(height: 13),
                  Text(section.body, style: TextStyle(fontSize: 14 * _textScale, height: 1.7)),
                ],
              ),
            );
          }),
          if (chapterTests.isNotEmpty) ...[
            Text('Chapter practice', style: Theme.of(context).textTheme.titleMedium),
            for (final test in chapterTests)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(test.title),
                subtitle: Text('${test.totalQuestions} questions · ${test.isRemote ? 'Online' : 'Offline practice'}'),
                trailing: const Icon(Icons.play_circle_outline),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => PracticeTestRunnerScreen(test: test)),
                ),
              ),
          ],
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: scheme.primaryContainer.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(18)),
            child: Row(
              children: [
                Icon(Icons.tips_and_updates_outlined, color: scheme.primary, size: 20),
                const SizedBox(width: 11),
                Expanded(child: Text('Finish with a quick practice test to turn this chapter into long-term memory.', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12, height: 1.45))),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(color: scheme.surface.withValues(alpha: 0.96), border: Border(top: BorderSide(color: scheme.outlineVariant))),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: completed
                      ? FilledButton.styleFrom(backgroundColor: scheme.secondaryContainer, foregroundColor: scheme.onSecondaryContainer)
                      : null,
                  onPressed: widget.chapter.sections.isEmpty ? null : () => app.setChapterCompleted(widget.chapter.id, !completed),
                  icon: Icon(completed ? Icons.check_circle : Icons.circle_outlined, size: 19),
                  label: Text(completed ? 'Chapter completed' : 'Mark as completed'),
                ),
              ),
              if (nextChapter != null) ...[
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  tooltip: 'Next chapter',
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => NoteReaderScreen(subject: widget.subject, chapter: nextChapter)),
                  ),
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportPdf(BuildContext context) async {
    try {
      await PdfExporter.shareChapter(subject: widget.subject, chapter: widget.chapter);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PDF exported. Check your downloads.')));
      }
    } catch (exception) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not create the PDF on this device.')));
      }
    }
  }
}
