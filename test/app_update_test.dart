import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shikhar/core/updates/app_update_controller.dart';
import 'package:shikhar/core/updates/app_update_info.dart';
import 'package:shikhar/features/shared/app_update_prompt.dart';

void main() {
  test('semantic versions compare correctly', () {
    expect(isNewerVersion('v1.3.0', '1.2.9'), isTrue);
    expect(isNewerVersion('1.3.0', '1.3.0'), isFalse);
    expect(isNewerVersion('1.2.9', '1.3.0'), isFalse);
    expect(isNewerVersion('2.0.0', '1.99.99'), isTrue);
    expect(versionFromReleaseTag('v1.4.1'), '1.4.1');
    expect(apkDownloadUrlForTag('v1.4.1'), endsWith('/releases/download/v1.4.1/app-release.apk'));
  });

  test('non-Android builds do not check for APK updates', () async {
    final controller = AppUpdateController();
    await controller.init();
    expect(controller.isSupported, isFalse);
    expect(controller.canPrompt, isFalse);
  });

  testWidgets('update pop-up downloads and installs without leaving the app', (tester) async {
    final controller = _FakeUpdateController();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppUpdateController>.value(
        value: controller,
        child: const MaterialApp(home: AppUpdatePrompt(child: Scaffold(body: Text('Home')))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('SHIKHAR 1.3.0 is ready'), findsOneWidget);
    await tester.tap(find.text('Download & install'));
    await tester.pumpAndSettle();
    expect(controller.installCalled, isTrue);
    expect(find.text('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeUpdateController extends AppUpdateController {
  _FakeUpdateController() {
    availableUpdate = const AppUpdateInfo(
      version: '1.3.0',
      downloadUrl: 'https://example.com/app-release.apk',
      releaseNotes: 'Automatic updates are here.',
    );
  }

  bool installCalled = false;

  @override
  bool get canPrompt => true;

  @override
  Future<bool> downloadAndInstall() async {
    installCalled = true;
    return true;
  }
}
