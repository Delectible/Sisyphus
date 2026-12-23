import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../core/laurels.dart';
import '../core/plan.dart';
import 'clock.dart';
import 'kit.dart';
import 'vase.dart';

/// The end of the session: first stars, the sea of cloud below, and
/// Sisyphus sitting against his stone on the summit of the mountain he
/// just climbed (its outline is the session).
class SummitPainter extends CustomPainter {
  SummitPainter(this.clock, {required this.dark, required this.base, this.skin = granite, this.plan})
    : super(repaint: clock);

  final SceneClock clock;
  final bool dark;
  final Skin skin;
  final Plan? plan;

  /// The page below: the painting ends in a band of it.
  final Color base;

  @override
  void paint(Canvas c, Size size) {
    final t = clock.t;
    final w = size.width, h = size.height;
    final sky = Sky.at(0.92, night: dark);
    c.clipRect(Offset.zero & size);
    // The sun going down (or the moon up) right behind him, so he stands
    // out black against it (terracotta against the moon at night).
    final summitX = w * 0.62, peakY = h * 0.5;
    final bw = math.min(w * 0.24, h * 0.42);
    paintSky(
      c,
      Offset.zero & size,
      sky,
      t,
      bodyAt: Offset((summitX - bw * 0.1) / w, (peakY - bw * 0.5) / h),
      bodyR: bw * 0.78,
      clear: [Rect.fromLTWH(0, 0, w, h * 0.3)],
    );

    // The sea of cloud: flat bands drifting slowly.
    final sea = h * 0.7;
    for (var k = 0; k < 3; k++) {
      final y = sea + k * h * 0.07;
      final col = mix(sky.low, sky.top, 0.25 + k * 0.25);
      final path = Path()..moveTo(-20, h);
      for (var i = 0; i <= 10; i++) {
        final x = -20 + (w + 40) * i / 10;
        final bump = math.sin(i * 1.7 + k * 2 + t * 0.12 * (k + 1)) * h * 0.012;
        path.lineTo(x, y + bump);
      }
      path
        ..lineTo(w + 20, h)
        ..close();
      c.drawPath(path, fill(col));
    }

    // The session's mountain, seen from its own top: the summit rises out
    // of the cloud, the climb falling away to the left.
    final pl = plan ?? Plan.standard;
    final prof = pl.profile(48, seed: 7);
    c.drawPath(
      planMountain(prof, footX: -w * 0.5, summitX: summitX, baseY: h * 1.05, peakY: peakY, backX: w * 1.15),
      fill(sky.figure),
    );
    inciseMountain(
      c,
      prof,
      footX: -w * 0.5,
      summitX: summitX,
      baseY: h * 1.05,
      peakY: peakY,
      color: fade(sky.low, 0.4),
    );
    // The top, flattened to sit on.
    c.drawPath(
      Path()
        ..moveTo(summitX - w * 0.22, peakY + h * 0.08)
        ..lineTo(summitX - w * 0.15, peakY)
        ..lineTo(summitX + w * 0.09, peakY)
        ..lineTo(summitX + w * 0.16, peakY + h * 0.08)
        ..close(),
      fill(sky.figure),
    );

    // Sisyphus, at rest against the stone.
    final box = Rect.fromLTWH(summitX - bw * 0.72, peakY - bw * 0.985, bw, bw);
    final u = box.width / 100;
    flatBoulder(
      c,
      box.topLeft + Offset(72 * u, 66 * u),
      32 * u,
      skin,
      light: const Offset(0.8, -0.4),
      outline: dark ? Vase.ink : Vase.ink,
    );
    final shapes = sitter(breathe: math.sin(t * 1.1));
    paintShapes(c, shapes, box, sky.figure, from: 1);

    // The floor of the card.
    final band = h * 0.06;
    c.drawRect(Rect.fromLTRB(0, h - band, w, h), fill(base));
    keyBand(c, Rect.fromLTWH(0, h - band, w, band * 0.7), fade(sky.figure, 0.5), unit: 2.6);
  }

  @override
  bool shouldRepaint(covariant SummitPainter old) => true;
}
