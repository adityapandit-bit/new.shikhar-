import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shikhar/core/curriculum/curriculum_controller.dart';
import 'package:shikhar/core/curriculum/curriculum_models.dart';
import 'package:shikhar/core/data/app_controller.dart';
import 'package:shikhar/core/theme/theme_controller.dart';
import 'package:shikhar/features/auth/login_screen.dart';
import 'package:shikhar/features/auth/session_controller.dart';
import 'package:shikhar/features/students/student_shell.dart';

ProgrammeDefinition _programmeDefinition() => const ProgrammeDefinition(
      id: 'cbse-6',
      title: 'CBSE Class 6',
      subtitle: 'Foundation years',
      accent: '#087F5B',
      packs: [],
    );

CurriculumSubject _subject() => CurriculumSubject(
      id: 'science',
      programmeId: 'cbse-6',
      name: 'Science',
      description: 'Explore the world around you.',
      icon: 'science',
      color: '#2563EB',
      chapters: List.generate(
        4,
        (index) => CurriculumChapter(
          id: 'chapter-$index',
          title: 'Chapter $index',
          summary: 'A concise chapter summary.',
          sections: const [NoteSection(heading: 'Key idea', body: 'Read, understand and practise.')],
        ),
      ),
      questions: const [],
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('guest can enter without completing an account form', (tester) async {
    final session = SessionController();
    await tester.pumpWidget(ChangeNotifierProvider.value(value: session, child: const MaterialApp(home: LoginScreen())));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Just browsing? Continue as a guest'));
    await tester.tap(find.text('Just browsing? Continue as a guest'));
    await tester.pumpAndSettle();
    expect(find.text('Start learning'), findsOneWidget);
    await tester.ensureVisible(find.text('Start learning'));
    await tester.tap(find.text('Start learning'));
    await tester.pumpAndSettle();
    expect(session.isAuthenticated, isTrue);
    expect(session.profile?.fullName, 'Explorer');
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('student dashboard fits a ${width.toInt()}px viewport', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final session = SessionController();
      await session.continueOffline();
      final app = AppController();
      await app.init();
      final theme = ThemeController();
      await theme.init();
      final curriculum = CurriculumController();
      final programme = CurriculumProgramme(definition: _programmeDefinition(), subjects: [_subject()]);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: session),
            ChangeNotifierProvider.value(value: app),
            ChangeNotifierProvider.value(value: theme),
            ChangeNotifierProvider.value(value: curriculum),
          ],
          child: MaterialApp(home: StudentShell(programme: programme)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pick up where you left off'), findsOneWidget);
      expect(find.text('Your subjects'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
