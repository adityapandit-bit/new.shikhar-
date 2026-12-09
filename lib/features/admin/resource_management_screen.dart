import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/curriculum/curriculum_controller.dart';
import '../../core/curriculum/curriculum_models.dart';
import '../../core/curriculum/curriculum_repository.dart';
import '../../core/data/app_controller.dart';

class ResourceManagementScreen extends StatefulWidget {
  const ResourceManagementScreen({super.key});

  @override
  State<ResourceManagementScreen> createState() => _ResourceManagementScreenState();
}

class _ResourceManagementScreenState extends State<ResourceManagementScreen> {
  final _repository = CurriculumRepository();
  String? _filterId;
  String _formProgrammeId = '';
  String? _formSubjectId;
  List<CurriculumSubject> _formSubjects = [];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final curriculum = context.watch<CurriculumController>();
    final programmes = curriculum.manifest?.programmes ?? const <ProgrammeDefinition>[];
    final resources = _filterId == null ? app.resources : app.resources.where((resource) => resource.programmeId == _filterId).toList();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: programmes.isEmpty ? null : () => _openForm(context, programmes),
        icon: const Icon(Icons.add),
        label: const Text('Add resource'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 90),
        children: [
          Text('Resource manager', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.7)),
          const SizedBox(height: 5),
          Text('Add links, PDFs or videos for any programme. Resources are available to every local profile on this device.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.45)),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(label: const Text('All programmes'), selected: _filterId == null, onSelected: (_) => setState(() => _filterId = null)),
                ),
                ...programmes.map(
                  (programme) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(programme.title),
                      selected: _filterId == programme.id,
                      onSelected: (_) => setState(() => _filterId = programme.id),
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
    _formProgrammeId = existing?.programmeId ?? current?.id ?? programmes.first.id;
    _formSubjects = current?.id == _formProgrammeId ? current?.subjects ?? [] : [];
    _formSubjectId = existing?.subjectId ?? (_formSubjects.isEmpty ? null : _formSubjects.first.id);
    if (_formSubjects.isEmpty) {
      final programme = await _repository.loadProgramme(_formProgrammeId);
      _formSubjects = programme.subjects;
      _formSubjectId = existing?.subjectId ?? (programme.subjects.isEmpty ? null : programme.subjects.first.id);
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
                  initialValue: _formProgrammeId,
                  decoration: const InputDecoration(labelText: 'Programme'),
                  items: programmes.map((programme) => DropdownMenuItem(value: programme.id, child: Text(programme.title))).toList(),
                  onChanged: (value) async {
                    if (value == null) return;
                    setState(() {
                      _formProgrammeId = value;
                      _formSubjects = [];
                      _formSubjectId = null;
                    });
                    final programme = await _repository.loadProgramme(value);
                    if (mounted) {
                      setState(() {
                        _formSubjects = programme.subjects;
                        _formSubjectId = programme.subjects.isEmpty ? null : programme.subjects.first.id;
                      });
                    }
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: ValueKey(_formProgrammeId),
                  initialValue: _formSubjectId,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  items: _formSubjects.map((subject) => DropdownMenuItem(value: subject.id, child: Text(subject.name))).toList(),
                  onChanged: (value) => _formSubjectId = value,
                ),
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
