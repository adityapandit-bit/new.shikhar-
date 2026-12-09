import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FocusTimerController extends ChangeNotifier {
  FocusTimerController({this.onComplete});

  final Future<void> Function(int minutes)? onComplete;
  static const durations = [25, 50];

  int selectedMinutes = 25;
  int remainingSeconds = 25 * 60;
  int completedSessions = 0;
  bool isRunning = false;
  bool isCompleting = false;
  Timer? _ticker;
  DateTime? _endsAt;

  String get displayTime {
    final minutes = remainingSeconds ~/ 60;
    final seconds = remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  double get progress => 1 - (remainingSeconds / (selectedMinutes * 60));

  Future<void> init() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getInt('shikhar_focus_duration') ?? 25;
    selectedMinutes = durations.contains(saved) ? saved : 25;
    remainingSeconds = selectedMinutes * 60;
    completedSessions = preferences.getInt('shikhar_focus_completed') ?? 0;
    notifyListeners();
  }

  void selectDuration(int minutes) {
    if (!durations.contains(minutes) || isCompleting) return;
    _ticker?.cancel();
    isRunning = false;
    _endsAt = null;
    selectedMinutes = minutes;
    remainingSeconds = minutes * 60;
    SharedPreferences.getInstance().then((preferences) => preferences.setInt('shikhar_focus_duration', minutes));
    notifyListeners();
  }

  void start() {
    if (isRunning || isCompleting) return;
    if (remainingSeconds <= 0) remainingSeconds = selectedMinutes * 60;
    isRunning = true;
    _endsAt = DateTime.now().add(Duration(seconds: remainingSeconds));
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    HapticFeedback.selectionClick();
    notifyListeners();
  }

  void pause() {
    if (!isRunning) return;
    _tick();
    if (isRunning) {
      _ticker?.cancel();
      isRunning = false;
      _endsAt = null;
      notifyListeners();
    }
  }

  void toggle() => isRunning ? pause() : start();

  void reset() {
    _ticker?.cancel();
    _endsAt = null;
    isRunning = false;
    remainingSeconds = selectedMinutes * 60;
    notifyListeners();
  }

  void _tick() {
    final endsAt = _endsAt;
    if (endsAt == null) return;
    remainingSeconds = endsAt.difference(DateTime.now()).inSeconds;
    if (remainingSeconds <= 0) {
      remainingSeconds = 0;
      _ticker?.cancel();
      isRunning = false;
      _endsAt = null;
      unawaited(_complete());
      return;
    }
    notifyListeners();
  }

  Future<void> _complete() async {
    if (isCompleting) return;
    isCompleting = true;
    completedSessions++;
    notifyListeners();
    try {
      await onComplete?.call(selectedMinutes);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setInt('shikhar_focus_completed', completedSessions);
      await HapticFeedback.vibrate();
    } finally {
      isCompleting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
