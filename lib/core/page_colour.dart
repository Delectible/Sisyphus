import 'package:flutter/widgets.dart';

import 'browser.dart' as browser;

String? _last;

/// The colour at the screen's edges right now. On the web it goes to the
/// browser bar and, when the app is framed, to the page around it (a
/// `page-colour` message); on phones it does nothing. Only changes are
/// sent. Safe to call from build.
void setPageColour(Color c) {
  String two(double v) => (v * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
  final hex = '#${two(c.r)}${two(c.g)}${two(c.b)}';
  if (hex == _last) return;
  _last = hex;
  browser.pageColour(hex);
}

/// Lets a screen hear that the one above it was closed, so it can say its
/// colour again.
final routes = RouteObserver<ModalRoute<void>>();
