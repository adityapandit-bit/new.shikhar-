import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/data/app_controller.dart';

class PracticeTestRunnerScreen extends StatefulWidget {
  const PracticeTestRunnerScreen({super.key, required this.test});

  final PracticeTest test;

  @override
  State<PracticeTestRunnerScreen> createState() => _PracticeTestRunnerScreenState();
}

class _PracticeTestRunnerScreenState extends State<PracticeTestRunnerScreen> {
  Timer? _timer;
  late int _remainingSeconds;
  int _currentIndex = 0;
  final Map<int, int> _answers = {};
  bool _submitted = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.test.durationMinutes * 60;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _submitted) return;
      setState(() => _remainingSeconds--);
      if (_remainingSeconds <= 0) {
        _timer?.cancel();
        _submit(autoSubmitted: true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Question get _question => widget.test.questions[_currentIndex];
  int get _answered => _answers.length;

  Future<void> _confirmSubmit() async {
    final unanswered = widget.test.totalQuestions - _answered;
    final shouldSubmit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Submit your test?'),
        content: Text(unanswered == 0 ? 'You have answered every question.' : '$unanswered question${unanswered == 1 ? '' : 's'} are still unanswered.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep reviewing')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Submit')),
        ],
      ),
    );
    if (shouldSubmit == true) await _submit();
  }

  Future<void> _submit({bool autoSubmitted = false}) async {
    if (_submitted || _submitting) return;
    _submitting = true;
    final appController = context.read<AppController>();
    final duration = widget.test.durationMinutes * 60 - _remainingSeconds.clamp(0, widget.test.durationMinutes * 60).toInt();
    final answers = Map<int, int>.from(_answers);
    PracticeTest resultTest = widget.test;
    Attempt attempt;
    try {
      if (widget.test.isRemote) {
        final result = await appController.submitRemoteTest(test: widget.test, answers: answers, durationSeconds: duration);
        attempt = result.attempt;
        resultTest = result.test;
      } else {
        var score = 0;
        for (var index = 0; index < widget.test.questions.length; index++) {
          if (answers[index] == widget.test.questions[index].correctIndex) score++;
        }
        attempt = Attempt(
          id: '${DateTime.now().microsecondsSinceEpoch}-${widget.test.id}',
          testId: widget.test.id,
          testTitle: widget.test.title,
          subjectId: widget.test.subjectId,
          subjectName: widget.test.subjectName,
          programmeId: widget.test.programmeId,
          score: score,
          total: widget.test.totalQuestions,
          durationSeconds: duration,
          completedAt: DateTime.now(),
        );
      }
    } catch (_) {
      _submitting = false;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This online test could not be submitted. Check your connection and try again; your answers are still here.')),
      );
      return;
    }
    _submitted = true;
    _submitting = false;
    _timer?.cancel();
    await appController.recordAttempt(attempt);
    if (!mounted) return;
    if (autoSubmitted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Time is up. Your test was submitted automatically.')));
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => TestResultScreen(test: resultTest, attempt: attempt, answers: answers),
      ),
    );
  }

  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final remaining = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remaining.toString().padLeft(2, '0')}';
  }

  void _showQuestionPalette() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Question palette', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text('$_answered of ${widget.test.totalQuestions} answered', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(widget.test.totalQuestions, (index) {
                  final answered = _answers.containsKey(index);
                  final current = index == _currentIndex;
                  return SizedBox(
                    width: 46,
                    height: 46,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        padding: EdgeInsets.zero,
                        backgroundColor: current
                            ? Theme.of(context).colorScheme.primary
                            : answered
                                ? Theme.of(context).colorScheme.primaryContainer
                                : Theme.of(context).colorScheme.surfaceContainerHighest,
                        foregroundColor: current
                            ? Theme.of(context).colorScheme.onPrimary
                            : answered
                                ? Theme.of(context).colorScheme.onPrimaryContainer
                                : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () {
                        setState(() => _currentIndex = index);
                        Navigator.pop(context);
                      },
                      child: Text('${index + 1}'),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final urgent = _remainingSeconds <= 60;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Leave this test?'),
            content: const Text('Your current answers will not be saved.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Stay')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Leave')),
            ],
          ),
        );
        if (leave == true && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.test.title),
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: urgent ? scheme.errorContainer : scheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(Icons.timer_outlined, size: 17, color: urgent ? scheme.onErrorContainer : scheme.onPrimaryContainer),
                  const SizedBox(width: 5),
                  Text(
                    _formatDuration(_remainingSeconds),
                    style: TextStyle(fontWeight: FontWeight.w800, color: urgent ? scheme.onErrorContainer : scheme.onPrimaryContainer),
                  ),
                ],
              ),
            ),
            IconButton(tooltip: 'Question palette', onPressed: _showQuestionPalette, icon: const Icon(Icons.grid_view_outlined)),
          ],
        ),
        body: Column(
          children: [
            LinearProgressIndicator(value: (_currentIndex + 1) / widget.test.totalQuestions, minHeight: 4),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(999)),
                        child: Text('Question ${_currentIndex + 1} of ${widget.test.totalQuestions}', style: TextStyle(color: scheme.onPrimaryContainer, fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 8),
                      Text(_question.difficulty, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
                      const Spacer(),
                      Text('$_answered answered', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Text(_question.prompt, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, height: 1.35)),
                  const SizedBox(height: 22),
                  ...List.generate(_question.options.length, (index) {
                    final selected = _answers[_currentIndex] == index;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: selected ? scheme.primaryContainer : scheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => setState(() => _answers[_currentIndex] = index),
                          child: Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: selected ? scheme.primary : scheme.outlineVariant, width: selected ? 1.7 : 1),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: selected ? scheme.primary : scheme.surfaceContainerHighest,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      String.fromCharCode(65 + index),
                                      style: TextStyle(
                                        color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: Text(_question.options[index], style: const TextStyle(fontSize: 14, height: 1.35))),
                                if (selected) Icon(Icons.check_circle, color: scheme.primary),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                decoration: BoxDecoration(color: scheme.surface, border: Border(top: BorderSide(color: scheme.outlineVariant))),
                child: Row(
                  children: [
                    OutlinedButton(
                      onPressed: _currentIndex == 0 ? null : () => setState(() => _currentIndex--),
                      child: const Icon(Icons.arrow_back),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _currentIndex == widget.test.totalQuestions - 1
                          ? FilledButton(onPressed: _confirmSubmit, child: const Text('Review & submit'))
                          : FilledButton(
                              onPressed: () => setState(() => _currentIndex++),
                              child: const Text('Next question'),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TestResultScreen extends StatelessWidget {
  const TestResultScreen({super.key, required this.test, required this.attempt, required this.answers});

  final PracticeTest test;
  final Attempt attempt;
  final Map<int, int> answers;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final percent = (attempt.accuracy * 100).round();
    final message = percent >= 85
        ? 'Outstanding work. You have strong command of this set.'
        : percent >= 60
            ? 'Good effort. Review the explanations and keep climbing.'
            : 'Every attempt is progress. Revise the notes and try again.';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test result'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [scheme.primaryContainer, scheme.surface]),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                SizedBox(
                  width: 140,
                  height: 140,
                  child: CustomPaint(
                    painter: _ScoreRingPainter(value: attempt.accuracy, color: scheme.primary, track: scheme.primary.withValues(alpha: 0.14)),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('$percent%', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900)),
                          Text('accuracy', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(test.title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _ResultMetric(label: 'Correct', value: '${attempt.score}/${attempt.total}'),
              const SizedBox(width: 10),
              _ResultMetric(label: 'Time', value: _durationLabel(attempt.durationSeconds)),
              const SizedBox(width: 10),
              _ResultMetric(label: 'Completed', value: DateFormat('d MMM').format(attempt.completedAt)),
            ],
          ),
          const SizedBox(height: 28),
          Text('Answer review', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          ...List.generate(test.questions.length, (index) => _AnswerReviewCard(question: test.questions[index], number: index + 1, selected: answers[index])),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => PracticeTestRunnerScreen(test: test))),
            icon: const Icon(Icons.refresh),
            label: const Text('Retake this test'),
          ),
        ],
      ),
    );
  }

  String _durationLabel(int seconds) => '${seconds ~/ 60}m ${seconds % 60}s';
}

class _ResultMetric extends StatelessWidget {
  const _ResultMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: scheme.outlineVariant)),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 10)),
          ],
        ),
      ),
    );
  }
}

class _AnswerReviewCard extends StatelessWidget {
  const _AnswerReviewCard({required this.question, required this.number, required this.selected});

  final Question question;
  final int number;
  final int? selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final correct = selected == question.correctIndex;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: correct ? scheme.primary.withValues(alpha: 0.45) : scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(correct ? Icons.check_circle : Icons.cancel_outlined, color: correct ? scheme.primary : scheme.error, size: 20),
              const SizedBox(width: 8),
              Text('Question $number', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          Text(question.prompt, style: const TextStyle(fontWeight: FontWeight.w700, height: 1.35)),
          const SizedBox(height: 8),
          if (selected == null)
            Text('Your answer: Not answered', style: TextStyle(color: scheme.error, fontSize: 12))
          else
            Text('Your answer: ${question.options[selected!]}', style: TextStyle(color: correct ? scheme.primary : scheme.error, fontSize: 12)),
          Text('Correct answer: ${question.correctAnswer}', style: TextStyle(color: scheme.primary, fontSize: 12, fontWeight: FontWeight.w700)),
          if (question.explanation.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(question.explanation, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12, height: 1.45)),
          ],
        ],
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter({required this.value, required this.color, required this.track});

  final double value;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 9;
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -1.5708, 6.28318 * value.clamp(0, 1), false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) => oldDelegate.value != value || oldDelegate.color != color || oldDelegate.track != track;
}
