import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/curriculum/curriculum_controller.dart';
import '../../core/curriculum/curriculum_models.dart';
import '../../core/data/app_controller.dart';
import '../../core/utils/pdf_exporter.dart';
import '../auth/session_controller.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final curriculum = context.watch<CurriculumController>();
    final session = context.watch<SessionController>();
    final programme = curriculum.programme;
    final scheme = Theme.of(context).colorScheme;
    final subjectAccuracy = app.accuracyBySubject();
    final weekly = _weeklyMinutes(app.attempts);
    final maxMinutes = weekly.fold<int>(0, (max, value) => value > max ? value : max);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your progress', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.7)),
                  const SizedBox(height: 5),
                  Text('Consistency beats cramming. Keep showing up.', style: TextStyle(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Export progress report',
              onPressed: () => _exportReport(context, programme?.title ?? 'SHIKHAR'),
              icon: const Icon(Icons.ios_share_outlined),
            ),
          ],
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900 ? 4 : constraints.maxWidth >= 560 ? 2 : 1;
            final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
            final cards = [
              _ProgressMetric(icon: Icons.track_changes_outlined, label: 'Average accuracy', value: '${(app.averageAccuracy * 100).round()}%', color: scheme.primary),
              _ProgressMetric(icon: Icons.assignment_turned_in_outlined, label: 'Tests completed', value: '${app.attempts.length}', color: Colors.blue),
              _ProgressMetric(icon: Icons.local_fire_department_outlined, label: 'Current streak', value: '${app.currentStreak} days', color: Colors.orange),
              _ProgressMetric(icon: Icons.menu_book_outlined, label: 'Chapters completed', value: '${app.completedChapters.length}', color: Colors.purple),
            ];
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: cards.map((card) => SizedBox(width: width, child: card)).toList(),
            );
          },
        ),
        const SizedBox(height: 24),
        _ProgressPanel(
          title: 'Study activity',
          subtitle: 'Minutes studied over the last 7 days',
          child: SizedBox(
            height: 170,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (index) {
                final date = DateTime.now().subtract(Duration(days: 6 - index));
                final minutes = weekly[index];
                final heightRatio = maxMinutes == 0 ? 0.04 : minutes / maxMinutes;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text('$minutes', style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 5),
                        Container(
                          height: 100 * heightRatio + 5,
                          decoration: BoxDecoration(
                            color: index == 6 ? scheme.primary : scheme.primary.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(DateFormat('E').format(date).substring(0, 3), style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 16),
        _ProgressPanel(
          title: 'Subject accuracy',
          subtitle: subjectAccuracy.isEmpty ? 'Complete tests to see subject insights' : 'Based on all recorded attempts',
          child: subjectAccuracy.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Text('No test data yet. Your subject breakdown will appear here.'),
                )
              : Column(
                  children: subjectAccuracy.entries.map((entry) {
                    final value = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w700))),
                              Text('${(value * 100).round()}%', style: TextStyle(fontWeight: FontWeight.w800, color: scheme.primary)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(value: value, minHeight: 7, backgroundColor: scheme.surfaceContainerHighest, valueColor: AlwaysStoppedAnimation(scheme.primary)),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 16),
        _ProgressPanel(
          title: 'Attempt history',
          subtitle: '${app.attempts.length} saved on this device',
          child: app.attempts.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Text('No attempts yet. Your test history will appear here.'),
                )
              : Column(
                  children: app.attempts.map((attempt) {
                    final percent = (attempt.accuracy * 100).round();
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: percent >= 70 ? scheme.primaryContainer : scheme.tertiaryContainer,
                        child: Text('$percent%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                      title: Text(attempt.testTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${attempt.subjectName} · ${DateFormat('d MMM, h:mm a').format(attempt.completedAt)}'),
                      trailing: Text('${attempt.score}/${attempt.total}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }

  List<int> _weeklyMinutes(List<Attempt> attempts) {
    final now = DateTime.now();
    return List.generate(7, (index) {
      final date = now.subtract(Duration(days: 6 - index));
      return attempts
          .where((attempt) => attempt.completedAt.year == date.year && attempt.completedAt.month == date.month && attempt.completedAt.day == date.day)
          .fold<int>(0, (sum, attempt) => sum + (attempt.durationSeconds / 60).ceil());
    });
  }

  Future<void> _exportReport(BuildContext context, String programmeTitle) async {
    final app = context.read<AppController>();
    final session = context.read<SessionController>();
    try {
      await PdfExporter.shareProgressReport(
        learnerName: session.profile?.fullName ?? 'SHIKHAR Learner',
        programmeTitle: programmeTitle,
        attempts: app.attempts,
        averageAccuracy: app.averageAccuracy,
        streak: app.currentStreak,
      );
    } catch (exception) {
      if (context.mounted) {
        ScaffMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not create the report on this device.')));
      }
    }
  }
}

class _ProgressMetric extends StatelessWidget {
  const _ProgressMetric({required this.icon, required this.label, required this.value, required this.color});

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: scheme.outlineVariant)),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
              Text(label, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({required this.title, required this.subtitle, required this.child});

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: scheme.outlineVariant)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(subtitle, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}
