import 'package:flutter/foundation.dart';

class PwaInstallController extends ChangeNotifier {
  bool get isSupported => false;
  bool get isAvailable => false;
  bool get canInstall => false;
  bool get isInstalled => false;
  bool get isBusy => false;

  Future<void> init() async {}

  void dismiss() {}

  void showAgain() {}

  Future<bool> install() async => false;

  @override
  void dispose() {
    super.dispose();
  }
}
