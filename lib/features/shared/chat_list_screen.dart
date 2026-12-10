import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/supabase/supabase_repository.dart';
import '../auth/session_controller.dart';
import 'chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final _repository = SupabaseRepository();
  List<Map<String, dynamic>> _conversations = [];
  List<Map<String, dynamic>> _students = [];
  bool _loading = true;
  bool _starting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final conversations = await _repository.listChatConversations();
      if (!mounted) return;
      setState(() {
        _conversations = conversations;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load your messages. Check your connection and try again.';
        _loading = false;
      });
    }
  }

  Future<void> _startConversation([String? studentId]) async {
    setState(() => _starting = true);
    try {
      final id = await _repository.startChatConversation(studentId: studentId);
      await _load();
      if (!mounted) return;
      final conversation = _conversations.firstWhere((item) => item['id'] == id);
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ChatScreen(conversation: conversation)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open the chat. Please try again.')));
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _chooseStudent() async {
    try {
      final students = await _repository.listStudents();
      if (!mounted) return;
      setState(() => _students = students.where((item) => item['approval_status'] == 'approved').toList());
      final selected = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.7,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Message a student', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _students.length,
                    itemBuilder: (context, index) {
                      final student = _students[index];
                      return ListTile(
                        leading: CircleAvatar(child: Text((student['full_name'] as String? ?? 'S').characters.first.toUpperCase())),
                        title: Text(student['full_name'] as String? ?? 'Learner'),
                        subtitle: Text(student['email'] as String? ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
                        onTap: () => Navigator.of(context).pop(student),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (selected != null) await _startConversation(selected['id'] as String);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not load students.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<SessionController>().profile?.isAdmin ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('Messages'), actions: [IconButton(tooltip: 'Refresh', onPressed: _load, icon: const Icon(Icons.refresh))]),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(onPressed: _starting ? null : _chooseStudent, icon: const Icon(Icons.chat_outlined), label: const Text('New chat'))
          : null,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!, textAlign: TextAlign.center), const SizedBox(height: 16), FilledButton(onPressed: _load, child: const Text('Try again'))])))
                : _conversations.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.forum_outlined, size: 54),
                              const SizedBox(height: 16),
                              Text(isAdmin ? 'No student chats yet' : 'Chat personally with your admin', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge),
                              const SizedBox(height: 8),
                              Text(isAdmin ? 'Choose an approved student to start a private conversation.' : 'Ask a doubt or share an update privately. Messages are visible only to you and your admin.', textAlign: TextAlign.center),
                              if (!isAdmin) ...[
                                const SizedBox(height: 20),
                                FilledButton.icon(onPressed: _starting ? null : () => _startConversation(), icon: const Icon(Icons.chat_outlined), label: const Text('Message admin')),
                              ],
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                          itemCount: _conversations.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 6),
                          itemBuilder: (context, index) {
                            final item = _conversations[index];
                            final count = (item['unread_count'] as num?)?.toInt() ?? 0;
                            final name = isAdmin ? item['student_name'] as String? ?? 'Learner' : item['admin_name'] as String? ?? 'Admin';
                            final last = item['last_message'] as String?;
                            final timestamp = DateTime.tryParse(item['last_message_at'] as String? ?? '');
                            return Card(
                              margin: EdgeInsets.zero,
                              child: ListTile(
                                leading: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    CircleAvatar(radius: 24, child: Text(name.characters.first.toUpperCase())),
                                    if (count > 0) Positioned(right: -4, top: -4, child: Container(padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: Theme.of(context).colorScheme.error, shape: BoxShape.circle), child: Text(count > 9 ? '9+' : '$count', style: const TextStyle(color: Colors.white, fontSize: 9)))),
                                  ],
                                ),
                                title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                                subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  if (isAdmin && item['class_name'] != null) Text(item['class_name'] as String, style: const TextStyle(fontSize: 11)),
                                  Text(last ?? 'Start a private conversation', maxLines: 1, overflow: TextOverflow.ellipsis),
                                ]),
                                trailing: timestamp == null ? null : Text(DateFormat('d MMM').format(timestamp.toLocal()), style: Theme.of(context).textTheme.bodySmall),
                                onTap: () async {
                                  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ChatScreen(conversation: item)));
                                  await _load();
                                },
                              ),
                            );
                          },
                        ),
                      ),
      ),
    );
  }
}
