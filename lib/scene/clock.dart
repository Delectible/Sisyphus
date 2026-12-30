import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Drives the scenes at the Settings frame rate (120, 60 or 30; no more than
/// the screen has), and only while running: the painters read [t] (seconds). A timer sets the
/// pace; each step then lands on the start of a screen frame, so movement
/// is even.
class SceneClock extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  SceneClock({int fps = 120}) : _fps = fps;

  int _fps;

  /// Measuring builds (tool/web/load.cjs, --dart-define=BENCH=true): time
  /// goes on by one step a frame, however long the frame took, so a slow
  /// machine shows what a second costs at the full rate.
  static const bench = bool.fromEnvironment('BENCH');
  double _bench = 0;

  /// Frames per second while moving. Still mode redraws once a second.
  int get fps => _fps;
  set fps(int v) {
    if (v == _fps) return;
    // A higher one was chosen: give this device another go at it.
    if (v > _fps) cap.value = 120;
    _fps = v;
    if (_running) _arm();
  }

  /// The most this device can paint in time: an even 60 (or 30) looks better
  /// than a stuttering 120.
  static final cap = ValueNotifier<int>(120);

  /// What the running scene asks for.
  static int _asked = 0;
  static final _paint = <int>[];
  static int _late = 0;

  /// Watches how long frames take to paint. (A browser can't tell how long
  /// the graphics chip took: there [pace] goes by how often frames come.)
  static void watch() {
    if (kIsWeb) return;
    SchedulerBinding.instance.addTimingsCallback(
      (frames) => judge([for (final f in frames) f.rasterDuration.inMicroseconds]),
    );
  }

  static final _steps = <int>[];

  /// Takes the time between two steps (microseconds). When they keep coming
  /// late, the scene goes down to a rate this browser can hold: 60, 30, 15.
  @visibleForTesting
  static void pace(int us) {
    // (Away in another tab, or a page opening: says nothing.)
    if (us > 1500000 || cap.value == 15 || bench || _behind) return;
    _steps.add(us);
    if (_steps.length < 30 && _steps.fold(0, (a, b) => a + b) < 2000000) return;
    _steps.sort();
    final middle = _steps[_steps.length ~/ 2];
    _steps.clear();
    final now = math.min(_asked, cap.value);
    _late = middle > 1400000 ~/ now ? _late + 1 : 0;
    if (_late < 2) return;
    _late = 0;
    cap.value = middle > 50000 ? 15 : (middle > 24000 || now <= 60 ? 30 : 60);
    if (now <= 30) cap.value = 15;
  }

  /// Takes painting times (microseconds), and lowers [cap] when they are too
  /// long for the rate.
  @visibleForTesting
  static void judge(List<int> times) {
    if (cap.value == 30) return;
    _paint.addAll(times);
    if (_paint.length < 90) return;
    // The middle one: a page opening or art being made ready doesn't count.
    _paint.sort();
    final middle = _paint[_paint.length ~/ 2];
    _paint.clear();
    if (middle > 14000) {
      cap.value = 30;
    } else if (cap.value == 120 && _asked > 60) {
      // Twice running: one bad second (just opened) isn't the device's pace.
      _late = middle > 7500 ? _late + 1 : 0;
      if (_late >= 2) cap.value = 60;
    }
    if (cap.value != 120) _late = 0;
  }

  final _watch = Stopwatch();
  double _offset = 0;
  Timer? _timer;
  int _last = 0;
  int? _frame;
  bool _still = false;
  bool _running = false;

  double get t => bench ? _bench : _offset + _watch.elapsedMicroseconds / 1e6;

  /// Tests and previews: a fixed time.
  set t(double v) {
    _offset = v - _watch.elapsedMicroseconds / 1e6;
    notifyListeners();
  }

  bool get still => _still;
  set still(bool v) {
    if (v == _still) return;
    _still = v;
    if (_running) _arm();
  }

  void start() {
    if (_running) return;
    _running = true;
    _all.add(this);
    _watch.start();
    _last = 0;
    _arm();
  }

  void stop() {
    _running = false;
    _all.remove(this);
    _watch.stop();
    _drop();
  }

  void _drop() {
    _timer?.cancel();
    _timer = null;
    if (_frame case final id?) SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    _frame = null;
  }

  /// Little moves here (home, the valley, a pause): half the rate will do
  /// in a browser, where every frame draws the whole window.
  bool _calm = false;
  set calm(bool v) {
    if (v == _calm) return;
    _calm = v;
    if (_running) _arm();
  }

  /// A browser's scenes ease off when nobody is at them: half the rate once
  /// the page hasn't been touched for a minute, 20 with another window in
  /// front. (A pointer moving over the page counts as being at it.)
  static final _all = <SceneClock>{};
  static bool _behind = false, _left = false;
  static Timer? _leave;

  static void behind(bool v) {
    if (!kIsWeb || v == _behind) return;
    _behind = v;
    _again();
    if (!v) touched();
  }

  static void touched() {
    if (!kIsWeb) return;
    _leave?.cancel();
    _leave = Timer(const Duration(minutes: 1), () {
      _left = true;
      _again();
    });
    if (!_left && !_behind) return;
    _left = _behind = false;
    _again();
  }

  static void _again() {
    for (final c in _all) {
      c
        .._last = 0
        .._arm();
    }
  }

  int get _rate {
    final r = math.min(fps, cap.value);
    if (!kIsWeb) return r;
    if (_behind) return math.min(r, 20);
    return _calm || _left ? math.max(math.min(r, 30), r ~/ 2) : r;
  }

  void _arm() {
    _drop();
    // A little early: the next screen frame after it is the one wanted.
    if (!_still) _asked = _rate;
    final us = _still ? 1000000 : 1000000 ~/ _rate - 5000;
    final from = _watch.elapsedMicroseconds;
    _timer = Timer(Duration(microseconds: us), () {
      // In a browser drawing may share its one thread with everything else.
      // Held up this long, leave it a while for taps before the next frame.
      final held = _watch.elapsedMicroseconds - from - us;
      if (kIsWeb && held > 20000 && !bench) {
        _timer = Timer(Duration(microseconds: math.min(held ~/ 2, 250000)), _next);
      } else {
        _next();
      }
    });
  }

  void _next() {
    _frame = SchedulerBinding.instance.scheduleFrameCallback((_) {
      _frame = null;
      if (bench) _bench += 1 / _rate;
      if (kIsWeb && !_still) {
        final now = _watch.elapsedMicroseconds;
        if (_last > 0) pace(now - _last);
        _last = now;
      }
      notifyListeners();
      if (_running) _arm();
    });
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
