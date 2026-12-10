import 'dart:convert';

import 'package:flutter/material.dart';

import '../../core/supabase/supabase_repository.dart';

class AdminContentScreen extends StatefulWidget {
  const AdminContentScreen({super.key});

  @override
  State<AdminContentScreen> createState() => _AdminContentScreenState();
}

class _AdminContentScreenState extends State<AdminContentScreen> {
  final _repository = SupabaseRepository();
  List<LearningClass> _classes = [];
  List<LearningSubject> _subjects = [];
  List<LearningChapter> _chapters = [];
  String? _classId;
  String? _subjectId;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    setState(() => _loading = true);
    try {
      final classes = await _repository.listClasses();
      if (!mounted) return;
      setState(() {
        _classes = classes;
        _classId = classes.isEmpty ? null : classes.first.id;
        _loading = false;
      });
      if (_classId != null) await _loadSubjects(_classId!);
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load classes. $exception';
        _loading = false;
      });
    }
  }

  Future<void> _loadSubjects(String classId) async {
    setState(() => _loading = true);
    try {
      final subjects = await _repository.listSubjects(classId);
      if (!mounted) return;
      setState(() {
        _subjects = subjects;
        _subjectId = subjects.isEmpty ? null : subjects.first.id;
        _chapters = [];
        _loading = false;
      });
      if (_subjectId != null) await _loadChapters(_subjectId!);
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load subjects. $exception';
        _loading = false;
      });
    }
  }

  Future<void> _loadChapters(String subjectId) async {
    setState(() => _loading = true);
    try {
      final chapters = await _repository.listChapters(subjectId);
      if (!mounted) return;
      setState(() {
        _chapters = chapters;
        _loading = false;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load chapters. $exception';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text('Chapter CMS', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.7)),
        const SizedBox(height: 5),
        Text('Create classes and subjects, edit chapter notes, manage topics and control publication. JSON import uses the same validated server function.', style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45)),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          children: [
            FilledButton.icon(onPressed: _openClassForm, icon: const Icon(Icons.add), label: const Text('Add class')),
            FilledButton.tonalIcon(onPressed: _classId == null ? null : _openSubjectForm, icon: const Icon(Icons.add), label: const Text('Add subject')),
            OutlinedButton.icon(onPressed: _openImport, icon: const Icon(Icons.upload_file_outlined), label: const Text('JSON import')),
          ],
        ),
        const SizedBox(height: 18),
        if (_classes.isNotEmpty)
          DropdownButtonFormField<String>(
            key: ValueKey('class-${_classes.length}-${_classId ?? ''}'),
            initialValue: _classId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Class'),
            items: _classes.map((item) => DropdownMenuItem(value: item.id, child: Text(item.name))).toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() => _classId = value);
              _loadSubjects(value);
            },
          ),
        if (_subjects.isNotEmpty) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('subject-${_subjects.length}-${_subjectId ?? ''}'),
            initialValue: _subjectId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Subject'),
            items: _subjects.map((item) => DropdownMenuItem(value: item.id, child: Text(item.name))).toList(),
            onChanged: (value) {
              if (value == null) return;
              setState(() => _subjectId = value);
              _loadChapters(value);
            },
          ),
        ],
        const SizedBox(height: 20),
        if (_error != null) _InlineError(message: _error!, onRetry: _loadClasses),
        if (_loading)
          const Center(child: CircularProgressIndicator())
        else if (_subjectId == null)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: scheme.surfaceContainerHighest.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(18)),
            child: const Text('Choose a class and subject, or add the first subject to begin.'),
          )
        else ...[
          Row(
            children: [
              Expanded(child: Text('Chapters', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900))),
              FilledButton.tonalIcon(
                onPressed: () => _openChapterForm(),
                icon: const Icon(Icons.add),
                label: const Text('Add chapter'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_chapters.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: scheme.surfaceContainerHighest.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(18)),
              child: const Text('No chapters yet. Add one manually or import a JSON curriculum.'),
            )
          else
            ..._chapters.map((chapter) => _ChapterCard(
                  chapter: chapter,
                  onEdit: () => _openChapterForm(chapter: chapter),
                  onTopics: () => _openTopics(chapter),
                  onPublish: (value) => _togglePublish(chapter, value),
                  onDelete: () => _deleteChapter(chapter),
                )),
        ],
      ],
    );
  }

  Future<void> _openClassForm() async {
    final nameController = TextEditingController();
    final programmeController = TextEditingController();
    final orderController = TextEditingController(text: '0');
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add class'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(controller: nameController, decoration: const InputDecoration(labelText: 'Class name'), validator: (value) => (value?.trim().isEmpty ?? true) ? 'Required' : null),
              TextFormField(controller: programmeController, decoration: const InputDecoration(labelText: 'Programme ID (optional)', hintText: 'cbse-11')),
              TextFormField(controller: orderController, decoration: const InputDecoration(labelText: 'Sort order'), keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              try {
                await _repository.saveClass(
                  name: nameController.text,
                  programmeId: programmeController.text.trim().isEmpty ? null : programmeController.text.trim(),
                  isActive: true,
                  sortOrder: int.tryParse(orderController.text) ?? 0,
                );
                if (context.mounted) Navigator.pop(context, true);
              } catch (exception) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$exception')));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) await _loadClasses();
  }

  Future<void> _openSubjectForm() async {
    final classId = _classId;
    if (classId == null) return;
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add subject'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(controller: nameController, decoration: const InputDecoration(labelText: 'Subject name'), validator: (value) => (value?.trim().isEmpty ?? true) ? 'Required' : null),
              TextFormField(controller: descriptionController, maxLines: 2, decoration: const InputDecoration(labelText: 'Description')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              try {
                await _repository.saveSubject(classId: classId, name: nameController.text, description: descriptionController.text, isActive: true);
                if (context.mounted) Navigator.pop(context, true);
              } catch (exception) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$exception')));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) await _loadSubjects(classId);
  }

  Future<void> _openChapterForm({LearningChapter? chapter}) async {
    final subjectId = _subjectId;
    if (subjectId == null) return;
    final titleController = TextEditingController(text: chapter?.title ?? '');
    final descriptionController = TextEditingController(text: chapter?.description ?? '');
    final numberController = TextEditingController(text: '${chapter?.chapterNumber ?? _chapters.length + 1}');
    var published = chapter?.isPublished ?? false;
    final formKey = GlobalKey<FormState>();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: StatefulBuilder(
            builder: (context, setSheetState) => Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(chapter == null ? 'Add chapter' : 'Edit chapter', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 16),
                  TextFormField(controller: titleController, decoration: const InputDecoration(labelText: 'Title'), validator: (value) => (value?.trim().length ?? 0) < 2 ? 'Enter a title.' : null),
                  const SizedBox(height: 12),
                  TextFormField(controller: descriptionController, maxLines: 4, decoration: const InputDecoration(labelText: 'Summary / description')),
                  const SizedBox(height: 12),
                  TextFormField(controller: numberController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Chapter number'), validator: (value) => int.tryParse(value ?? '') == null ? 'Enter a number.' : null),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Published to students'), value: published, onChanged: (value) => setSheetState(() => published = value)),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      try {
                        await _repository.saveChapter(
                          id: chapter?.id,
                          subjectId: subjectId,
                          title: titleController.text,
                          description: descriptionController.text,
                          chapterNumber: int.parse(numberController.text),
                          isPublished: published,
                        );
                        if (sheetContext.mounted) Navigator.pop(sheetContext, true);
                      } catch (exception) {
                        if (sheetContext.mounted) ScaffoldMessenger.of(sheetContext).showSnackBar(SnackBar(content: Text('$exception')));
                      }
                    },
                    child: const Text('Save chapter'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (saved == true) await _loadChapters(subjectId);
  }

  Future<void> _openTopics(LearningChapter chapter) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => _ChapterTopicsScreen(repository: _repository, chapter: chapter)));
  }

  Future<void> _togglePublish(LearningChapter chapter, bool published) async {
    try {
      await _repository.setChapterPublished(chapter.id, published);
      await _loadChapters(chapter.subjectId);
    } catch (exception) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$exception')));
    }
  }

  Future<void> _deleteChapter(LearningChapter chapter) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete chapter?'),
        content: Text('"${chapter.title}" and all of its topics will be deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _repository.deleteChapter(chapter.id);
      await _loadChapters(chapter.subjectId);
    } catch (exception) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$exception')));
    }
  }

  Future<void> _openImport() async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import curriculum JSON'),
        content: SizedBox(
          width: 620,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Paste one class with its subjects, chapters and topics. Existing classes, subjects, chapters and topics are updated by name.'),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(12)),
                  child: const Text(
                    '{\n  "class": {"name": "Class 6", "programme_id": "cbse-6"},\n  "subjects": [{\n    "name": "Mathematics",\n    "chapters": [{\n      "title": "Numbers",\n      "description": "Summary",\n      "chapter_number": 1,\n      "is_published": true,\n      "topics": [{"title": "Place value", "content": "Notes", "is_published": true}]\n    }]\n  }]\n}',
                    style: TextStyle(fontFamily: 'monospace', fontSize: 11),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: controller,
                  maxLines: 12,
                  decoration: const InputDecoration(labelText: 'JSON payload'),
                  validator: (value) {
                    try {
                      final decoded = _decodeJson(value ?? '');
                      return decoded.containsKey('class') ? null : 'A class object is required.';
                    } catch (_) {
                      return 'Enter valid JSON.';
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              try {
                final imported = await _repository.importCurriculum(_decodeJson(controller.text));
                if (context.mounted) Navigator.pop(context, imported);
              } catch (exception) {
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$exception')));
              }
            },
            child: const Text('Validate & import'),
          ),
        ],
      ),
    );
    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Imported ${result['subjects']} subjects, ${result['chapters']} chapters and ${result['topics']} topics.')));
      await _loadClasses();
    }
  }

  Map<String, dynamic> _decodeJson(String value) {
    final decoded = jsonDecode(value);
    if (decoded is! Map<String, dynamic>) throw const FormatException('Expected an object.');
    return decoded;
  }
}

class _ChapterCard extends StatelessWidget {
  const _ChapterCard({required this.chapter, required this.onEdit, required this.onTopics, required this.onPublish, required this.onDelete});

  final LearningChapter chapter;
  final VoidCallback onEdit;
  final VoidCallback onTopics;
  final ValueChanged<bool> onPublish;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: scheme.outlineVariant)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(child: Text('${chapter.chapterNumber}')),
              const SizedBox(width: 12),
              Expanded(child: Text(chapter.title, style: const TextStyle(fontWeight: FontWeight.w800))),
              Switch(value: chapter.isPublished, onChanged: onPublish),
            ],
          ),
          if (chapter.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(chapter.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              TextButton.icon(onPressed: onTopics, icon: const Icon(Icons.list_alt_outlined), label: const Text('Topics')),
              const Spacer(),
              IconButton(tooltip: 'Edit chapter', onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
              IconButton(tooltip: 'Delete chapter', onPressed: onDelete, icon: Icon(Icons.delete_outline, color: scheme.error)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChapterTopicsScreen extends StatefulWidget {
  const _ChapterTopicsScreen({required this.repository, required this.chapter});

  final SupabaseRepository repository;
  final LearningChapter chapter;

  @override
  State<_ChapterTopicsScreen> createState() => _ChapterTopicsScreenState();
}

class _ChapterTopicsScreenState extends State<_ChapterTopicsScreen> {
  List<LearningTopic> _topics = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final topics = await widget.repository.listTopics(widget.chapter.id);
      if (!mounted) return;
      setState(() {
        _topics = topics;
        _loading = false;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$exception')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.chapter.title)),
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _openForm(), icon: const Icon(Icons.add), label: const Text('Add topic')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
              children: [
                if (_topics.isEmpty)
                  const Padding(padding: EdgeInsets.all(24), child: Text('No topics yet. Add the first note section for this chapter.'))
                else
                  ..._topics.map((topic) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: Theme.of(context).colorScheme.outlineVariant)),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text('${topic.topicOrder}. ${topic.title}', style: const TextStyle(fontWeight: FontWeight.w800))),
                                Switch(value: topic.isPublished, onChanged: (value) => _toggle(topic, value)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(topic.content, maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, height: 1.45)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(onPressed: () => _openForm(topic: topic), child: const Text('Edit')),
                                IconButton(onPressed: () => _delete(topic), icon: const Icon(Icons.delete_outline)),
                              ],
                            ),
                          ],
                        ),
                      )),
              ],
            ),
    );
  }

  Future<void> _openForm({LearningTopic? topic}) async {
    final titleController = TextEditingController(text: topic?.title ?? '');
    final contentController = TextEditingController(text: topic?.content ?? '');
    final orderController = TextEditingController(text: '${topic?.topicOrder ?? _topics.length + 1}');
    var published = topic?.isPublished ?? false;
    final formKey = GlobalKey<FormState>();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: StatefulBuilder(
            builder: (context, setSheetState) => Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(topic == null ? 'Add topic' : 'Edit topic', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                  TextFormField(controller: titleController, decoration: const InputDecoration(labelText: 'Topic title'), validator: (value) => (value?.trim().isEmpty ?? true) ? 'Required' : null),
                  TextFormField(controller: contentController, maxLines: 10, decoration: const InputDecoration(labelText: 'Note content')),
                  TextFormField(controller: orderController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Order')),
                  SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Published'), value: published, onChanged: (value) => setSheetState(() => published = value)),
                  FilledButton(
                    onPressed: () async {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      try {
                        await widget.repository.saveTopic(
                          id: topic?.id,
                          chapterId: widget.chapter.id,
                          title: titleController.text,
                          content: contentController.text,
                          topicOrder: int.tryParse(orderController.text) ?? _topics.length + 1,
                          isPublished: published,
                        );
                        if (sheetContext.mounted) Navigator.pop(sheetContext, true);
                      } catch (exception) {
                        if (sheetContext.mounted) ScaffoldMessenger.of(sheetContext).showSnackBar(SnackBar(content: Text('$exception')));
                      }
                    },
                    child: const Text('Save topic'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (saved == true) await _load();
  }

  Future<void> _toggle(LearningTopic topic, bool published) async {
    await widget.repository.setTopicPublished(topic.id, published);
    await _load();
  }

  Future<void> _delete(LearningTopic topic) async {
    await widget.repository.deleteTopic(topic.id);
    await _load();
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(14)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(message), TextButton(onPressed: onRetry, child: const Text('Retry'))]),
      );
}
