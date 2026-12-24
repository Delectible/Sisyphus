import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Drives the scenes at a modest frame rate (not the display's 60-120 Hz),
/// and only while running: the painters read [t] (seconds). A timer sets the
/// pace; each step then lands on the start of a screen frame, so movement
/// is even.
class SceneClock extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  SceneClock({int fps = 60}) : _fps = fps;

  int _fps;

  /// Frames per second while moving. Still mode redraws once a second.
  int get fps => _fps;
  set fps(int v) {
    if (v == _fps) return;
    _fps = v;
    if (_running) _arm();
  }

  /// Goes true when this device can't paint a scene in a 60th of a second:
  /// an even 30 looks better than a stuttering 60.
  static bool slow = false;
  static final _paint = <int>[];

  /// Watches how long frames take to paint, until it has decided.
  static void watch() => SchedulerBinding.instance.addTimingsCallback(_timed);

  static void _timed(List<FrameTiming> frames) {
    for (final f in frames) {
      _paint.add(f.rasterDuration.inMicroseconds);
    }
    if (_paint.length < 90) return;
    // The middle one: a page opening or art being made ready doesn't count.
    _paint.sort();
    slow = _paint[_paint.length ~/ 2] > 14000;
    _paint.clear();
    if (slow) SchedulerBinding.instance.removeTimingsCallback(_timed);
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
    final us = _still ? 1000000 : 1000000 ~/ (slow && fps > 30 ? 30 : fps) - 5000;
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
