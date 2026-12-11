import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/supabase/supabase_repository.dart';
import '../auth/session_controller.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.conversation});

  final Map<String, dynamic> conversation;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final _repository = SupabaseRepository();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  List<ChatMessage> _messages = [];
  Timer? _refreshTimer;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  String get _conversationId => widget.conversation['id'] as String;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _refreshTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_sending && _visible) _load(showLoading: false);
    });
  }

  bool get _visible => mounted &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
      (ModalRoute.of(context)?.isCurrent ?? false);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _visible) _load(showLoading: false);
  }

  Future<void> _load({bool showLoading = true}) async {
    if (showLoading) setState(() => _loading = true);
    try {
      final messages = await _repository.listChatMessages(_conversationId);
      if (!mounted) return;
      if (_visible) {
        final ownId = context.read<SessionController>().profile?.id;
        final unreadIds = messages.where((m) => m.senderId != ownId && m.readAt == null).map((m) => m.id).toList();
        await _repository.markChatRead(_conversationId, unreadIds);
      }
      if (!mounted) return;
      setState(() {
        _messages = messages;
        _error = null;
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(_scrollController.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not refresh messages. Check your connection.';
        _loading = false;
      });
    }
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await _repository.sendChatMessage(conversationId: _conversationId, body: body);
      _controller.clear();
      await _load(showLoading: false);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Message was not sent. Please try again.')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final currentUserId = session.profile?.id;
    final isAdmin = session.profile?.isAdmin ?? false;
    final name = isAdmin ? widget.conversation['student_name'] as String? ?? 'Learner' : widget.conversation['admin_name'] as String? ?? 'Admin';
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
          Text(isAdmin ? widget.conversation['student_email'] as String? ?? '' : 'SHIKHAR administrator', style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
        ]),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _messages.isEmpty
                      ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Send a message to start this private conversation.')))
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            final message = _messages[index];
                            final mine = message.senderId == currentUserId;
                            return Align(
                              alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                              child: Container(
                                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.fromLTRB(14, 10, 14, 7),
                                decoration: BoxDecoration(color: mine ? scheme.primary : scheme.surfaceContainerHighest, borderRadius: BorderRadius.only(topLeft: const Radius.circular(16), topRight: const Radius.circular(16), bottomLeft: Radius.circular(mine ? 16 : 4), bottomRight: Radius.circular(mine ? 4 : 16))),
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(message.body, style: TextStyle(color: mine ? scheme.onPrimary : scheme.onSurface, height: 1.4)),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${DateFormat('d MMM, h:mm a').format(message.createdAt)}${mine ? (message.readAt == null ? ' · Sent' : ' · Seen') : ''}',
                                    style: TextStyle(fontSize: 9, color: mine ? scheme.onPrimary.withValues(alpha: 0.75) : scheme.onSurfaceVariant),
                                  ),
                                ]),
                              ),
                            );
                          },
                        ),
            ),
            if (_error != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(_error!, style: TextStyle(color: scheme.error, fontSize: 11))),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: 4000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(hintText: 'Write a private message…', counterText: '', border: OutlineInputBorder()),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(onPressed: _sending ? null : _send, icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send)),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
