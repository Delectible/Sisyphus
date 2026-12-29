import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Tells Android how fast to run the screen (MainActivity.kt). It starts at
/// the full rate; iPhones and browsers pick theirs from what is drawn.
abstract final class ScreenRate {
  static const _channel = MethodChannel('sisyphus/display');
  static bool _fast = true;

  static void ask({required bool fast}) {
    if (fast == _fast) return;
    _fast = fast;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    unawaited(_channel.invokeMethod<void>('fast', fast).catchError((Object _) {}));
  }
}
