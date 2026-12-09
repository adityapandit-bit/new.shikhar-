import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

@JS()
extension type BeforeInstallPromptEvent(JSObject _) implements JSObject {
  external JSPromise<JSAny?> prompt();
  external JSPromise<JSAny?> get userChoice;
}

class PwaInstallController extends ChangeNotifier {
  BeforeInstallPromptEvent? _deferredPrompt;
  bool _dismissed = false;
  bool _installed = false;
  bool _busy = false;
  late final JSFunction _beforeInstallCallback = _onBeforeInstallPrompt.toJS;
  late final JSFunction _appInstalledCallback = _onAppInstalled.toJS;

  bool get isSupported => true;
  bool get isAvailable => _deferredPrompt != null && !_installed;
  bool get canInstall => isAvailable && !_dismissed;
  bool get isInstalled => _installed;
  bool get isBusy => _busy;

  Future<void> init() async {
    _installed = web.window.matchMedia('(display-mode: standalone)').matches;
    web.window.addEventListener('beforeinstallprompt', _beforeInstallCallback);
    web.window.addEventListener('appinstalled', _appInstalledCallback);
    _captureSavedPrompt();
    notifyListeners();
  }

  void _captureSavedPrompt() {
    if (_deferredPrompt != null || _installed) return;
    final saved = web.window.getProperty<JSAny?>('shikharInstallPrompt'.toJS);
    if (saved != null) {
      _deferredPrompt = BeforeInstallPromptEvent(saved as JSObject);
    }
  }

  void _onBeforeInstallPrompt(web.Event event) {
    event.preventDefault();
    _deferredPrompt = BeforeInstallPromptEvent(event);
    _dismissed = false;
    notifyListeners();
  }

  void _onAppInstalled(web.Event event) {
    _deferredPrompt = null;
    _installed = true;
    _dismissed = false;
    notifyListeners();
  }

  void dismiss() {
    _dismissed = true;
    notifyListeners();
  }

  void showAgain() {
    _captureSavedPrompt();
    _dismissed = false;
    notifyListeners();
  }

  Future<bool> install() async {
    _captureSavedPrompt();
    final prompt = _deferredPrompt;
    if (prompt == null || _installed || _busy) return false;
    _busy = true;
    notifyListeners();
    try {
      await prompt.prompt().toDart;
      final choice = await prompt.userChoice.toDart;
      final accepted = choice != null && (choice as JSObject).getProperty<JSString>('outcome'.toJS).toDart == 'accepted';
      if (accepted) {
        _installed = true;
        _deferredPrompt = null;
      }
      return accepted;
    } catch (exception) {
      _deferredPrompt = null;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    web.window.removeEventListener('beforeinstallprompt', _beforeInstallCallback);
    web.window.removeEventListener('appinstalled', _appInstalledCallback);
    super.dispose();
  }
}
