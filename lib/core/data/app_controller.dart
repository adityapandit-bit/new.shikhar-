import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/session_controller.dart';
import '../curriculum/curriculum_models.dart';
import '../supabase/supabase_repository.dart';

class AppController extends ChangeNotifier {
  AppController({SupabaseRepository? supabaseRepository}) : _supabaseRepository = supabaseRepository;

  final SupabaseRepository? _supabaseRepository;
  String? selectedProgrammeId;
  List<Attempt> attempts = const [];
  List<ResourceItem> resources = const [];
  Map<String, DateTime> completedChapters = {};
  List<FocusSession> focusSessions = const [];
  int dailyGoalMinutes = 30;
  String? _storageUserId;
  UserProfile? _profile;

  Future<void> init() async {
    final preferences = await SharedPreferences.getInstance();
    selectedProgrammeId = preferences.getString('shikhar_last_programme');
    _storageUserId = preferences.getString('shikhar_last_user') ?? 'offline-demo';
    await _loadLocal();
    notifyListeners();
  }

  Future<void> syncForUser(UserProfile? profile) async {
    _profile = profile;
    _storageUserId = profile?.id ?? 'offline-demo';
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('shikhar_last_user', _storageUserId!);
    selectedProgrammeId = profile?.programmeId ?? preferences.getString('shikhar_last_programme_$_storageUserId');
    await _loadLocal();
    notifyListeners();
    await _syncRemote();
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

  Future<({Attempt attempt, PracticeTest test})> submitRemoteTest({
    required PracticeTest test,
    required Map<int, int> answers,
    required int durationSeconds,
  }) async {
    final repository = _supabaseRepository;
    if (repository == null) throw StateError('Online test submission is not configured.');
    return repository.submitPracticeTest(test: test, answers: answers, durationSeconds: durationSeconds);
  }

  Future<void> setChapterCompleted(String chapterId, bool completed) async {
    if (completed) {
      completedChapters[chapterId] = DateTime.now();
    } else {
      completedChapters.remove(chapterId);
    }
    await _persistLocal();
    notifyListeners();
    await _pushChapterProgress(chapterId, completed);
  }

  Future<void> setDailyGoalMinutes(int minutes) async {
    if (minutes < 10 || minutes > 120) return;
    dailyGoalMinutes = minutes;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt('shikhar_daily_goal_${_storageUserId ?? 'offline-demo'}', minutes);
    notifyListeners();
    await _pushDailyGoal(minutes);
  }

  Future<void> addFocusSession(int minutes) async {
    if (minutes <= 0) return;
    final session = FocusSession(minutes: minutes, completedAt: DateTime.now());
    focusSessions = [session, ...focusSessions];
    await _persistLocal();
    notifyListeners();
    await _pushFocusSession(session);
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
    await _pushResource(resource);
  }

  Future<void> updateResource(ResourceItem resource) async {
    resources = [resource, ...resources.where((item) => item.id != resource.id)];
    await _persistLocal();
    notifyListeners();
    await _pushResource(resource);
  }

  Future<void> deleteResource(String resourceId) async {
    resources = resources.where((resource) => resource.id != resourceId).toList();
    await _persistLocal();
    notifyListeners();
    await _deleteResource(resourceId);
  }

  Map<String, dynamic> backupData() => {
      'app': 'SHIKHAR',
      'version': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'programme_id': selectedProgrammeId,
      'attempts': attempts.map((attempt) => attempt.toJson()).toList(),
      'completed_chapters': completedChapters.map((key, value) => MapEntry(key, value.toIso8601String())),
      'focus_sessions': focusSessions.map((session) => session.toJson()).toList(),
      'daily_goal_minutes': dailyGoalMinutes,
      'resources': resources.map((resource) => resource.toJson()).toList(),
    };

  String backupJson() => jsonEncode(backupData());

  Future<void> clearProgress() async {
    attempts = [];
    completedChapters = {};
    focusSessions = [];
    await _persistLocal();
    notifyListeners();
    await _clearRemoteProgress();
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
    final focusMinutes = focusSessions
        .where((session) => _sameDay(session.completedAt, now))
        .fold<int>(0, (sum, session) => sum + session.minutes);
    return attemptMinutes + chapterMinutes + focusMinutes;
  }

  int get todayFocusMinutes {
    final now = DateTime.now();
    return focusSessions
        .where((session) => _sameDay(session.completedAt, now))
        .fold<int>(0, (sum, session) => sum + session.minutes);
  }

  double get dailyGoalProgress => dailyGoalMinutes == 0 ? 0 : (todayStudyMinutes / dailyGoalMinutes).clamp(0, 1).toDouble();

  int get totalXp {
    final attemptXp = attempts.fold<int>(0, (sum, attempt) => sum + 40 + attempt.score * 10);
    final chapterXp = completedChapters.length * 60;
    final focusXp = focusSessions.fold<int>(0, (sum, session) => sum + 20 + session.minutes * 2);
    return attemptXp + chapterXp + focusXp;
  }

  int get level => (totalXp ~/ 500) + 1;
  int get xpIntoLevel => totalXp % 500;

  String get levelTitle {
    if (level >= 10) return 'Summit Scholar';
    if (level >= 7) return 'Peak Performer';
    if (level >= 5) return 'Momentum Maker';
    if (level >= 3) return 'Rising Thinker';
    return 'Curious Learner';
  }

  int get currentStreak {
    final dates = <DateTime>{
      ...attempts.map((attempt) => DateTime(attempt.completedAt.year, attempt.completedAt.month, attempt.completedAt.day)),
      ...completedChapters.values.map((date) => DateTime(date.year, date.month, date.day)),
      ...focusSessions.map((session) => DateTime(session.completedAt.year, session.completedAt.month, session.completedAt.day)),
    };
    var cursor = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    if (!dates.contains(cursor)) cursor = cursor.subtract(const Duration(days: 1));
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

  bool get _canUseRemote {
    final profile = _profile;
    return _supabaseRepository != null && profile != null && (profile.isAdmin || profile.canAccessClass);
  }

  Future<void> _syncRemote() async {
    if (!_canUseRemote) return;
    final repository = _supabaseRepository!;
    final userId = _profile!.id;
    try {
      if (_profile!.isAdmin) {
        final remoteResources = await repository.fetchResources();
        final remoteIds = remoteResources.map((resource) => resource.id).toSet();
        final resourceMap = {for (final resource in resources) resource.id: resource, for (final resource in remoteResources) resource.id: resource};
        resources = resourceMap.values.toList();
        for (final resource in resources) {
          if (!remoteIds.contains(resource.id)) await repository.upsertResource(resource);
        }
        await _persistLocal();
        notifyListeners();
        return;
      }
      final remoteAttempts = await repository.fetchAttempts(userId);
      final remoteProgress = await repository.fetchChapterProgress(userId);
      final remoteFocus = await repository.fetchFocusSessions(userId);
      final remoteGoal = await repository.fetchDailyGoal(userId);
      final remoteResources = await repository.fetchResources();
      final localResources = resources.where((resource) => resource.classId == _profile!.assignedClassId).toList();
      final attemptMap = {for (final attempt in attempts) attempt.id: attempt, for (final attempt in remoteAttempts) attempt.id: attempt};
      attempts = attemptMap.values.toList()..sort((a, b) => b.completedAt.compareTo(a.completedAt));
      completedChapters = {...remoteProgress, ...completedChapters};
      final focusMap = {for (final session in focusSessions) session.id: session, for (final session in remoteFocus) session.id: session};
      focusSessions = focusMap.values.toList()..sort((a, b) => b.completedAt.compareTo(a.completedAt));
      if (remoteGoal != null) dailyGoalMinutes = remoteGoal;
      final resourceMap = {for (final resource in localResources) resource.id: resource, for (final resource in remoteResources) resource.id: resource};
      resources = resourceMap.values.toList();
      await _persistLocal();
      for (final entry in completedChapters.entries) {
        await repository.upsertChapterProgress(userId, entry.key, entry.value);
      }
      for (final session in focusSessions) {
        await repository.upsertFocusSession(userId, session);
      }
      notifyListeners();
    } catch (_) {
      // Local state remains authoritative while offline. The next sync retries.
    }
  }

  Future<void> _pushChapterProgress(String chapterId, bool completed) async {
    if (!_canUseRemote || _profile!.isAdmin) return;
    try {
      final repository = _supabaseRepository!;
      if (completed) {
        await repository.upsertChapterProgress(_profile!.id, chapterId, completedChapters[chapterId] ?? DateTime.now());
      } else {
        await repository.deleteChapterProgress(_profile!.id, chapterId);
      }
    } catch (_) {}
  }

  Future<void> _pushFocusSession(FocusSession session) async {
    if (!_canUseRemote || _profile!.isAdmin) return;
    try {
      await _supabaseRepository!.upsertFocusSession(_profile!.id, session);
    } catch (_) {}
  }

  Future<void> _pushDailyGoal(int minutes) async {
    if (!_canUseRemote || _profile!.isAdmin) return;
    try {
      await _supabaseRepository!.saveDailyGoal(_profile!.id, minutes);
    } catch (_) {}
  }

  Future<void> _pushResource(ResourceItem resource) async {
    if (!_canUseRemote) return;
    try {
      await _supabaseRepository!.upsertResource(resource);
    } catch (_) {}
  }

  Future<void> _deleteResource(String id) async {
    if (!_canUseRemote) return;
    try {
      await _supabaseRepository!.deleteResource(id);
    } catch (_) {}
  }

  Future<void> _clearRemoteProgress() async {
    final profile = _profile;
    final repository = _supabaseRepository;
    if (repository == null || profile == null || profile.isAdmin || !profile.canAccessClass) return;
    try {
      await repository.deleteAllAttempts(profile.id);
      await repository.deleteAllChapterProgress(profile.id);
      await repository.deleteAllFocusSessions(profile.id);
    } catch (_) {}
  }

  Future<void> _loadLocal() async {
    final preferences = await SharedPreferences.getInstance();
    final userId = _storageUserId ?? 'offline-demo';
    final attemptRaw = preferences.getString('shikhar_attempts_$userId');
    final resourceRaw = preferences.getString('shikhar_resources_v1');
    final chapterRaw = preferences.getString('shikhar_chapters_$userId');
    final focusRaw = preferences.getString('shikhar_focus_sessions_$userId');
    dailyGoalMinutes = preferences.getInt('shikhar_daily_goal_$userId') ?? 30;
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
    focusSessions = focusRaw == null
        ? []
        : (jsonDecode(focusRaw) as List<dynamic>)
            .map((item) => FocusSession.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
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
    await preferences.setString(
      'shikhar_focus_sessions_$userId',
      jsonEncode(focusSessions.map((session) => session.toJson()).toList()),
    );
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

class FocusSession {
  FocusSession({String? id, required this.minutes, required this.completedAt})
      : id = id ?? 'focus-${DateTime.now().microsecondsSinceEpoch}';

  final String id;
  final int minutes;
  final DateTime completedAt;

  factory FocusSession.fromJson(Map<String, dynamic> json) => FocusSession(
        id: json['id'] as String? ?? 'focus-${DateTime.parse(json['completed_at'] as String? ?? json['completedAt'] as String).microsecondsSinceEpoch}',
        minutes: (json['minutes'] as num).toInt(),
        completedAt: DateTime.parse(json['completed_at'] as String? ?? json['completedAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'minutes': minutes,
        'completed_at': completedAt.toUtc().toIso8601String(),
      };
}
