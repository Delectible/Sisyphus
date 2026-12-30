import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'opening.dart';

/// Browser on a wide screen: a page keeps its phone shape, centred on its
/// own paper; the painted scenes reach out past it to fill the window
/// ([FullBleed]). A window much wider than tall (a phone on its side) gets
/// the whole width. On the phones it does nothing.
class PhoneWidth extends StatelessWidget {
  const PhoneWidth({super.key, this.first = false, required this.child});

  /// The page the website opens on: no paper until its scene is drawn, so
  /// the opening picture shows through.
  final bool first;

  final Widget child;
  static const max = 520.0;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;
    return LayoutBuilder(
      builder: (context, box) {
        final short = box.maxHeight < 600 && box.maxWidth > box.maxHeight;
        final w = short ? box.maxWidth : math.min(max, box.maxWidth);
        final mq = MediaQuery.of(context);
        return _Window(
          width: box.maxWidth,
          child: ValueListenableBuilder(
            valueListenable: Opening.done,
            builder: (context, done, child) => ColoredBox(
              color: first && !done ? const Color(0x00000000) : Theme.of(context).scaffoldBackgroundColor,
              child: child,
            ),
            child: Center(
              child: SizedBox(
                width: w,
                child: MediaQuery(
                  data: mq.copyWith(size: Size(w, mq.size.height)),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Window extends InheritedWidget {
  const _Window({required this.width, required super.child});
  final double width;

  @override
  bool updateShouldNotify(_Window old) => old.width != width;
}

/// Lays [builder]'s child out over the window's whole width, telling it how
/// far it reaches past the page on each side (0 on a phone).
class FullBleed extends StatelessWidget {
  const FullBleed({super.key, required this.builder});
  final Widget Function(BuildContext context, double past) builder;

  @override
  Widget build(BuildContext context) {
    final full = context.dependOnInheritedWidgetOfExactType<_Window>()?.width ?? 0;
    return LayoutBuilder(
      builder: (context, box) {
        if (full <= box.maxWidth) return builder(context, 0);
        return OverflowBox(
          minWidth: full,
          maxWidth: full,
          child: builder(context, (full - box.maxWidth) / 2),
        );
      },
    );
  }
}
