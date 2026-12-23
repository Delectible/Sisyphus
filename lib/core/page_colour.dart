import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'browser.dart' as browser;

String? _last;

/// Bands of colour down the screen's sides (where each starts, 0..1 of the
/// height): on a wide browser window the painting carries on beside the
/// app instead of stopping at its edge.
final sides = ValueNotifier<List<(double, Color)>>(const []);

/// The colour at the screen's edges right now, and optionally the bands
/// down its sides. On the web the colour goes to the browser bar and, when
/// the app is framed, to the page around it (a `page-colour` message); on
/// phones it does nothing. Only changes are sent. Safe to call from build.
void setPageColour(Color c, {List<(double, Color)>? bands}) {
  String two(double v) => (v * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  final hex = '#${two(c.r)}${two(c.g)}${two(c.b)}';
  final next = bands ?? [(0.0, c)];
  if (!listEquals(next, sides.value)) {
    SchedulerBinding.instance.addPostFrameCallback((_) => sides.value = next);
    SchedulerBinding.instance.ensureVisualUpdate();
  }
  if (hex == _last) return;
  _last = hex;
  browser.pageColour(hex);
}

/// Lets a screen hear that the one above it was closed, so it can say its
/// colour again.
final routes = RouteObserver<ModalRoute<void>>();
