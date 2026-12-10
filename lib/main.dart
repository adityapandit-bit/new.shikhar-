import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/config/supabase_config.dart';
import 'core/curriculum/curriculum_controller.dart';
import 'core/data/app_controller.dart';
import 'core/focus/focus_timer_controller.dart';
import 'core/theme/theme_controller.dart';
import 'core/updates/app_update_controller.dart';
import 'core/supabase/supabase_repository.dart';
import 'core/web/pwa_install_controller.dart';
import 'features/auth/session_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
    authOptions: const FlutterAuthClientOptions(detectSessionInUri: true),
  );
  final themeController = ThemeController();
  await themeController.init();

  final sessionController = SessionController();
  await sessionController.init();

  final supabaseRepository = SupabaseRepository();
  final appController = AppController(supabaseRepository: supabaseRepository);
  await appController.init();
  if (sessionController.profile?.programmeId != null) {
    await appController.selectProgramme(sessionController.profile!.programmeId!);
  }

  final focusTimerController = FocusTimerController(onComplete: appController.addFocusSession);
  await focusTimerController.init();

  final pwaInstallController = PwaInstallController();
  await pwaInstallController.init();

  final appUpdateController = AppUpdateController();
  await appUpdateController.init();

  final curriculumController = CurriculumController(supabaseRepository: supabaseRepository);
  await curriculumController.loadManifest();
  final profile = sessionController.profile;
  final programmeId = profile?.programmeId;
  if (profile != null && programmeId != null && profile.assignedClassId != null && profile.canAccessClass) {
    await curriculumController.selectProgramme(programmeId, userId: profile.id, classId: profile.assignedClassId!);
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeController),
        ChangeNotifierProvider.value(value: sessionController),
        ChangeNotifierProvider.value(value: appController),
        ChangeNotifierProvider.value(value: focusTimerController),
        ChangeNotifierProvider.value(value: curriculumController),
        ChangeNotifierProvider.value(value: pwaInstallController),
        ChangeNotifierProvider.value(value: appUpdateController),
      ],
      child: const ShikharApp(),
    ),
  );
}
