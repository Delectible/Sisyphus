import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sisyphus/scene/ascent.dart';

void main() {
  test('the climb is framed for any screen: nothing hides the mountain', () {
    const sizes = [
      Size(320, 568), Size(412, 915), Size(768, 1024), Size(1000, 1000), Size(844, 390), //
      Size(1024, 768), Size(1440, 800), Size(1920, 1080), Size(2560, 1080), Size(3440, 1440),
    ];
    for (final s in sizes) {
      final site = AscentPainter.siteFor(s);
      final (at, r) = AscentPainter.boulderAt(s);
      expect(site.backX, lessThanOrEqualTo(s.width), reason: '$s: all of it in view');
      // A mountain's shape, not a long low hill.
      final shape = (site.backX - site.footX) / site.height;
      expect(shape, inInclusiveRange(1.1, 2.8), reason: '$s');
      // The stone stays out of its way.
      expect(at.dy - r, greaterThan(site.baseY - site.height * 0.45), reason: '$s: the stone is low enough');
      expect(at.dy + r, lessThan(s.height * 0.9), reason: '$s');
      if (AscentPainter.wideness(s) == 1) {
        expect(site.summitX, greaterThan(at.dx + r * 0.9), reason: '$s: the peak stands clear of it');
      }
    }
  });

  test('an upright phone keeps the view it had', () {
    const s = Size(412, 915);
    final site = AscentPainter.siteFor(s);
    expect(AscentPainter.wideness(s), 0);
    expect(site.footX, closeTo(41.2, 5));
    expect(site.backX, closeTo(391.4, 0.1));
    expect(AscentPainter.boulderAt(s).$2, closeTo(177.2, 0.1));
  });
}
