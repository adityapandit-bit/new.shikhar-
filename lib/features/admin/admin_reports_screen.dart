import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/data/local_reports.dart';

class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  late Future<LocalReportData> _report;

  @override
  void initState() {
    super.initState();
    _report = LocalReportService.load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return RefreshIndicator(
      onRefresh: () async {
        final future = LocalReportService.load();
        setState(() => _report = future);
        await future;
      },
      child: FutureBuilder<LocalReportData>(
        future: _report,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data ?? const LocalReportData(records: [], accountCount: 0);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Text('Learning reports', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.7)),
              const SizedBox(height: 5),
              Text('A local view of every profile and practice attempt saved on this device.', style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45)),
              const SizedBox(height: 22),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _AdminMetric(label: 'Local profiles', value: '${data.accountCount}', icon: Icons.people_outline),
                  _AdminMetric(label: 'Active learners', value: '${data.activeLearners}', icon: Icons.trending_up),
                  _AdminMetric(label: 'Attempts', value: '${data.records.length}', icon: Icons.assignment_turned_in_outlined),
                  _AdminMetric(label: 'Avg. accuracy', value: '${(data.averageAccuracy * 100).round()}%', icon: Icons.track_changes_outlined),
                ],
              ),
              const SizedBox(height: 26),
              Text('Recent attempts', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              if (data.records.isEmpty)
                Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(color: scheme.surfaceContainerHighest.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(18)),
                  child: const Text('No practice attempts have been saved yet.'),
                )
              else
                ...data.records.take(50).map((record) => _ReportAttemptTile(record: record)),
            ],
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

class _ReportAttemptTile extends StatelessWidget {
  const _ReportAttemptTile({required this.record});

  final LocalAttemptRecord record;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final percent = (record.attempt.accuracy * 100).round();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: scheme.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: scheme.outlineVariant)),
      child: Row(
        children: [
          CircleAvatar(child: Text(record.learnerName.isNotEmpty ? record.learnerName[0].toUpperCase() : 'L')),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(record.learnerName, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text('${record.attempt.testTitle} · ${DateFormat('d MMM, h:mm a').format(record.attempt.completedAt)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11)),
              ],
            ),
          ),
          Text('${record.attempt.score}/${record.attempt.total}', style: TextStyle(fontWeight: FontWeight.w800, color: percent >= 70 ? scheme.primary : scheme.onSurface)),
        ],
      ),
    );
  }
}
