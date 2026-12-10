import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/supabase/supabase_repository.dart';
import '../auth/session_controller.dart';

class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final _repository = SupabaseRepository();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  String? _conversationId;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _sending) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _messages.add(_ChatMessage(role: 'user', text: text));
      _controller.clear();
      _sending = true;
      _error = null;
    });
    _scrollToBottom();
    try {
      final response = await _repository.askAi(message: text, conversationId: _conversationId);
      if (!mounted) return;
      setState(() {
        _conversationId = response['conversation_id'] as String? ?? _conversationId;
        _messages.add(_ChatMessage(role: 'assistant', text: response['reply'] as String? ?? 'I could not generate a response.'));
        _sending = false;
      });
    } catch (exception) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = 'The AI helper is unavailable right now. $exception';
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _newChat() {
    setState(() {
      _messages.clear();
      _conversationId = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final isAdmin = session.profile?.isAdmin == true;
    final scheme = Theme.of(context).colorScheme;
    final suggestions = isAdmin
        ? const ['Draft a Class 10 Maths revision plan', 'Create five MCQ questions on Real Numbers', 'Summarise how to publish a chapter safely']
        : const ['Explain this chapter in simple terms', 'Give me a quick revision checklist', 'Create a 5-question practice quiz'];
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI study helper'),
        actions: [IconButton(tooltip: 'New chat', onPressed: _newChat, icon: const Icon(Icons.add_comment_outlined))],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            color: scheme.primaryContainer.withValues(alpha: 0.35),
            child: Row(
              children: [
                Icon(Icons.auto_awesome_outlined, color: scheme.primary, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(isAdmin ? 'Admin copilot · drafts only; review before publishing' : 'Grounded in your approved class syllabus', style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant))),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              children: [
                if (_messages.isEmpty) ...[
                  const SizedBox(height: 28),
                  Icon(Icons.auto_awesome_outlined, size: 46, color: scheme.primary),
                  const SizedBox(height: 16),
                  Text(isAdmin ? 'What would you like to plan?' : 'What are we climbing today?', textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text(isAdmin ? 'Ask for lesson plans, draft questions or curriculum feedback.' : 'Ask for explanations, revision tips or practice questions from your class.', textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45)),
                  const SizedBox(height: 22),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: suggestions.map((suggestion) => ActionChip(label: Text(suggestion), onPressed: () => _send(suggestion))).toList(),
                  ),
                ] else
                  ..._messages.map((message) => _MessageBubble(message: message)),
                if (_sending) ...[
                  const SizedBox(height: 12),
                  const _TypingBubble(),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: scheme.errorContainer.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(14)),
                    child: Text(_error!, style: TextStyle(color: scheme.onErrorContainer, fontSize: 12)),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration(hintText: 'Ask SHIKHAR AI…', border: OutlineInputBorder(), isDense: true),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : () => _send(),
                    icon: const Icon(Icons.arrow_upward_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({required this.role, required this.text});

  final String role;
  final String text;
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        constraints: const BoxConstraints(maxWidth: 720),
        decoration: BoxDecoration(
          color: isUser ? scheme.primary : scheme.surfaceContainerHighest.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(message.text, style: TextStyle(color: isUser ? scheme.onPrimary : scheme.onSurface, height: 1.5)),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(18)),
          child: const SizedBox(width: 54, child: LinearProgressIndicator(minHeight: 3)),
        ),
      );
}
