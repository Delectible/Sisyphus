import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sisyphus/scene/gpu.dart';
import 'package:sisyphus/scene/sky.dart';

void main() {
  test('the kept sky looks like the sky, and is drawn again 15 times a second', () async {
    const r = Rect.fromLTWH(0, 0, 120, 160);
    final sky = Sky.home(night: false);
    final keep = Moving();
    final before = Gpu.detail;
    addTearDown(() => Gpu.detail = before);
    Gpu.detail = 1;
    Gpu.dpr = 1;
    Future<List<int>> at(double t, Moving? keep) async {
      final rec = PictureRecorder();
      drawSky(
        Canvas(rec),
        r,
        sky,
        t,
        sunAt: const Offset(30, 90),
        sunR: 8,
        unit: 120,
        cloud: 0.6,
        keep: keep,
      );
      final img = await rec.endRecording().toImage(120, 160);
      return (await img.toByteData())!.buffer.asUint8List();
    }

    final live = await at(10, null), kept = await at(10, keep);
    var worst = 0;
    for (var i = 0; i < live.length; i++) {
      final d = (live[i] - kept[i]).abs();
      if (d > worst) worst = d;
    }
    expect(worst, lessThanOrEqualTo(2));
    expect(await at(10.03, keep), kept, reason: 'the same picture a moment later');
    expect(await at(12, keep), isNot(kept), reason: 'the clouds have moved');
  });
}
