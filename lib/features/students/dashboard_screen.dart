import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/data/app_controller.dart';
import '../auth/session_controller.dart';
import '../shared/subject_icon.dart';
import 'practice_test_runner_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.programme, required this.onOpenSubject, required this.onResume});

  final CurriculumProgramme programme;
  final ValueChanged<String> onOpenSubject;
  final Future<void> Function() onResume;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final session = context.watch<SessionController>();
    final scheme = Theme.of(context).colorScheme;
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
    final firstName = session.profile?.fullName.split(' ').first ?? 'Learner';
    final accent = parseColor(programme.accent);
    final allTests = programme.subjects.expand((subject) => subject.tests).toList();
    final recommended = allTests.isEmpty ? null : allTests.first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Text(
          '$greeting, $firstName',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.7),
        ),
        const SizedBox(height: 5),
        Text(
          DateFormat('EEEE, d MMMM').format(DateTime.now()),
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        _QuickStart(onResume: onResume, onPractice: recommended == null ? null : () => _openTest(context, recommended)),
        const SizedBox(height: 26),
        _HeroCard(
          programme: programme,
          accent: accent,
          todayMinutes: app.todayStudyMinutes,
          onContinue: () => onOpenSubject(programme.subjects.first.id),
          onPractice: recommended == null ? null : () => _openTest(context, recommended),
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 980 ? 4 : constraints.maxWidth >= 620 ? 2 : 1;
            final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
            final stats = [
              _StatData(Icons.local_fire_department_outlined, '${app.currentStreak}', 'Day streak', Colors.orange),
              _StatData(Icons.timer_outlined, '${app.todayStudyMinutes}m', 'Study today', Colors.blue),
              _StatData(Icons.track_changes_outlined, '${(app.averageAccuracy * 100).round()}%', 'Avg. accuracy', accent),
              _StatData(Icons.assignment_turned_in_outlined, '${app.attempts.length}', 'Tests completed', Colors.purple),
            ];
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: stats.map((stat) => SizedBox(width: width, child: _StatCard(data: stat))).toList(),
            );
          },
        ),
        const SizedBox(height: 28),
        _SectionHeader(title: 'Your subjects', subtitle: '${programme.subjects.length} subject packs available offline'),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1000 ? 3 : constraints.maxWidth >= 660 ? 2 : 1;
            final width = (constraints.maxWidth - (columns - 1) * 14) / columns;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: programme.subjects
                  .map((subject) => SizedBox(
                        width: width,
                        child: _SubjectCard(
                          subject: subject,
                          completed: subject.chapters.where((chapter) => app.isChapterCompleted(chapter.id)).length,
                          onTap: () => onOpenSubject(subject.id),
                        ),
                      ))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 28),
        _SectionHeader(
          title: 'Recent activity',
          subtitle: app.attempts.isEmpty ? 'Your completed tests will appear here' : 'Keep the momentum going',
          action: app.attempts.isEmpty ? null : TextButton(onPressed: () {}, child: const Text('View progress')),
        ),
        const SizedBox(height: 12),
        if (app.recentAttempts.isEmpty)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              children: [
                Icon(Icons.auto_graph_outlined, color: scheme.primary, size: 30),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Take your first practice test to unlock progress insights.',
                    style: TextStyle(color: scheme.onSurfaceVariant, height: 1.4),
                  ),
                ),
              ],
            ),
          )
        else
          ...app.recentAttempts.map((attempt) => _AttemptTile(attempt: attempt)),
      ],
    );
  }

  void _openTest(BuildContext context, PracticeTest test) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => PracticeTestRunnerScreen(test: test)));
  }
}

class _QuickStart extends StatelessWidget {
  const _QuickStart({required this.onResume, this.onPractice});

  final Future<void> Function() onResume;
  final VoidCallback? onPractice;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked = constraints.maxWidth < 560;
        final resume = Material(
          color: scheme.primary,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onResume,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const Icon(Icons.play_arrow_rounded, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Pick up where you left off', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text('Open your last chapter', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12)),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                ],
              ),
            ),
          ),
        );
        final practice = OutlinedButton.icon(
          onPressed: onPractice,
          icon: const Icon(Icons.bolt_outlined),
          label: const Text('Quick practice'),
        );
        if (stacked) {
          return Column(children: [SizedBox(width: double.infinity, child: resume), const SizedBox(height: 10), SizedBox(width: double.infinity, child: practice)]);
        }
        return Row(children: [Expanded(child: resume), const SizedBox(width: 12), SizedBox(height: 58, child: practice)]);
      },
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.programme, required this.accent, required this.todayMinutes, required this.onContinue, required this.onPractice});

  final CurriculumProgramme programme;
  final Color accent;
  final int todayMinutes;
  final VoidCallback onContinue;
  final VoidCallback? onPractice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color.alphaBlend(accent.withValues(alpha: 0.92), const Color(0xFF064E3B)), accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.25), blurRadius: 28, offset: const Offset(0, 14))],
      ),
      child: Stack(
        children: [
          Positioned(right: -30, top: -35, child: _circle(130, Colors.white.withValues(alpha: 0.07))),
          Positioned(right: 45, bottom: -55, child: _circle(150, Colors.white.withValues(alpha: 0.06))),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(999)),
                    child: Text(programme.title.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
                  ),
                  const Spacer(),
                  Icon(Icons.terrain_outlined, color: Colors.white.withValues(alpha: 0.8), size: 30),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'Small steps.\nSerious progress.',
                style: const TextStyle(color: Colors.white, fontSize: 30, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -0.9),
              ),
              const SizedBox(height: 10),
              Text(
                '${programme.chapterCount} chapters · ${programme.questionCount} MCQs · fully offline',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
              ),
              const SizedBox(height: 22),
              LayoutBuilder(
                builder: (context, constraints) {
                  final buttons = [
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: accent),
                      onPressed: onContinue,
                      child: const Text('Continue learning'),
                    ),
                    if (onPractice != null)
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: Colors.white),
                        onPressed: onPractice,
                        child: const Text('Quick practice'),
                      ),
                  ];
                  if (constraints.maxWidth < 370) {
                    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [buttons.first, buttons.length > 1 ? buttons[1] : const SizedBox.shrink()]);
                  }
                  return Row(children: [buttons.first, if (buttons.length > 1) ...[const SizedBox(width: 10), buttons[1]]]);
                },
              ),
              const SizedBox(height: 18),
              LinearProgressIndicator(
                value: (todayMinutes % 30) / 30,
                minHeight: 5,
                backgroundColor: Colors.white.withValues(alpha: 0.18),
                valueColor: const AlwaysStoppedAnimation(Colors.white),
              ),
              const SizedBox(height: 7),
              Text('$todayMinutes min studied today · daily goal 30 min', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _circle(double size, Color color) => Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: color));
}

class _StatData {
  const _StatData(this.icon, this.value, this.label, this.color);

  final IconData icon;
  final String value;
  final String label;
  final Color color;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.data});

  final _StatData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: data.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(13)),
            child: Icon(data.icon, color: data.color, size: 22),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(data.value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
              Text(data.label, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject, required this.completed, required this.onTap});

  final CurriculumSubject subject;
  final int completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = parseColor(subject.color);
    final progress = subject.chapters.isEmpty ? 0.0 : completed / subject.chapters.length;
    return Material(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: scheme.outlineVariant)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                    child: Icon(subjectIcon(subject.icon), color: color),
                  ),
                  const Spacer(),
                  Icon(Icons.arrow_forward_ios_rounded, size: 16, color: scheme.onSurfaceVariant),
                ],
              ),
              const SizedBox(height: 16),
              Text(subject.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Text('${subject.chapters.length} chapters · ${subject.questions.length} MCQs', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: scheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
              const SizedBox(height: 7),
              Text('$completed/${subject.chapters.length} chapters completed', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 10)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttemptTile extends StatelessWidget {
  const _AttemptTile({required this.attempt});

  final Attempt attempt;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final percent = (attempt.accuracy * 100).round();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: scheme.outlineVariant)),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: percent >= 70 ? scheme.primaryContainer : scheme.tertiaryContainer,
            child: Text('$percent%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: scheme.onSurface)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(attempt.testTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('${attempt.subjectName} · ${DateFormat('d MMM').format(attempt.completedAt)}', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
              ],
            ),
          ),
          Text('${attempt.score}/${attempt.total}', style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle, this.action});

  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.5)),
              const SizedBox(height: 3),
              Text(subtitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12)),
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}
