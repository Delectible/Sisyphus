import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sisyphus/core/settings.dart';
import 'package:sisyphus/scene/clock.dart';

void main() {
  tearDown(() => SceneClock.cap.value = 120);

  /// Steps a scene takes in a second on a 120 Hz screen.
  Future<int> steps(WidgetTester tester, int fps) async {
    final clock = SceneClock(fps: fps);
    var n = 0;
    clock.addListener(() => n++);
    clock.start();
    for (var i = 0; i < 1200; i++) {
      await tester.pump(Duration(microseconds: i % 3 == 2 ? 8334 : 8333));
    }
    clock.dispose();
    return (n / 10).round();
  }

  testWidgets('scenes run at the chosen rate on a 120 Hz screen', (tester) async {
    expect(await steps(tester, 120), closeTo(120, 1));
    expect(await steps(tester, 60), closeTo(60, 1));
    expect(await steps(tester, 30), closeTo(30, 1));
    SceneClock.cap.value = 60;
    expect(await steps(tester, 120), closeTo(60, 1));
  });

  testWidgets('a device too slow for 120 gets an even 60, then 30', (tester) async {
    final clock = SceneClock()..start();
    List<int> second(int us) => List.filled(90, us);
    SceneClock.judge(second(9000));
    expect(SceneClock.cap.value, 120, reason: 'one slow second is not enough');
    SceneClock.judge(second(4000));
    SceneClock.judge(second(9000));
    expect(SceneClock.cap.value, 120);
    SceneClock.judge(second(9000));
    expect(SceneClock.cap.value, 60);
    SceneClock.judge(second(9000));
    expect(SceneClock.cap.value, 60);
    SceneClock.judge(second(15000));
    expect(SceneClock.cap.value, 30);
    clock
      ..fps = 60
      ..fps = 120;
    expect(SceneClock.cap.value, 120, reason: 'choosing 120 again tries again');
    clock.dispose();
  });

  testWidgets('a browser that gets its frames late slows down to what it holds', (tester) async {
    final clock = SceneClock()..start();
    void second(int us) {
      for (var i = 0; i < 30; i++) {
        SceneClock.pace(us);
      }
    }

    second(8300);
    second(8300);
    expect(SceneClock.cap.value, 120);
    second(16700);
    second(16700);
    expect(SceneClock.cap.value, 60);
    second(16700);
    second(16700);
    expect(SceneClock.cap.value, 60, reason: 'holds 60');
    second(33000);
    second(33000);
    expect(SceneClock.cap.value, 30);
    second(250000);
    second(250000);
    second(250000);
    second(250000);
    expect(SceneClock.cap.value, 15);
    clock.dispose();
  });

  test('120 is standard; an old 60 becomes 120, an old 30 stays', () async {
    Future<int> rate(Map<String, Object> saved) async {
      SharedPreferences.setMockInitialValues(saved);
      return Settings(await SharedPreferences.getInstance()).fps;
    }

    expect(await rate({}), 120);
    expect(await rate({'fps': 60}), 120);
    expect(await rate({'fps': 30}), 30);
    expect(await rate({'fps': 30, 'rate': 60}), 60);
  });
}
