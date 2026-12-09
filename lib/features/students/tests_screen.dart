import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/data/app_controller.dart';
import '../shared/subject_icon.dart';
import 'practice_test_runner_screen.dart';

class TestsScreen extends StatefulWidget {
  const TestsScreen({super.key, required this.programme});

  final CurriculumProgramme programme;

  @override
  State<TestsScreen> createState() => _TestsScreenState();
}

class _TestsScreenState extends State<TestsScreen> {
  String? _subjectId;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final subjects = _subjectId == null ? widget.programme.subjects : widget.programme.subjects.where((subject) => subject.id == _subjectId).toList();
    final query = _query.trim().toLowerCase();
    final tests = subjects
        .expand((subject) => subject.tests)
        .where((test) => query.isEmpty || '${test.title} ${test.subjectName}'.toLowerCase().contains(query))
        .toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Text(
          'Practice with purpose',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.7),
        ),
        const SizedBox(height: 5),
        Text(
          widget.programme.isNda
              ? 'Five 20-question sets. Simulate exam pace and review every explanation.'
              : 'Chapter-wise MCQ sets with instant scoring and detailed explanations.',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.45),
        ),
        const SizedBox(height: 18),
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: 'Search tests or subjects',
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
                child: FilterChip(label: const Text('All'), selected: _subjectId == null, onSelected: (_) => setState(() => _subjectId = null)),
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
          if (tests.isEmpty)
            const Center(child: Text('No tests match this selection.'))
        else
          ...tests.map((test) => _TestCard(test: test, attempts: app.attempts.where((attempt) => attempt.testId == test.id).toList())),
      ],
    );
  }
}

class _TestCard extends StatelessWidget {
  const _TestCard({required this.test, required this.attempts});

  final PracticeTest test;
  final List<Attempt> attempts;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final best = attempts.isEmpty ? null : attempts.map((attempt) => attempt.accuracy).reduce((a, b) => a > b ? a : b);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: scheme.outlineVariant)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(14)),
                child: Icon(Icons.quiz_outlined, color: scheme.onPrimaryContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(test.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(test.subjectName, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
                  ],
                ),
              ),
              if (best != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(999)),
                  child: Text('Best ${(best * 100).round()}%', style: TextStyle(color: scheme.onPrimaryContainer, fontSize: 11, fontWeight: FontWeight.w800)),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.help_outline, size: 16),
              const SizedBox(width: 5),
              Text('${test.totalQuestions} questions', style: const TextStyle(fontSize: 12)),
              const SizedBox(width: 16),
              const Icon(Icons.timer_outlined, size: 16),
              const SizedBox(width: 5),
              Text('${test.durationMinutes} min', style: const TextStyle(fontSize: 12)),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => PracticeTestRunnerScreen(test: test)),
                ),
                child: Text(attempts.isEmpty ? 'Start test' : 'Retake'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
