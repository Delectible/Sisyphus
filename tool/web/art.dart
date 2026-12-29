// Draws the pieces the browser gets ready made (Gpu.firstArt, laterArt) with
// the app's own programs, into web/art/:  sh tool/web/art.sh
// Run it again whenever shaders/stone_map, rock, hand or figure change, or
// Sisyphus's poses. For the website only: none of it goes into the app.
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sisyphus/scene/gpu.dart';
import 'package:sisyphus/scene/props.dart';
import 'package:sisyphus/scene/sky.dart';

void main() {
  test('ready-made art', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Gpu.load();
    expect(Gpu.ready, isTrue);
    final made = <String>{};
    Future<void> save(String key, double detail, Image Function() draw) async {
      Gpu.detail = detail;
      Gpu.refresh();
      final data = await draw().toByteData(format: ImageByteFormat.png);
      File('build/art/$key.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
      made.add(key);
    }

    await save('tone', 1, () => Gpu.stoneTone);
    await save('slope', 1, () => Gpu.stoneSlope);
    for (final s in [-1, 1]) {
      await save('hand$s', 0.8, () => Gpu.hand(s));
      await save('handshade$s', 0.8, () => Props.handShadow(s));
    }
    for (var i = 0; i < Gpu.rocks; i++) {
      await save('rock$i', 1, () => Gpu.rock(i));
    }
    for (final (m, night) in [('d', false), ('n', true)]) {
      final sky = Sky.home(night: night);
      // Home's are small on screen; the one who sits is not.
      for (var i = 0; i < Pose.strides; i++) {
        await save('fig-push$i--1-$m', 0.4, () => Gpu.figure(Pose.pushing(i), lightX: -1, sky: sky));
      }
      await save('fig-sit-1-$m', 1, () => Gpu.figure(Pose.sitting, lightX: 1, sky: sky));
    }
    expect(made, {...Gpu.firstArt, ...Gpu.laterArt});
  }, timeout: const Timeout(Duration(minutes: 5)));
}
