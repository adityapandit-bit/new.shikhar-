import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/supabase/supabase_repository.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  final _repository = SupabaseRepository();
  late Future<List<Map<String, dynamic>>> _attempts;
  late Future<List<Map<String, dynamic>>> _students;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _attempts = _repository.fetchAdminAttempts();
    _students = _repository.listStudents();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: () async {
        setState(_load);
        await Future.wait([_attempts, _students]);
      },
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _attempts,
        builder: (context, attemptSnapshot) {
          return FutureBuilder<List<Map<String, dynamic>>>(
            future: _students,
            builder: (context, studentSnapshot) {
              if (attemptSnapshot.connectionState != ConnectionState.done || studentSnapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (attemptSnapshot.hasError || studentSnapshot.hasError) {
                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Text('Could not load reports.', style: TextStyle(color: scheme.error)),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: () => setState(_load), child: const Text('Retry')),
                  ],
                );
              }
              final attempts = attemptSnapshot.data ?? const [];
              final students = studentSnapshot.data ?? const [];
              final names = {for (final student in students) student['id'] as String: student['full_name'] as String? ?? 'Learner'};
              final approved = students.where((student) => student['approval_status'] == 'approved').length;
              final total = attempts.fold<int>(0, (sum, row) => sum + ((row['total'] as num?)?.toInt() ?? 0));
              final correct = attempts.fold<int>(0, (sum, row) => sum + ((row['score'] as num?)?.toInt() ?? 0));
              final accuracy = total == 0 ? 0 : correct / total;
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  Text('Learning reports', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.7)),
                  const SizedBox(height: 5),
                  Text('Live Supabase data across approved student accounts.', style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45)),
                  const SizedBox(height: 22),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _AdminMetric(label: 'Students', value: '${students.length}', icon: Icons.people_outline),
                      _AdminMetric(label: 'Approved', value: '$approved', icon: Icons.trending_up),
                      _AdminMetric(label: 'Attempts', value: '${attempts.length}', icon: Icons.assignment_turned_in_outlined),
                      _AdminMetric(label: 'Avg. accuracy', value: '${(accuracy * 100).round()}%', icon: Icons.track_changes_outlined),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Text('Recent attempts', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  if (attempts.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(26),
                      decoration: BoxDecoration(color: scheme.surfaceContainerHighest.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(18)),
                      child: const Text('No practice attempts have been saved yet.'),
                    )
                  else
                    ...attempts.take(50).map((row) {
                      final score = (row['score'] as num?)?.toInt() ?? 0;
                      final rowTotal = (row['total'] as num?)?.toInt() ?? 0;
                      final percent = rowTotal == 0 ? 0 : (score / rowTotal * 100).round();
                      final learner = names[row['user_id'] as String] ?? 'Learner';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: scheme.outlineVariant)),
                        child: Row(
                          children: [
                            CircleAvatar(child: Text(learner.characters.first.toUpperCase())),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(learner, style: const TextStyle(fontWeight: FontWeight.w800)),
                                  Text('${row['test_title']} · ${DateFormat('d MMM, h:mm a').format(DateTime.parse(row['completed_at'] as String).toLocal())}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
                                ],
                              ),
                            ),
                            Text('$score/$rowTotal', style: TextStyle(fontWeight: FontWeight.w800, color: percent >= 70 ? scheme.primary : scheme.onSurface)),
                          ],
                        ),
                      );
                    }),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _AdminMetric extends StatelessWidget {
  const _AdminMetric({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 190,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: scheme.outlineVariant)),
      child: Row(
        children: [
          Icon(icon, color: scheme.primary),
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
