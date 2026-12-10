import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/curriculum/curriculum_controller.dart';
import 'core/data/app_controller.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/admin/admin_shell.dart';
import 'features/auth/access_status_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/onboarding_screen.dart';
import 'features/auth/reset_password_screen.dart';
import 'features/auth/session_controller.dart';
import 'features/shared/app_update_prompt.dart';
import 'features/shared/brand_mark.dart';
import 'features/shared/pwa_install_prompt.dart';
import 'features/students/student_shell.dart';
import 'features/teacher/teacher_shell.dart';

class ShikharApp extends StatelessWidget {
  const ShikharApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    return MaterialApp(
      title: 'SHIKHAR',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(theme),
      darkTheme: AppTheme.dark(theme),
      themeMode: theme.mode,
      home: const AppUpdatePrompt(child: PwaInstallPrompt(child: AuthGate())),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _syncedUserId;
  String? _loadingProgrammeId;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final curriculum = context.watch<CurriculumController>();

    if (session.isInitializing) {
      return const _BootScreen(message: 'Restoring your secure session…');
    }
    if (session.isRecoveringPassword) return const ResetPasswordScreen();
    if (session.profile == null) {
      _syncedUserId = null;
      return const LoginScreen();
    }

    final profile = session.profile!;
    if (_syncedUserId != profile.id) {
      _syncedUserId = profile.id;
      WidgetsBinding.instance.addPostFrameCallback((_) => _synchronize(profile));
    }

    if (profile.isAdmin) return const AdminShell();

    if (profile.isTeacher) {
      if (profile.programmeId == null) return const OnboardingScreen();
    } else if (!profile.canAccessClass || profile.programmeId == null) {
      return const AccessStatusScreen();
    }

    final profileProgramme = profile.programmeId;
    if (profileProgramme == null) return const AccessStatusScreen();

    final loadKey = '${profile.id}:$profileProgramme:${profile.assignedClassId ?? ''}';
    if ((curriculum.programme?.id != profileProgramme || curriculum.assignedClassId != profile.assignedClassId) && _loadingProgrammeId != loadKey) {
      _loadingProgrammeId = loadKey;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        curriculum.selectProgramme(profileProgramme, classId: profile.assignedClassId, userId: profile.id);
      });
    }

    if (curriculum.isLoading) {
      return const _BootScreen(message: 'Opening your approved class…');
    }
    if (curriculum.programme == null || curriculum.error != null) {
      return _BootScreen(
        message: curriculum.error ?? 'Could not open this programme.',
        onRetry: () => curriculum.selectProgramme(profileProgramme, classId: profile.assignedClassId, userId: profile.id),
      );
    }

    if (profile.isTeacher) return const TeacherShell();
    return StudentShell(programme: curriculum.programme!);
  }

  Future<void> _synchronize(UserProfile profile) async {
    final app = context.read<AppController>();
    final curriculum = context.read<CurriculumController>();
    await app.syncForUser(profile);
    if (curriculum.manifest == null) await curriculum.loadManifest();
  }
}

class _BootScreen extends StatelessWidget {
  const _BootScreen({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BrandMark(),
              const SizedBox(height: 34),
              if (onRetry == null)
                const CircularProgressIndicator()
              else
                Icon(Icons.cloud_off_outlined, size: 42, color: scheme.error),
              const SizedBox(height: 18),
              Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
              if (onRetry != null) ...[
                const SizedBox(height: 20),
                FilledButton(onPressed: onRetry, child: const Text('Try again')),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
