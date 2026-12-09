import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/curriculum/curriculum_models.dart';
import '../../core/data/app_controller.dart';
import '../../core/theme/app_theme.dart';
import '../auth/session_controller.dart';
import '../shared/progress_ring.dart';
import '../shared/subject_icon.dart';
import 'focus_timer_card.dart';
import 'practice_test_runner_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.programme,
    required this.onOpenSubject,
    required this.onResume,
    required this.onOpenTests,
    required this.onViewProgress,
  });

  final CurriculumProgramme programme;
  final ValueChanged<String> onOpenSubject;
  final Future<void> Function() onResume;
  final VoidCallback onOpenTests;
  final VoidCallback onViewProgress;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  CurriculumSubject? _resumeSubject;
  CurriculumChapter? _resumeChapter;

  @override
  void initState() {
    super.initState();
    _loadResume();
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.programme.id != widget.programme.id) _loadResume();
  }

  Future<void> _loadResume() async {
    final app = context.read<AppController>();
    final lastId = await app.lastChapterForProgramme(widget.programme.id);
    if (!mounted) return;
    CurriculumSubject? subject;
    CurriculumChapter? chapter;
    for (final item in widget.programme.subjects) {
      for (final candidate in item.chapters) {
        if (candidate.id == lastId) {
          subject = item;
          chapter = candidate;
          break;
        }
      }
      if (chapter != null) break;
    }
    subject ??= _firstSubjectWithWork();
    chapter ??= subject?.chapters.isEmpty == true ? null : subject?.chapters.first;
    setState(() {
      _resumeSubject = subject;
      _resumeChapter = chapter;
    });
  }

  CurriculumSubject? _firstSubjectWithWork() {
    for (final subject in widget.programme.subjects) {
      if (subject.chapters.any((chapter) => !context.read<AppController>().isChapterCompleted(chapter.id))) return subject;
    }
    return widget.programme.subjects.isEmpty ? null : widget.programme.subjects.first;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final session = context.watch<SessionController>();
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
    final firstName = session.profile?.fullName.split(' ').first ?? 'Learner';
    final accent = parseColor(widget.programme.accent);
    final attemptedIds = app.attempts.map((attempt) => attempt.testId).toSet();
    final allTests = widget.programme.subjects.expand((subject) => subject.tests).toList();
    final recommended = allTests.where((test) => !attemptedIds.contains(test.id)).firstOrNull ?? allTests.firstOrNull;
    final completedInProgramme = widget.programme.subjects
        .expand((subject) => subject.chapters)
        .where((chapter) => app.isChapterCompleted(chapter.id))
        .length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$greeting, $firstName', style: text.headlineSmall),
                  const SizedBox(height: 5),
                  Text(DateFormat('EEEE, d MMMM').format(DateTime.now()), style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: const Color(0xFFFFF1DC), borderRadius: BorderRadius.circular(999), border: Border.all(color: const Color(0xFFFFE0AD))),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_fire_department_rounded, color: Color(0xFFE87916), size: 18),
                  const SizedBox(width: 5),
                  Text('${app.currentStreak}', style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF9A4A00))),
                  const SizedBox(width: 3),
                  const Text('day', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF9A4A00))),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final hero = _HeroCard(
              programme: widget.programme,
              accent: accent,
              firstName: firstName,
              subject: _resumeSubject,
              chapter: _resumeChapter,
              app: app,
              onContinue: widget.onResume,
              onPractice: recommended == null ? null : () => _openTest(context, recommended),
            );
            if (constraints.maxWidth >= 880) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: hero),
                  const SizedBox(width: 16),
                  const Expanded(flex: 2, child: FocusTimerCard()),
                ],
              );
            }
            return Column(children: [hero, const SizedBox(height: 16), const FocusTimerCard()]);
          },
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 940 ? 4 : constraints.maxWidth >= 560 ? 2 : 1;
            final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
            final stats = [
              _StatData(Icons.track_changes_outlined, '${(app.averageAccuracy * 100).round()}%', 'Average accuracy', AppColors.blue),
              _StatData(Icons.assignment_turned_in_outlined, '${app.attempts.length}', 'Tests completed', AppColors.violet),
              _StatData(Icons.menu_book_outlined, '$completedInProgramme', 'Chapters completed', AppColors.emerald),
              _StatData(Icons.bolt_rounded, '${app.totalXp}', 'Total XP', AppColors.amber),
            ];
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: stats.map((stat) => SizedBox(width: width, child: _StatCard(data: stat))).toList(),
            );
          },
        ),
        const SizedBox(height: 28),
        _SectionHeader(
          title: 'Your subjects',
          subtitle: widget.programme.isNda ? 'Build exam speed with focused practice sets' : 'Pick up a chapter and keep moving forward',
          action: TextButton.icon(
            onPressed: widget.onOpenTests,
            icon: const Icon(Icons.bolt_outlined, size: 17),
            label: const Text('Practice'),
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1000 ? 3 : constraints.maxWidth >= 660 ? 2 : 1;
            final width = (constraints.maxWidth - (columns - 1) * 14) / columns;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: widget.programme.subjects.map((subject) {
                final completed = subject.chapters.where((chapter) => app.isChapterCompleted(chapter.id)).length;
                final next = subject.chapters.where((chapter) => !app.isChapterCompleted(chapter.id)).firstOrNull;
                return SizedBox(
                  width: width,
                  child: _SubjectCard(
                    subject: subject,
                    completed: completed,
                    nextChapter: next?.title,
                    onTap: () => widget.onOpenSubject(subject.id),
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 28),
        _AchievementStrip(app: app),
        const SizedBox(height: 28),
        _SectionHeader(
          title: 'Recent activity',
          subtitle: app.attempts.isEmpty ? 'Your completed tests will appear here' : 'Small wins, stacked over time',
          action: app.attempts.isEmpty ? null : TextButton(onPressed: widget.onViewProgress, child: const Text('View progress')),
        ),
        const SizedBox(height: 12),
        if (app.recentAttempts.isEmpty)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.38),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: scheme.primaryContainer, borderRadius: BorderRadius.circular(14)),
                  child: Icon(Icons.auto_graph_outlined, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Your first win is waiting', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 3),
                      Text('Take a practice test to unlock progress insights.', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
                    ],
                  ),
                ),
                if (recommended != null)
                  IconButton.filledTonal(
                    onPressed: () => _openTest(context, recommended),
                    icon: const Icon(Icons.arrow_forward_rounded),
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

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.programme,
    required this.accent,
    required this.firstName,
    required this.subject,
    required this.chapter,
    required this.app,
    required this.onContinue,
    required this.onPractice,
  });

  final CurriculumProgramme programme;
  final Color accent;
  final String firstName;
  final CurriculumSubject? subject;
  final CurriculumChapter? chapter;
  final AppController app;
  final Future<void> Function() onContinue;
  final VoidCallback? onPractice;

  @override
  Widget build(BuildContext context) {
    final dark = Color.alphaBlend(accent.withValues(alpha: 0.9), AppColors.emeraldDark);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [dark, Color.alphaBlend(accent.withValues(alpha: 0.72), AppColors.emeraldDark)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.22), blurRadius: 28, offset: const Offset(0, 14))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _MountainBackdrop(accent))),
            Padding(
              padding: const EdgeInsets.all(4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(999)),
                        child: Text(programme.title.toUpperCase(), style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 1)),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(999)),
                        child: Text('LEVEL ${app.level}', style: const TextStyle(color: Colors.white, fontSize: 9.5, fontWeight: FontWeight.w900, letterSpacing: 0.7)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text('Keep climbing,\n$firstName.', style: const TextStyle(color: Colors.white, fontSize: 31, height: 1.05, fontWeight: FontWeight.w900, letterSpacing: -1.1)),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withValues(alpha: 0.12))),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12)),
                          child: Icon(subject == null ? Icons.flag_outlined : subjectIcon(subject?.icon ?? 'book'), color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(chapter == null ? 'YOUR NEXT SET' : 'UP NEXT · ${subject?.name.toUpperCase() ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: 0.66), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.7)),
                              const SizedBox(height: 3),
                              Text(chapter?.title ?? programme.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final primary = FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: dark),
                        onPressed: onContinue,
                        icon: const Icon(Icons.play_arrow_rounded, size: 19),
                        label: Text(chapter == null ? 'Start practising' : 'Continue chapter'),
                      );
                      if (constraints.maxWidth < 360 || onPractice == null) {
                        return SizedBox(width: double.infinity, child: primary);
                      }
                      return Row(
                        children: [
                          Expanded(child: primary),
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Quick practice',
                            onPressed: onPractice,
                            style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.14), foregroundColor: Colors.white),
                            icon: const Icon(Icons.bolt_rounded),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      ProgressRing(
                        progress: app.dailyGoalProgress,
                        size: 54,
                        strokeWidth: 5,
                        color: AppColors.lime,
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        child: Text('${(app.dailyGoalProgress * 100).round()}%', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${app.todayStudyMinutes} / ${app.dailyGoalMinutes} min today', style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: app.xpIntoLevel / 500,
                                minHeight: 4,
                                backgroundColor: Colors.white.withValues(alpha: 0.15),
                                valueColor: const AlwaysStoppedAnimation(AppColors.lime),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text('${app.xpIntoLevel} / 500 XP to level ${app.level + 1}', style: TextStyle(color: Colors.white.withValues(alpha: 0.68), fontSize: 9.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MountainBackdrop extends CustomPainter {
  const _MountainBackdrop(this.accent);

  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.055);
    final path = Path()
      ..moveTo(size.width * 0.46, size.height)
      ..lineTo(size.width * 0.78, size.height * 0.18)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(path, paint);
    final path2 = Path()
      ..moveTo(size.width * 0.66, size.height)
      ..lineTo(size.width * 0.92, size.height * 0.36)
      ..lineTo(size.width * 1.08, size.height)
      ..close();
    canvas.drawPath(path2, Paint()..color = accent.withValues(alpha: 0.18));
    canvas.drawCircle(Offset(size.width * 0.84, size.height * 0.16), 34, Paint()..color = Colors.white.withValues(alpha: 0.07));
  }

  @override
  bool shouldRepaint(covariant _MountainBackdrop oldDelegate) => oldDelegate.accent != accent;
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
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: scheme.outlineVariant)),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: data.color.withValues(alpha: 0.11), borderRadius: BorderRadius.circular(12)),
            child: Icon(data.icon, color: data.color, size: 20),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data.value, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.4)),
                Text(data.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 10.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject, required this.completed, required this.nextChapter, required this.onTap});

  final CurriculumSubject subject;
  final int completed;
  final String? nextChapter;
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
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                    child: Icon(subjectIcon(subject.icon), color: color, size: 21),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.09), borderRadius: BorderRadius.circular(999)),
                    child: Text(subject.chapters.isEmpty ? '${subject.questions.length} MCQs' : '${(progress * 100).round()}%', style: TextStyle(color: color, fontSize: 9.5, fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Text(subject.name, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                subject.chapters.isEmpty ? 'Full practice set · ${subject.questions.length} questions' : nextChapter ?? 'All chapters complete · ready to revise',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11.5),
              ),
              const SizedBox(height: 15),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(value: progress, minHeight: 5, backgroundColor: scheme.surfaceContainerHighest, valueColor: AlwaysStoppedAnimation(color)),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(subject.chapters.isEmpty ? 'Exam practice' : '$completed/${subject.chapters.length} chapters', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 10)),
                  const Spacer(),
                  Icon(Icons.arrow_forward_rounded, size: 16, color: color),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AchievementStrip extends StatelessWidget {
  const _AchievementStrip({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    final achievements = [
      _AchievementData('First step', 'Complete a chapter', Icons.flag_outlined, app.completedChapters.isNotEmpty),
      _AchievementData('Test starter', 'Finish a practice test', Icons.quiz_outlined, app.attempts.isNotEmpty),
      _AchievementData('Sharp mind', 'Score 80% in a test', Icons.psychology_outlined, app.attempts.any((attempt) => attempt.accuracy >= 0.8)),
      _AchievementData('On a roll', 'Build a 3-day streak', Icons.local_fire_department_outlined, app.currentStreak >= 3),
      _AchievementData('Deep focus', 'Finish a focus session', Icons.timer_outlined, app.focusSessions.isNotEmpty),
      _AchievementData('Summit club', 'Earn 1,000 XP', Icons.terrain_outlined, app.totalXp >= 1000),
    ];
    final unlocked = achievements.where((achievement) => achievement.unlocked).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: 'Milestones', subtitle: '$unlocked of ${achievements.length} badges unlocked'),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: achievements.map((achievement) {
              final scheme = Theme.of(context).colorScheme;
              return Container(
                width: 146,
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: achievement.unlocked ? scheme.surface : scheme.surfaceContainerHighest.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: achievement.unlocked ? scheme.primary.withValues(alpha: 0.28) : scheme.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: achievement.unlocked ? scheme.primaryContainer : scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(achievement.icon, size: 19, color: achievement.unlocked ? scheme.onPrimaryContainer : scheme.onSurfaceVariant.withValues(alpha: 0.55)),
                    ),
                    const SizedBox(height: 11),
                    Text(achievement.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    const SizedBox(height: 3),
                    Text(achievement.detail, maxLines: 2, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 9.5, height: 1.3)),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _AchievementData {
  const _AchievementData(this.title, this.detail, this.icon, this.unlocked);

  final String title;
  final String detail;
  final IconData icon;
  final bool unlocked;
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
            child: Text('$percent%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: scheme.onSurface)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(attempt.testTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('${attempt.subjectName} · ${DateFormat('d MMM').format(attempt.completedAt)}', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
              ],
            ),
          ),
          Text('${attempt.score}/${attempt.total}', style: const TextStyle(fontWeight: FontWeight.w900)),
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
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 3),
              Text(subtitle, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 11.5)),
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}
