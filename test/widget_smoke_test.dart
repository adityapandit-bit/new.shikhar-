import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shikhar/core/curriculum/curriculum_controller.dart';
import 'package:shikhar/core/data/app_controller.dart';
import 'package:shikhar/core/theme/theme_controller.dart';
import 'package:shikhar/core/updates/app_update_controller.dart';
import 'package:shikhar/core/web/pwa_install_controller.dart';
import 'package:shikhar/features/auth/login_screen.dart';
import 'package:shikhar/features/auth/session_controller.dart';
import 'package:shikhar/features/shared/settings_screen.dart';

void main() {
  testWidgets('login screen exposes secure sign in without demo bypass', (tester) async {
    final session = SessionController();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Explore in demo mode'), findsNothing);
    expect(find.text('Sign in'), findsOneWidget);
    expect(session.isAuthenticated, isFalse);
  });

  testWidgets('settings screen exposes local data controls', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final session = SessionController();
    session.profile = const UserProfile(
      id: 'settings-user',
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
    final theme = ThemeController();
    await theme.init();
    final curriculum = CurriculumController();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: session),
          ChangeNotifierProvider.value(value: app),
          ChangeNotifierProvider.value(value: theme),
          ChangeNotifierProvider.value(value: curriculum),
          ChangeNotifierProvider.value(value: PwaInstallController()),
          ChangeNotifierProvider.value(value: AppUpdateController()),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Data & privacy'), 300);
    await tester.pumpAndSettle();
    expect(find.text('Data & privacy'), findsOneWidget);
    expect(find.text('Download backup JSON'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Erase all local data'), 300);
    await tester.pumpAndSettle();
    expect(find.text('Erase all local data'), findsOneWidget);
  });
}
