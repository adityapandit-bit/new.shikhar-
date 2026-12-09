import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shikhar/features/auth/login_screen.dart';
import 'package:shikhar/features/auth/session_controller.dart';

void main() {
  testWidgets('login screen exposes local sign in and demo mode', (tester) async {
    final session = SessionController();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: session,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Explore in demo mode'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);

    await tester.ensureVisible(find.text('Explore in demo mode'));
    await tester.tap(find.text('Explore in demo mode'));
    await tester.pumpAndSettle();
    expect(session.isAuthenticated, isTrue);
    expect(session.profile?.role, UserRole.student);
  });
}
