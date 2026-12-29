// Draws the web page's first picture with the app's own scene code, in the
// layers home paints it in, by day and by night, into web/first/:
//   sh tool/web/first.sh          (this, then WebP, then first_frame.dart)
// Run it again whenever home, its sky or Sisyphus change. For the website's
// opening only: none of it goes into the app (keep it out of pubspec).
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sisyphus/core/laurels.dart';
import 'package:sisyphus/core/plan.dart';
import 'package:sisyphus/scene/gpu.dart';
import 'package:sisyphus/scene/home.dart';
import 'package:sisyphus/scene/sky.dart';

Rect _box((double, double, double, double) b) => Rect.fromLTWH(b.$1, b.$2, b.$3, b.$4);

Future<void> _save(String name, double w, double h, double px, void Function(Canvas c) paint) async {
  final rec = PictureRecorder();
  paint(Canvas(rec)..scale(px));
  final img = await rec.endRecording().toImage((w * px).round(), (h * px).round());
  final data = await img.toByteData(format: ImageByteFormat.png);
  File('build/first/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  for (final night in [false, true]) {
    final m = night ? 'night' : 'day';
    test('first picture, $m', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      Gpu.detail = 1;
      await Gpu.load();
      expect(Gpu.ready, isTrue);
      final sky = Sky.home(night: night);
      Future<void> layer(
        String name,
        (double, double, double, double) box,
        double px,
        void Function(HomeScene s, Canvas c) paint,
      ) {
        final r = _box(box);
        // The ready-made parts are kept at the same sharpness.
        Gpu.dpr = 1;
        return _save('$m-$name', r.width, r.height, px, (c) {
          c
            ..clipRect(Offset.zero & r.size)
            ..translate(-r.left, -r.top);
          paint(HomeScene(sky, 0, r, scale: px), c);
        });
      }

      void land(HomeScene s, Canvas c) =>
          s.drawLand(c, profile: Plan.standard.profile(HomeLayout.samples), plan: Plan.standard);
      await layer('sky', HomeLayout.skyBox, 1.7, (s, c) => s.drawAir(c, live: false));
      await layer('sky-wide', HomeLayout.skyWide, 1.25, (s, c) => s.drawAir(c, live: false));
      await layer('land', HomeLayout.landBox, 2.4, land);
      await layer('land-wide', HomeLayout.landWide, 1.6, land);
      await layer('shadow', HomeLayout.shadowBox, 1, (s, c) => s.drawShadows(c));
      await layer('stone', HomeLayout.stoneBox, 3, (s, c) => s.drawBoulder(c, skins.first));
      const f = HomeLayout.figureBox;
      final poses = [Pose.waiting, Pose.catching, for (var i = 0; i < Pose.strides; i++) Pose.pushing(i)];
      await layer('figure', (f.$1, f.$2, f.$3 * poses.length, f.$4), 3, (s, c) {
        for (final (i, p) in poses.indexed) {
          c
            ..save()
            ..clipRect(Rect.fromLTWH(f.$1 + i * f.$3, f.$2, f.$3, f.$4))
            ..translate(i * f.$3, 0);
          s.drawMan(c, p);
          c.restore();
        }
      });
    }, timeout: const Timeout(Duration(minutes: 5)));
  }
}
