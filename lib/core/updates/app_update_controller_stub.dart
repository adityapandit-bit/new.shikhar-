import 'package:flutter/foundation.dart';

import 'app_update_info.dart';

class AppUpdateController extends ChangeNotifier {
  AppUpdateInfo? availableUpdate;
  bool isChecking = false;
  bool isDownloading = false;
  bool isInstalling = false;
  bool isReady = false;
  bool isDismissed = false;
  double downloadProgress = 0;
  String currentVersion = '';
  String? error;
  DateTime? lastCheckedAt;

  bool get isSupported => false;
  bool get canPrompt => false;

  Future<void> init() async {}

  Future<void> checkForUpdate({bool force = false}) async {}

  Future<bool> downloadAndInstall() async => false;

  void dismiss() {}

  void showAgain() {}
}
