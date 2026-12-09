import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shikhar/core/focus/focus_timer_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('focus timer selects duration, starts, pauses and resets', () async {
    final timer = FocusTimerController();
    await timer.init();
    expect(timer.displayTime, '25:00');

    timer.selectDuration(50);
    expect(timer.displayTime, '50:00');
    expect(timer.selectedMinutes, 50);

    timer.start();
    expect(timer.isRunning, isTrue);
    timer.pause();
    expect(timer.isRunning, isFalse);
    expect(timer.remainingSeconds, lessThanOrEqualTo(50 * 60));

    timer.reset();
    expect(timer.displayTime, '50:00');
    timer.dispose();
  });

  test('focus timer restores the preferred session length', () async {
    SharedPreferences.setMockInitialValues({'shikhar_focus_duration': 50});
    final timer = FocusTimerController();
    await timer.init();
    expect(timer.selectedMinutes, 50);
    expect(timer.displayTime, '50:00');
    timer.dispose();
  });
}
