import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'browser.dart' as browser;

/// The web page opens on a picture of home (web/index.html, FIRST-FRAME),
/// made of the scene's own layers. The app holds its scene still and its
/// words back until that scene has really been drawn; then the picture goes
/// and home comes to life. On the phones there's nothing to wait for.
abstract final class Opening {
  /// The app's own scene is on screen.
  static final done = ValueNotifier<bool>(!kIsWeb);

  /// The first scene is the one in the picture (else it fades across).
  static bool same = false;

  static Timer? _nudge;

  static void watch() {
    if (done.value) return;
    SchedulerBinding.instance.addTimingsCallback(_drawn);
    // A browser hears how a frame went only as a later one comes by, and a
    // still scene asks for none.
    _nudge = Timer.periodic(
      const Duration(milliseconds: 120),
      (_) => SchedulerBinding.instance.scheduleFrame(),
    );
  }

  static void _drawn(List<FrameTiming> _) {
    SchedulerBinding.instance.removeTimingsCallback(_drawn);
    // The scene keeps still (and keeps being shown) under the picture until
    // the page has faded that out.
    browser.sceneDrawn(same: same, over: _over);
    Timer(const Duration(seconds: 3), _over);
  }

  static void _over() {
    _nudge?.cancel();
    done.value = true;
  }
}
