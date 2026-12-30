import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import 'browser.dart' as browser;

/// The web page opens on a picture of home (web/index.html, FIRST-FRAME),
/// made of the scene's own layers. The app comes over it in two steps: the
/// words and buttons at once, on nothing, so the picture shows behind them;
/// then the scene itself ([scene], [drawn]), still, melting in over its
/// picture. Then home comes to life ([done]). On the phones there's nothing to wait for.
abstract final class Opening {
  /// The scene's programs and pieces are here: it's drawn.
  static final scene = ValueNotifier<bool>(!kIsWeb);

  /// The scene has been drawn (next to unseen): it melts in over its picture.
  /// The two are the same, but not to the pixel: swapped at once, the rock,
  /// the grass and Sisyphus shimmer.
  static final drawn = ValueNotifier<bool>(!kIsWeb);

  /// The app's own scene is on screen.
  static final done = ValueNotifier<bool>(!kIsWeb);

  /// The first scene is the one in the picture (else the app waits unseen
  /// for its scene, and fades across).
  static bool same = false;

  static Timer? _nudge;
  static int _left = 0;
  static final _wordsUp = Completer<void>();

  static void watch() {
    if (done.value) return;
    SchedulerBinding.instance.addTimingsCallback(_words);
    // A browser hears how a frame went only as a later one comes by, and a
    // still scene asks for none.
    _nudge = Timer.periodic(
      const Duration(milliseconds: 50),
      (_) => SchedulerBinding.instance.scheduleFrame(),
    );
  }

  static void _words(List<FrameTiming> _) {
    SchedulerBinding.instance.removeTimingsCallback(_words);
    if (same) browser.wordsDrawn();
    _wordsUp.complete();
  }

  /// Everything the scene needs has come.
  static Future<void> ready() async {
    // (After the words: the scene's first frame is by far the longest, and
    // they'd wait behind it.)
    if (!done.value) await _wordsUp.future.timeout(const Duration(seconds: 1), onTimeout: () {});
    if (scene.value) return;
    scene.value = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      // (Two frames from before may still be on their way.)
      _left = 3;
      SchedulerBinding.instance.addTimingsCallback(_drawn);
    });
    SchedulerBinding.instance.scheduleFrame();
  }

  static void _drawn(List<FrameTiming> frames) {
    if ((_left -= frames.length) > 0) return;
    SchedulerBinding.instance.removeTimingsCallback(_drawn);
    browser.sceneDrawn(same: same, over: _over);
    Timer(const Duration(seconds: 3), _over);
  }

  static void _over() {
    if (drawn.value) return;
    _nudge?.cancel();
    drawn.value = true;
    // (Home finishes once it has melted in; whatever happens, it's done.)
    Timer(const Duration(seconds: 2), finish);
  }

  static void finish() => done.value = true;
}
