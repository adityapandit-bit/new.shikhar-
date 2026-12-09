import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../curriculum/curriculum_models.dart';

class LocalAttemptRecord {
  const LocalAttemptRecord({required this.userId, required this.learnerName, required this.attempt});

  final String userId;
  final String learnerName;
  final Attempt attempt;
}

class LocalReportData {
  const LocalReportData({required this.records, required this.accountCount});

  final List<LocalAttemptRecord> records;
  final int accountCount;

  int get activeLearners => records.map((record) => record.userId).toSet().length;
  double get averageAccuracy {
    if (records.isEmpty) return 0;
    final total = records.fold<int>(0, (sum, record) => sum + record.attempt.total);
    final score = records.fold<int>(0, (sum, record) => sum + record.attempt.score);
    return total == 0 ? 0 : score / total;
  }
}

class LocalReportService {
  LocalReportService._();

  static Future<LocalReportData> load() async {
    final preferences = await SharedPreferences.getInstance();
    final names = <String, String>{};
    final accountsRaw = preferences.getString('shikhar_local_accounts');
    if (accountsRaw != null) {
      final accounts = Map<String, dynamic>.from(jsonDecode(accountsRaw) as Map);
      for (final value in accounts.values) {
        final account = Map<String, dynamic>.from(value as Map);
        names[account['id'] as String] = account['full_name'] as String? ?? 'Learner';
      }
    }
    names['offline-demo'] = 'Demo learner';

    final records = <LocalAttemptRecord>[];
    for (final key in preferences.getKeys()) {
      if (!key.startsWith('shikhar_attempts_')) continue;
      final userId = key.replaceFirst('shikhar_attempts_', '');
      final raw = preferences.getString(key);
      if (raw == null) continue;
      final list = jsonDecode(raw) as List<dynamic>;
      for (final item in list) {
        records.add(
          LocalAttemptRecord(
            userId: userId,
            learnerName: names[userId] ?? 'Local learner',
            attempt: Attempt.fromJson(Map<String, dynamic>.from(item as Map)),
          ),
        );
      }
    }
    records.sort((a, b) => b.attempt.completedAt.compareTo(a.attempt.completedAt));
    return LocalReportData(records: records, accountCount: names.length);
  }
}
