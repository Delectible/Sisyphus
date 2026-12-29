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

  /// Watches how long frames take to paint.
  static void watch() => SchedulerBinding.instance.addTimingsCallback(
    (frames) => judge([for (final f in frames) f.rasterDuration.inMicroseconds]),
  );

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
  int? _frame;
  bool _still = false;
  bool _running = false;

  double get t => _offset + _watch.elapsedMicroseconds / 1e6;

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
    _watch.start();
    _arm();
  }

  void stop() {
    _running = false;
    _watch.stop();
    _drop();
  }

  void _drop() {
    _timer?.cancel();
    _timer = null;
    if (_frame case final id?) SchedulerBinding.instance.cancelFrameCallbackWithId(id);
    _frame = null;
  }

  void _arm() {
    _drop();
    // A little early: the next screen frame after it is the one wanted.
    if (!_still) _asked = fps;
    final us = _still ? 1000000 : 1000000 ~/ math.min(fps, cap.value) - 5000;
    _timer = Timer(Duration(microseconds: us), () {
      _frame = SchedulerBinding.instance.scheduleFrameCallback((_) {
        _frame = null;
        notifyListeners();
        if (_running) _arm();
      });
    });
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
