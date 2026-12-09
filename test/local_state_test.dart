import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shikhar/core/curriculum/curriculum_models.dart';
import 'package:shikhar/core/data/app_controller.dart';
import 'package:shikhar/core/theme/theme_controller.dart';
import 'package:shikhar/features/auth/session_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('local account can be created, signed out and signed back in', () async {
    final session = SessionController();
    final created = await session.signUp(
      fullName: 'Asha Sharma',
      email: 'ASHA@example.com',
      password: 'shikhar123',
      role: UserRole.teacher,
    );
    expect(created, isTrue);
    expect(session.profile?.fullName, 'Asha Sharma');
    expect(session.profile?.email, 'asha@example.com');
    expect(session.profile?.role, UserRole.teacher);

    await session.signOut();
    expect(session.isAuthenticated, isFalse);

    final signedIn = await session.signIn('asha@example.com', 'shikhar123');
    expect(signedIn, isTrue);
    expect(session.profile?.fullName, 'Asha Sharma');
  });

  test('wrong password is rejected', () async {
    final session = SessionController();
    await session.signUp(
      fullName: 'Rahul',
      email: 'rahul@example.com',
      password: 'correct-password',
      role: UserRole.student,
    );
    await session.signOut();
    final signedIn = await session.signIn('rahul@example.com', 'wrong-password');
    expect(signedIn, isFalse);
    expect(session.profile, isNull);
    expect(session.error, contains('do not match'));
  });

  test('programme selection persists on the local profile', () async {
    final session = SessionController();
    await session.signUp(
      fullName: 'Neha',
      email: 'neha@example.com',
      password: 'shikhar123',
      role: UserRole.student,
    );
    await session.completeOnboarding(programmeId: 'cbse-9', classLevel: 9);
    expect(session.profile?.programmeId, 'cbse-9');

    final restored = SessionController();
    await restored.init();
    expect(restored.profile?.programmeId, 'cbse-9');
    expect(restored.profile?.classLevel, 9);
  });

  test('attempts and chapter completion persist locally', () async {
    final app = AppController();
    await app.init();
    final attempt = Attempt(
      id: 'a1',
      testId: 't1',
      testTitle: 'Practice',
      subjectId: 's1',
      subjectName: 'Science',
      programmeId: 'cbse-6',
      score: 3,
      total: 5,
      durationSeconds: 120,
      completedAt: DateTime.now(),
    );
    await app.recordAttempt(attempt);
    await app.setChapterCompleted('chapter-1', true);

    final restored = AppController();
    await restored.init();
    expect(restored.attempts.single.id, 'a1');
    expect(restored.averageAccuracy, 0.6);
    expect(restored.isChapterCompleted('chapter-1'), isTrue);
    expect(restored.todayStudyMinutes, greaterThanOrEqualTo(2));
  });

  test('daily goal and focus sessions persist and count toward progress', () async {
    final app = AppController();
    await app.init();
    await app.setDailyGoalMinutes(45);
    await app.addFocusSession(25);

    expect(app.dailyGoalMinutes, 45);
    expect(app.todayFocusMinutes, 25);
    expect(app.todayStudyMinutes, greaterThanOrEqualTo(25));
    expect(app.dailyGoalProgress, greaterThan(0));
    expect(app.totalXp, greaterThan(0));
    expect(app.backupJson(), contains('focus_sessions'));

    final restored = AppController();
    await restored.init();
    expect(restored.dailyGoalMinutes, 45);
    expect(restored.focusSessions.single.minutes, 25);
  });

  test('resources are shared locally across profiles', () async {
    SharedPreferences.setMockInitialValues({
      'shikhar_resources_v1': '[]',
    });
    final app = AppController();
    await app.init();
    final resource = ResourceItem(
      id: 'r1',
      programmeId: 'cbse-6',
      subjectId: 'science',
      title: 'Worksheet',
      description: '',
      type: 'link',
      url: 'https://example.com',
      createdAt: DateTime.now(),
    );
    await app.addResource(resource);

    final otherProfile = AppController();
    await otherProfile.syncForUser(
      const UserProfile(id: 'another-user', fullName: 'Other', email: 'other@example.com', role: UserRole.student),
    );
    expect(otherProfile.resources.single.id, 'r1');
  });

  test('password can be changed and the old password stops working', () async {
    final session = SessionController();
    await session.signUp(
      fullName: 'Kabir',
      email: 'kabir@example.com',
      password: 'old-password',
      role: UserRole.student,
    );
    final changed = await session.changePassword(currentPassword: 'old-password', newPassword: 'new-password');
    expect(changed, isTrue);
    await session.signOut();
    expect(await session.signIn('kabir@example.com', 'old-password'), isFalse);
    expect(await session.signIn('kabir@example.com', 'new-password'), isTrue);
  });

  test('backup JSON contains progress and clearProgress resets it', () async {
    final app = AppController();
    await app.init();
    await app.recordAttempt(
      Attempt(
        id: 'backup-attempt',
        testId: 'test',
        testTitle: 'Backup test',
        subjectId: 'subject',
        subjectName: 'Mathematics',
        programmeId: 'cbse-6',
        score: 4,
        total: 5,
        durationSeconds: 60,
        completedAt: DateTime.now(),
      ),
    );
    await app.setChapterCompleted('chapter-1', true);
    expect(app.backupJson(), contains('backup-attempt'));
    expect(app.backupJson(), contains('chapter-1'));

    await app.clearProgress();
    expect(app.attempts, isEmpty);
    expect(app.completedChapters, isEmpty);
  });

  test('resource update keeps one entry with the same id', () async {
    final app = AppController();
    await app.init();
    final resource = ResourceItem(
      id: 'editable-resource',
      programmeId: 'cbse-6',
      subjectId: 'science',
      title: 'Original',
      description: '',
      type: 'link',
      url: 'https://example.com',
      createdAt: DateTime.now(),
    );
    await app.addResource(resource);
    await app.updateResource(
      ResourceItem(
        id: resource.id,
        programmeId: resource.programmeId,
        subjectId: resource.subjectId,
        title: 'Updated',
        description: 'Changed',
        type: resource.type,
        url: resource.url,
        createdAt: resource.createdAt,
      ),
    );
    expect(app.resources, hasLength(1));
    expect(app.resources.single.title, 'Updated');
  });

  test('resume programme and chapter are stored per profile and programme', () async {
    final app = AppController();
    await app.syncForUser(const UserProfile(id: 'resume-user', fullName: 'Resume', email: 'resume@example.com', role: UserRole.student));
    await app.selectProgramme('cbse-8');
    await app.rememberChapter('chapter-8-2');
    expect(await app.restoreLastProgramme(), 'cbse-8');
    expect(await app.lastChapterForProgramme('cbse-8'), 'chapter-8-2');
    expect(await app.lastChapterForProgramme('cbse-9'), isNull);

    await app.syncForUser(const UserProfile(id: 'other-resume-user', fullName: 'Other', email: 'other-resume@example.com', role: UserRole.student));
    expect(await app.restoreLastProgramme(), isNull);
    expect(await app.lastChapterForProgramme('cbse-8'), isNull);
  });

  test('theme mode persists', () async {
    final theme = ThemeController();
    await theme.init();
    expect(theme.mode, ThemeMode.system);
    await theme.setMode(ThemeMode.dark);
    expect(theme.isDark, isTrue);

    final restored = ThemeController();
    await restored.init();
    expect(restored.mode, ThemeMode.dark);
  });
}
