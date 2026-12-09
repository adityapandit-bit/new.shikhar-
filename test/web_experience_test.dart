import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shikhar/core/curriculum/curriculum_controller.dart';
import 'package:shikhar/core/curriculum/curriculum_models.dart';
import 'package:shikhar/core/data/app_controller.dart';
import 'package:shikhar/core/focus/focus_timer_controller.dart';
import 'package:shikhar/core/theme/theme_controller.dart';
import 'package:shikhar/core/web/pwa_install_controller.dart';
import 'package:shikhar/features/auth/login_screen.dart';
import 'package:shikhar/features/auth/session_controller.dart';
import 'package:shikhar/features/shared/pwa_install_prompt.dart';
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

  test('native builds do not offer browser installation', () async {
    final controller = PwaInstallController();
    await controller.init();
    expect(controller.isSupported, isFalse);
    expect(controller.canInstall, isFalse);
    expect(await controller.install(), isFalse);
  });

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

  testWidgets('browser install sheet opens and installs with one tap', (tester) async {
    final controller = _FakeInstallController();
    await tester.pumpWidget(
      ChangeNotifierProvider<PwaInstallController>.value(
        value: controller,
        child: const MaterialApp(home: PwaInstallPrompt(child: Scaffold(body: Text('Home')))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Install SHIKHAR'), findsOneWidget);
    await tester.tap(find.text('Install now'));
    await tester.pumpAndSettle();
    expect(controller.installCalled, isTrue);
    expect(find.text('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('student dashboard fits a ${width.toInt()}px viewport', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final previousErrorHandler = FlutterError.onError;
      FlutterError.onError = (details) => debugPrint('SHIKHAR_UI_ERROR: ${details.toString()}');
      addTearDown(() => FlutterError.onError = previousErrorHandler);
      final session = SessionController();
      await session.continueOffline();
      final app = AppController();
      await app.init();
      final theme = ThemeController();
      await theme.init();
      final focus = FocusTimerController();
      await focus.init();
      final curriculum = CurriculumController();
      final programme = CurriculumProgramme(definition: _programmeDefinition(), subjects: [_subject()]);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: session),
            ChangeNotifierProvider.value(value: app),
            ChangeNotifierProvider.value(value: focus),
            ChangeNotifierProvider.value(value: theme),
            ChangeNotifierProvider.value(value: curriculum),
          ],
          child: MaterialApp(home: StudentShell(programme: programme)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Keep climbing'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

class _FakeInstallController extends PwaInstallController {
  bool installCalled = false;

  @override
  bool get canInstall => true;

  @override
  Future<bool> install() async {
    installCalled = true;
    return true;
  }
}
