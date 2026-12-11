import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shikhar/core/curriculum/curriculum_models.dart';
import 'package:shikhar/core/data/app_controller.dart';
import 'package:shikhar/core/theme/theme_controller.dart';
import 'package:shikhar/core/supabase/supabase_repository.dart';
import 'package:shikhar/features/auth/login_screen.dart';
import 'package:shikhar/features/auth/session_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('profile approval and class assignment gate access', () {
    final pending = UserProfile(id: 'pending', fullName: 'Pending', email: 'pending@example.com', role: UserRole.student);
    expect(pending.canAccessClass, isFalse);

    const approved = UserProfile(
      id: 'approved',
      fullName: 'Approved',
      email: 'approved@example.com',
      role: UserRole.student,
      approvalStatus: ApprovalStatus.approved,
      isActive: true,
      assignedClassId: 'class-9',
      programmeId: 'cbse-9',
    );
    expect(approved.canAccessClass, isTrue);

    final restored = UserProfile.fromAccount(approved.toJson());
    expect(restored.approvalStatus, ApprovalStatus.approved);
    expect(restored.assignedClassId, 'class-9');
    expect(restored.programmeId, 'cbse-9');
  });

  test('students cannot self-select a programme during onboarding', () async {
    final session = SessionController();
    session.profile = const UserProfile(
      id: 'approved',
      fullName: 'Approved',
      email: 'approved@example.com',
      role: UserRole.student,
      approvalStatus: ApprovalStatus.approved,
      isActive: true,
      assignedClassId: 'class-9',
      programmeId: 'cbse-9',
    );
    await session.completeOnboarding(programmeId: 'cbse-10', classLevel: 10);
    expect(session.profile?.programmeId, 'cbse-9');
    expect(session.profile?.assignedClassId, 'class-9');
  });

  test('chat messages decode server timestamps', () {
    final message = ChatMessage.fromRow({
      'id': 'message-1',
      'conversation_id': 'conversation-1',
      'sender_id': 'student-1',
      'body': 'Sir, I have a doubt.',
      'created_at': '2026-12-10T18:30:00Z',
      'read_at': '2026-12-10T18:31:00Z',
    });
    expect(message.body, 'Sir, I have a doubt.');
    expect(message.conversationId, 'conversation-1');
    expect(message.createdAt.isUtc, isFalse);
    expect(message.readAt?.toUtc(), DateTime.utc(2026, 12, 10, 18, 31));
    expect(ChatMessage.fromRow({
      'id': 'm', 'conversation_id': 'c', 'sender_id': 's',
      'body': 'hello', 'created_at': '2026-12-10T18:30:00Z',
    }).readAt, isNull);
  });

  testWidgets('login offers password recovery without exposing an account', (tester) async {
    final session = SessionController();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    expect(find.text('Forgot password?'), findsOneWidget);
    await tester.tap(find.text('Forgot password?'));
    await tester.pump();
    expect(find.text('Enter your email address first.'), findsOneWidget);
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
