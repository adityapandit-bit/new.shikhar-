import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/curriculum/curriculum_controller.dart';
import '../../core/curriculum/curriculum_models.dart';
import '../../core/curriculum/curriculum_repository.dart';
import '../../core/data/app_controller.dart';
import '../../core/supabase/supabase_repository.dart';

class ResourceManagementScreen extends StatefulWidget {
  const ResourceManagementScreen({super.key});

  @override
  State<ResourceManagementScreen> createState() => _ResourceManagementScreenState();
}

class _ResourceManagementScreenState extends State<ResourceManagementScreen> {
  final _repository = CurriculumRepository();
  final _supabaseRepository = SupabaseRepository();
  List<LearningClass> _classes = [];
  String? _filterClassId;
  String _formClassId = '';
  String _formProgrammeId = '';
  String? _formSubjectId;
  List<CurriculumSubject> _formSubjects = [];

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    try {
      final classes = await _supabaseRepository.listClasses();
      if (mounted) setState(() => _classes = classes);
    } catch (_) {
      // The resource form remains unavailable if classes cannot be loaded.
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final curriculum = context.watch<CurriculumController>();
    final programmes = curriculum.manifest?.programmes ?? const <ProgrammeDefinition>[];
    final resources = _filterClassId == null ? app.resources : app.resources.where((resource) => resource.classId == _filterClassId).toList();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _classes.isEmpty ? null : () => _openForm(context, programmes),
        icon: const Icon(Icons.add),
        label: const Text('Add resource'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
        children: [
          Text('Resource manager', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.7)),
          const SizedBox(height: 5),
          Text('Add links, PDFs or videos for any programme. Resources sync to Supabase and are visible only to approved students in the matching class.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.45)),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(label: const Text('All classes'), selected: _filterClassId == null, onSelected: (_) => setState(() => _filterClassId = null)),
                ),
                ..._classes.map(
                  (learningClass) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(learningClass.name),
                      selected: _filterClassId == learningClass.id,
                      onSelected: (_) => setState(() => _filterClassId = learningClass.id),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (resources.isEmpty)
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Column(
                children: [
                  Icon(Icons.link_outlined, size: 36),
                  SizedBox(height: 12),
                  Text('No resources yet. Add the first one for your students.'),
                ],
              ),
            )
          else
            ...resources.map(
              (resource) => _AdminResourceCard(
                resource: resource,
                onEdit: () => _openForm(context, programmes, existing: resource),
                onDelete: () => _deleteResource(resource),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openForm(BuildContext context, List<ProgrammeDefinition> programmes, {ResourceItem? existing}) async {
    final current = context.read<CurriculumController>().programme;
    _formClassId = existing?.classId ?? _classes.first.id;
    final selectedClass = _classes.firstWhere((item) => item.id == _formClassId, orElse: () => _classes.first);
    _formProgrammeId = selectedClass.programmeId ?? existing?.programmeId ?? current?.id ?? (programmes.isEmpty ? 'general' : programmes.first.id);
    _formSubjects = current?.id == _formProgrammeId ? current?.subjects ?? [] : [];
    _formSubjectId = existing?.subjectId ?? (_formSubjects.isEmpty ? null : _formSubjects.first.id);
    if (_formSubjects.isEmpty) {
      try {
        final programme = await _repository.loadProgramme(_formProgrammeId);
        _formSubjects = programme.subjects;
        _formSubjectId = existing?.subjectId ?? (programme.subjects.isEmpty ? null : programme.subjects.first.id);
      } catch (_) {
        _formSubjects = [];
        _formSubjectId = existing?.subjectId ?? 'general';
      }
    }
    if (!context.mounted) return;
    final titleController = TextEditingController(text: existing?.title ?? '');
    final descriptionController = TextEditingController(text: existing?.description ?? '');
    final urlController = TextEditingController(text: existing?.url ?? '');
    final formKey = GlobalKey<FormState>();
    var type = existing?.type ?? 'link';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(existing == null ? 'Add resource' : 'Edit resource', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  key: ValueKey('resource-class-$_formClassId'),
                  initialValue: _formClassId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Class'),
                  items: _classes.map((item) => DropdownMenuItem(value: item.id, child: Text(item.name))).toList(),
                  onChanged: (value) async {
                    if (value == null) return;
                    final selected = _classes.firstWhere((item) => item.id == value);
                    setState(() {
                      _formClassId = value;
                      _formProgrammeId = selected.programmeId ?? 'general';
                      _formSubjects = [];
                      _formSubjectId = 'general';
                    });
                    try {
                      final programme = await _repository.loadProgramme(_formProgrammeId);
                      if (mounted) {
                        setState(() {
                          _formSubjects = programme.subjects;
                          _formSubjectId = programme.subjects.isEmpty ? 'general' : programme.subjects.first.id;
                        });
                      }
                    } catch (_) {
                      // Senior-secondary classes can use the general subject.
                    }
                  },
                ),
                if (_formSubjects.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    key: ValueKey(_formProgrammeId),
                    initialValue: _formSubjectId,
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: _formSubjects.map((subject) => DropdownMenuItem(value: subject.id, child: Text(subject.name))).toList(),
                    onChanged: (value) => _formSubjectId = value,
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (value) => (value?.trim().length ?? 0) < 3 ? 'Enter a descriptive title.' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: descriptionController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(value: 'link', child: Text('Link')),
                    DropdownMenuItem(value: 'pdf', child: Text('PDF')),
                    DropdownMenuItem(value: 'video', child: Text('Video')),
                  ],
                  onChanged: (value) => type = value ?? 'link',
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: urlController,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(labelText: 'URL', hintText: 'https://…'),
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    final uri = Uri.tryParse(text);
                    if (uri == null || !uri.hasScheme || !['http', 'https'].contains(uri.scheme)) return 'Enter a valid http(s) URL.';
                    return null;
                  },
                ),
                const SizedBox(height: 22),
                FilledButton(
                  onPressed: () {
                    if (!(formKey.currentState?.validate() ?? false)) return;
                    final subjectId = _formSubjectId ?? 'general';
                    final resource = ResourceItem(
                      id: existing?.id ?? '${DateTime.now().microsecondsSinceEpoch}',
                      classId: _formClassId,
                      programmeId: _formProgrammeId,
                      subjectId: subjectId,
                      title: titleController.text.trim(),
                      description: descriptionController.text.trim(),
                      type: type,
                      url: urlController.text.trim(),
                      createdAt: existing?.createdAt ?? DateTime.now(),
                    );
                    final app = context.read<AppController>();
                    if (existing == null) {
                      app.addResource(resource);
                    } else {
                      app.updateResource(resource);
                    }
                    Navigator.pop(sheetContext);
                  },
                child: Text(existing == null ? 'Save resource' : 'Save changes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteResource(ResourceItem resource) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete resource?'),
        content: Text('"${resource.title}" will be removed from this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed == true) await context.read<AppController>().deleteResource(resource.id);
  }
}

class _AdminResourceCard extends StatelessWidget {
  const _AdminResourceCard({required this.resource, required this.onEdit, required this.onDelete});

  final ResourceItem resource;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: scheme.outlineVariant)),
      child: Row(
        children: [
          Icon(resource.type == 'pdf' ? Icons.picture_as_pdf_outlined : resource.type == 'video' ? Icons.play_circle_outline : Icons.link),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(resource.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(resource.description.isEmpty ? resource.url : resource.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.open_in_new),
            onPressed: () async {
              final uri = Uri.tryParse(resource.url);
              if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
            },
          ),
          IconButton(tooltip: 'Edit resource', icon: const Icon(Icons.edit_outlined), onPressed: onEdit),
          IconButton(tooltip: 'Delete resource', icon: const Icon(Icons.delete_outline), onPressed: onDelete),
        ],
      ),
    );
  }
}
