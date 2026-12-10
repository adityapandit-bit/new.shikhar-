import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/supabase/supabase_repository.dart';
import '../shared/chat_screen.dart';

class AdminApprovalsScreen extends StatefulWidget {
  const AdminApprovalsScreen({super.key});

  @override
  State<AdminApprovalsScreen> createState() => _AdminApprovalsScreenState();
}

class _AdminApprovalsScreenState extends State<AdminApprovalsScreen> {
  final _repository = SupabaseRepository();
  List<Map<String, dynamic>> _students = [];
  List<LearningClass> _classes = [];
  String _filter = 'pending';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final students = await _repository.listStudents();
      final classes = await _repository.listClasses();
      if (!mounted) return;
      setState(() {
        _students = students;
        _classes = classes.where((item) => item.isActive).toList();
        _loading = false;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load student accounts. $exception';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filter == 'all' ? _students : _students.where((student) => student['approval_status'] == _filter).toList();
    final pending = _students.where((student) => student['approval_status'] == 'pending').length;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text('Student approvals', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.7)),
          const SizedBox(height: 5),
          Text('$pending account${pending == 1 ? '' : 's'} waiting for review. Approval and class assignment are enforced by Supabase RLS.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.45)),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            children: [
              for (final entry in const {'all': 'All', 'pending': 'Pending', 'approved': 'Approved', 'rejected': 'Rejected'}.entries)
                FilterChip(label: Text(entry.value), selected: _filter == entry.key, onSelected: (_) => setState(() => _filter = entry.key)),
            ],
          ),
          const SizedBox(height: 18),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_error != null)
            _ErrorPanel(message: _error!, onRetry: _load)
          else if (filtered.isEmpty)
            Container(
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(18)),
              child: const Text('No student accounts match this filter.'),
            )
          else
            ...filtered.map((student) => _StudentCard(
                  student: student,
                  classes: _classes,
                  onReview: () => _openReview(student),
                  onChat: student['approval_status'] == 'approved' ? () => _openChat(student) : null,
                )),
        ],
      ),
    );
  }

  Future<void> _openChat(Map<String, dynamic> student) async {
    try {
      final id = await _repository.startChatConversation(studentId: student['id'] as String);
      final conversations = await _repository.listChatConversations();
      if (!mounted) return;
      final conversation = conversations.firstWhere((item) => item['id'] == id);
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ChatScreen(conversation: conversation)));
      if (mounted) await _load();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open this chat.')));
    }
  }

  Future<void> _openReview(Map<String, dynamic> student) async {
    final scheme = Theme.of(context).colorScheme;
    String? classId = student['assigned_class_id'] as String?;
    if (classId != null && !_classes.any((item) => item.id == classId)) classId = null;
    final emailVerified = student['email_verified'] == true;
    final noteController = TextEditingController(text: student['approval_note'] as String? ?? '');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Review ${student['full_name'] ?? 'student'}', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text(student['email'] as String? ?? '', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
                initialValue: classId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Assigned class'),
                items: _classes.map((item) => DropdownMenuItem(value: item.id, child: Text(item.name))).toList(),
                onChanged: (value) => classId = value,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: noteController,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Note for the student (optional)'),
              ),
              const SizedBox(height: 20),
              if (!emailVerified) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: scheme.surfaceContainerHighest.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(12)),
                  child: const Text('Email verification is still pending. The student must open the Supabase verification link before you can approve this account.'),
                ),
                const SizedBox(height: 10),
              ],
              FilledButton.icon(
                onPressed: emailVerified ? () async => _review(sheetContext, student['id'] as String, 'approved', classId, noteController.text) : null,
                icon: const Icon(Icons.check_circle_outline),
                label: Text(emailVerified ? 'Approve & assign class' : 'Email verification required'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                onPressed: () async => _review(sheetContext, student['id'] as String, 'rejected', null, noteController.text),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Reject account'),
              ),
              if (student['approval_status'] == 'approved') ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () async => _review(sheetContext, student['id'] as String, 'pending', null, noteController.text),
                  child: const Text('Move back to pending'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _review(BuildContext sheetContext, String userId, String status, String? classId, String note) async {
    try {
      await _repository.reviewStudent(userId: userId, status: status, classId: classId, note: note);
      if (!mounted) return;
      Navigator.pop(sheetContext);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(status == 'approved' ? 'Student approved and class assigned.' : status == 'rejected' ? 'Student account rejected.' : 'Student moved back to pending.')));
      await _load();
    } catch (exception) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update this account. $exception')));
    }
  }
}

class _StudentCard extends StatelessWidget {
  const _StudentCard({required this.student, required this.classes, required this.onReview, this.onChat});

  final Map<String, dynamic> student;
  final List<LearningClass> classes;
  final VoidCallback onReview;
  final VoidCallback? onChat;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = student['approval_status'] as String? ?? 'pending';
    final classId = student['assigned_class_id'] as String?;
    final className = classes.where((item) => item.id == classId).map((item) => item.name).firstOrNull ?? 'No class assigned';
    final color = status == 'approved' ? scheme.primary : status == 'rejected' ? scheme.error : const Color(0xFFB45309);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: scheme.outlineVariant)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(child: Text((student['full_name'] as String? ?? 'S').characters.first.toUpperCase())),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(student['full_name'] as String? ?? 'Learner', style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(student['email'] as String? ?? '', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
                child: Text(status.toUpperCase(), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w900)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(student['email_verified'] == true ? 'Email verified' : 'Email verification pending', style: TextStyle(fontSize: 12, color: student['email_verified'] == true ? scheme.primary : const Color(0xFFB45309), fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text('Class: $className', style: const TextStyle(fontSize: 12)),
          if (student['created_at'] != null) ...[
            const SizedBox(height: 3),
            Text('Joined ${DateFormat('d MMM yyyy').format(DateTime.parse(student['created_at'] as String).toLocal())}', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
          ],
          if ((student['approval_note'] as String? ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(student['approval_note'] as String, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12, height: 1.4)),
          ],
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: [
              if (onChat != null) OutlinedButton.icon(onPressed: onChat, icon: const Icon(Icons.chat_outlined), label: const Text('Message')),
              FilledButton.tonal(onPressed: onReview, child: const Text('Review access')),
            ],
          ),
        ],
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer)),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      );
}
