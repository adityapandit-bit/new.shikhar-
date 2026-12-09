import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/curriculum/curriculum_controller.dart';
import 'core/data/app_controller.dart';
import 'core/theme/theme_controller.dart';
import 'features/auth/session_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeController = ThemeController();
  await themeController.init();

  final sessionController = SessionController();
  await sessionController.init();

  final appController = AppController();
  await appController.init();
  if (sessionController.profile?.programmeId != null) {
    await appController.selectProgramme(sessionController.profile!.programmeId!);
  }

  final curriculumController = CurriculumController();
  await curriculumController.loadManifest();
  final programmeId = sessionController.profile?.programmeId;
  if (programmeId != null) {
    await curriculumController.selectProgramme(programmeId);
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeController),
        ChangeNotifierProvider.value(value: sessionController),
        ChangeNotifierProvider.value(value: appController),
        ChangeNotifierProvider.value(value: curriculumController),
      ],
      child: const ShikharApp(),
    ),
  );
}
