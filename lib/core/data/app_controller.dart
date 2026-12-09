import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../curriculum/curriculum_models.dart';
import '../../features/auth/session_controller.dart';

class AppController extends ChangeNotifier {
  String? selectedProgrammeId;
  List<Attempt> attempts = const [];
  List<ResourceItem> resources = const [];
  Map<String, DateTime> completedChapters = {};
  String? _storageUserId;

  Future<void> init() async {
    final preferences = await SharedPreferences.getInstance();
    selectedProgrammeId = preferences.getString('shikhar_last_programme');
    _storageUserId = preferences.getString('shikhar_last_user') ?? 'offline-demo';
    await _loadLocal();
    notifyListeners();
  }

  Future<void> syncForUser(UserProfile? profile) async {
    _storageUserId = profile?.id ?? 'offline-demo';
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('shikhar_last_user', _storageUserId!);
    selectedProgrammeId = profile?.programmeId ?? preferences.getString('shikhar_last_programme_$_storageUserId');
    await _loadLocal();
    notifyListeners();
  }

  Future<void> selectProgramme(String programmeId) async {
    selectedProgrammeId = programmeId;
    await rememberProgramme(programmeId);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('shikhar_last_programme', programmeId);
    notifyListeners();
  }

  Future<void> recordAttempt(Attempt attempt) async {
    attempts = [attempt, ...attempts.where((item) => item.id != attempt.id)];
    await _persistLocal();
    notifyListeners();
  }

  Future<void> setChapterCompleted(String chapterId, bool completed) async {
    if (completed) {
      completedChapters[chapterId] = DateTime.now();
    } else {
      completedChapters.remove(chapterId);
    }
    await _persistLocal();
    notifyListeners();
  }

  bool isChapterCompleted(String chapterId) => completedChapters.containsKey(chapterId);

  Future<void> rememberProgramme(String programmeId) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('shikhar_last_programme_${_storageUserId ?? 'offline-demo'}', programmeId);
  }

  Future<void> rememberChapter(String chapterId) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('shikhar_last_chapter_${_storageUserId ?? 'offline-demo'}_${selectedProgrammeId ?? ''}', chapterId);
  }

  Future<String?> lastChapterForProgramme(String programmeId) => SharedPreferences.getInstance().then(
        (preferences) => preferences.getString('shikhar_last_chapter_${_storageUserId ?? 'offline-demo'}_$programmeId'),
      );

  Future<String?> restoreLastProgramme() => SharedPreferences.getInstance().then(
        (preferences) => preferences.getString('shikhar_last_programme_${_storageUserId ?? 'offline-demo'}'),
      );

  Future<void> addResource(ResourceItem resource) async {
    resources = [resource, ...resources];
    await _persistLocal();
    notifyListeners();
  }

  Future<void> updateResource(ResourceItem resource) async {
    resources = [resource, ...resources.where((item) => item.id != resource.id)];
    await _persistLocal();
    notifyListeners();
  }

  Future<void> deleteResource(String resourceId) async {
    resources = resources.where((resource) => resource.id != resourceId).toList();
    await _persistLocal();
    notifyListeners();
  }

  Map<String, dynamic> backupData() => {
      'app': 'SHIKHAR',
      'version': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'programme_id': selectedProgrammeId,
      'attempts': attempts.map((attempt) => attempt.toJson()).toList(),
      'completed_chapters': completedChapters.map((key, value) => MapEntry(key, value.toIso8601String())),
      'resources': resources.map((resource) => resource.toJson()).toList(),
    };

  String backupJson() => jsonEncode(backupData());

  Future<void> clearProgress() async {
    attempts = [];
    completedChapters = {};
    await _persistLocal();
    notifyListeners();
  }

  int get todayStudyMinutes {
    final now = DateTime.now();
    final attemptMinutes = attempts
        .where((attempt) => _sameDay(attempt.completedAt, now))
        .fold<int>(0, (sum, attempt) => sum + (attempt.durationSeconds / 60).ceil());
    final chapterMinutes = completedChapters.values
        .where((date) => _sameDay(date, now))
        .length *
        8;
    return attemptMinutes + chapterMinutes;
  }

  int get currentStreak {
    final dates = <DateTime>{
      ...attempts.map((attempt) => DateTime(attempt.completedAt.year, attempt.completedAt.month, attempt.completedAt.day)),
      ...completedChapters.values.map((date) => DateTime(date.year, date.month, date.day)),
    };
    var cursor = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    if (!dates.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var streak = 0;
    while (dates.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  double get averageAccuracy {
    if (attempts.isEmpty) return 0;
    final totalQuestions = attempts.fold<int>(0, (sum, attempt) => sum + attempt.total);
    final correct = attempts.fold<int>(0, (sum, attempt) => sum + attempt.score);
    return totalQuestions == 0 ? 0 : correct / totalQuestions;
  }

  Map<String, double> accuracyBySubject() {
    final totals = <String, int>{};
    final correct = <String, int>{};
    for (final attempt in attempts) {
      totals[attempt.subjectName] = (totals[attempt.subjectName] ?? 0) + attempt.total;
      correct[attempt.subjectName] = (correct[attempt.subjectName] ?? 0) + attempt.score;
    }
    return totals.map((subject, total) => MapEntry(subject, total == 0 ? 0 : (correct[subject] ?? 0) / total));
  }

  List<Attempt> get recentAttempts => attempts.take(5).toList();

  Future<void> _loadLocal() async {
    final preferences = await SharedPreferences.getInstance();
    final userId = _storageUserId ?? 'offline-demo';
    final attemptRaw = preferences.getString('shikhar_attempts_$userId');
    final resourceRaw = preferences.getString('shikhar_resources_v1');
    final chapterRaw = preferences.getString('shikhar_chapters_$userId');
    attempts = attemptRaw == null
        ? []
        : (jsonDecode(attemptRaw) as List<dynamic>)
            .map((item) => Attempt.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
    resources = resourceRaw == null
        ? []
        : (jsonDecode(resourceRaw) as List<dynamic>)
            .map((item) => ResourceItem.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
    completedChapters = chapterRaw == null
        ? {}
        : (jsonDecode(chapterRaw) as Map<String, dynamic>).map(
            (key, value) => MapEntry(key, DateTime.parse(value as String)),
          );
  }

  Future<void> _persistLocal() async {
    final preferences = await SharedPreferences.getInstance();
    final userId = _storageUserId ?? 'offline-demo';
    await preferences.setString('shikhar_attempts_$userId', jsonEncode(attempts.map((attempt) => attempt.toJson()).toList()));
    await preferences.setString('shikhar_resources_v1', jsonEncode(resources.map((resource) => resource.toJson()).toList()));
    await preferences.setString(
      'shikhar_chapters_$userId',
      jsonEncode(completedChapters.map((key, value) => MapEntry(key, value.toIso8601String()))),
    );
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}
