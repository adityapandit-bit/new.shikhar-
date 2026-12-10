import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shikhar/core/curriculum/curriculum_models.dart';
import 'package:shikhar/core/data/app_controller.dart';
import 'package:shikhar/core/focus/focus_timer_controller.dart';
import 'package:shikhar/core/theme/app_theme.dart';
import 'package:shikhar/core/theme/theme_controller.dart';
import 'package:shikhar/features/auth/session_controller.dart';
import 'package:shikhar/features/students/dashboard_screen.dart';

void main() {
  testWidgets('upgraded dashboard renders focus, subjects and milestones', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final session = SessionController();
    session.profile = const UserProfile(
      id: 'dashboard-user',
      fullName: 'Asha',
      email: 'asha@example.com',
      role: UserRole.student,
      approvalStatus: ApprovalStatus.approved,
      isActive: true,
      assignedClassId: 'class-6',
      programmeId: 'cbse-6',
    );
    final app = AppController();
    await app.init();
    final focus = FocusTimerController();
    await focus.init();
    final theme = ThemeController();
    await theme.init();
    const chapter = CurriculumChapter(id: 'chapter-1', title: 'Knowing Our Numbers', summary: 'A short chapter summary.', sections: []);
    const subject = CurriculumSubject(
      id: 'cbse-6-mathematics',
      programmeId: 'cbse-6',
      name: 'Mathematics',
      description: 'Numbers and patterns',
      icon: 'math',
      color: '#2563EB',
      chapters: [chapter],
      questions: [],
    );
    const programme = CurriculumProgramme(
      definition: ProgrammeDefinition(id: 'cbse-6', title: 'CBSE Class 6', subtitle: 'Strong foundations', accent: '#087F5B', packs: []),
      subjects: [subject],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: session),
          ChangeNotifierProvider.value(value: app),
          ChangeNotifierProvider.value(value: focus),
        ],
        child: MaterialApp(
          theme: AppTheme.light(theme),
          home: Scaffold(
            body: DashboardScreen(
              programme: programme,
              onOpenSubject: (_) {},
              onResume: () async {},
              onOpenTests: () {},
              onViewProgress: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Focus session'), findsOneWidget);
    final listScrollable = find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Your subjects'), 300, scrollable: listScrollable);
    await tester.pumpAndSettle();
    expect(find.text('Your subjects'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Milestones'), 300, scrollable: listScrollable);
    await tester.pumpAndSettle();
    expect(find.text('Milestones'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
