import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/rendering.dart' show CustomPainter;

import '../core/laurels.dart';
import '../core/plan.dart';
import 'clock.dart';
import 'gpu.dart';
import 'kit.dart';
import 'mountain.dart';
import 'props.dart';
import 'sky.dart';

/// The end of the session: the sun going down (or the moon up) over a sea
/// of cloud, first stars, and Sisyphus sitting against his stone on top of
/// the mountain he just climbed.
class SummitPainter extends CustomPainter {
  SummitPainter(this.clock, {required this.dark, required this.base, this.skin = granite, this.plan})
    : super(repaint: clock);

  final SceneClock clock;
  final bool dark;
  final Skin skin;
  final Plan? plan;

  /// The page below: the painting fades into it.
  final Color base;

  static final _still = Still();
  static Sky sky({required bool night}) => Sky.at(0.92, night: night);

  static final _air = Moving();

  @override
  void paint(Canvas c, Size size) {
    final t = clock.t;
    final w = size.width, h = size.height;
    final s = sky(night: dark);
    c.clipRect(Offset.zero & size);
    final un = math.min(w, h * 1.05);
    final sea = h * 0.60;
    // (Over the words below, at any width.)
    final mid = w * 0.5 - un * 0.10;
    final top = Offset(mid, h * 0.735);
    final k = un * 0.262;
    final sun = Offset(mid + k * 1.28, sea - h * (dark ? 0.145 : 0.040));

    drawSky(
      c,
      Rect.fromLTWH(0, 0, w, sea + 8),
      s,
      t,
      sunAt: sun,
      sunR: un * (dark ? 0.052 : 0.072),
      unit: un,
      keep: _air,
      cloud: 0.48,
      clear: [Rect.fromLTWH(w * 0.14, h * 0.05, w * 0.72, h * 0.24)],
    );
    // Peaks standing out of the cloud, and the cloud itself.
    drawRanges(c, w, sea + h * 0.05, h * 0.15, s, seed: 9, lightX: 0.6, unit: math.min(w, h * 1.2));
    if (Gpu.ready) {
      final sh = Gpu.shader('cloudsea');
      Uniforms(sh)
        ..size(size)
        ..f(sea)
        ..f(t)
        ..f(un * 0.80)
        ..at(sun)
        ..v3(s.sun.r * (dark ? 0.34 : 0.92), s.sun.g * (dark ? 0.38 : 0.92), s.sun.b * (dark ? 0.52 : 0.92))
        ..colour(s.top)
        ..colour(mix(s.haze, s.sun, dark ? 0.06 : 0.22))
        ..colour(mix(s.top, s.mid, 0.72))
        ..noise();
      fillArea(c, Rect.fromLTRB(0, sea, w, h), sh);
    } else {
      c.drawRect(
        Rect.fromLTRB(0, sea, w, h),
        Paint()..shader = Gradient.linear(Offset(0, sea), Offset(0, h), [s.haze, mix(s.top, s.mid, 0.6)]),
      );
    }
    drawMist(c, Rect.fromLTRB(0, sea - h * 0.02, w, sea + h * 0.05), t, mix(s.haze, s.sun, 0.3), alpha: 0.45);
    drawBirds(
      c,
      Rect.fromLTRB(w * 0.55, h * 0.34, w * 1.0, h * 0.52),
      t,
      fade(s.figure, 0.85),
      count: 5,
      size: un * 0.016,
    );

    // The summit he climbed: rock, a dusting of snow, the last of the path.
    _still.draw(c, Rect.fromLTRB(0, h * 0.60, w, h), (dark, skin.id, w, h), (c) {
      double at(double x) {
        final d = (x - top.dx) / un;
        final a = d.abs();
        final fall = a < 0.36 ? 0.035 * a : 0.0126 + (a - 0.36) * (d < 0 ? 0.62 : 0.80);
        return top.dy + un * fall;
      }

      final p = Path()..moveTo(-10, h + 4);
      for (var i = 0; i <= 90; i++) {
        final x = -10 + (w + 20) * i / 90;
        final a = ((x - top.dx) / un).abs();
        p.lineTo(x, at(x) + (hash(i * 3) - 0.5) * un * (a < 0.34 ? 0.006 : 0.030));
      }
      p
        ..lineTo(w + 10, h + 4)
        ..close();
      final sh = Gpu.ready ? Gpu.shader('mountain', 4) : null;
      if (sh != null) {
        Uniforms(sh)
          ..at(Offset(top.dx, top.dy - un * 0.10))
          ..f(top.dy + un * 1.15)
          ..f(0)
          ..f(w)
          ..v3(0.62, -0.62, 0.48)
          ..colour(const Color(0xFF9A8474))
          ..light(s.sunLight)
          ..light(s.airLight)
          ..colour(s.haze)
          ..f(0.02)
          ..f(0.22)
          ..f(0)
          ..f(2.3)
          ..colour(const Color(0xFF75864C))
          ..noise();
      }
      c.drawPath(p, sh == null ? fill(litBy(s, const Color(0xFF6B5C52))) : (Paint()..shader = sh));
      // The lit edge of the rock against the cloud.
      c
        ..save()
        ..clipPath(p)
        ..drawPath(p, stroke(fade(s.sun, dark ? 0.35 : 0.60), 2.2))
        ..restore();
      for (final (dx, r, i) in const [
        (-0.44, 0.052, 1),
        (-0.36, 0.030, 4),
        (0.33, 0.034, 2),
        (0.41, 0.060, 0),
        (0.50, 0.040, 5),
        (-0.54, 0.070, 3), //
      ]) {
        final x = top.dx + dx * un;
        Gpu.sprite(
          c,
          Gpu.ready ? Gpu.rock(i) : Gpu.blank,
          Rect.fromCenter(
            center: Offset(x, at(x) - r * un * 0.30),
            width: r * un * 2.9,
            height: r * un * 2.7,
          ),
          tint: s.tint,
          flip: dx > 0,
        );
      }
      drawShadow(c, top + Offset(-k * 0.55, k * 0.05), k * 3.1, k * 0.42, 0.60);
    });

    // A cairn with a pennant, left by those who came before.
    final pole = Offset(top.dx + un * 0.36, top.dy + un * 0.010);
    final tip = pole + Offset(un * 0.006, -un * 0.235);
    c.drawLine(pole, tip, stroke(litBy(s, const Color(0xFF6E5238)), un * 0.008));
    final flag = Path()..moveTo(tip.dx, tip.dy);
    const n = 14;
    double wave(double f, double o) => math.sin(f * 6.0 - t * 5.2 + o) * un * 0.011 * f;
    for (var i = 1; i <= n; i++) {
      final f = i / n;
      flag.lineTo(tip.dx + un * 0.135 * f, tip.dy + wave(f, 0) + un * 0.024 * f);
    }
    for (var i = n; i >= 0; i--) {
      final f = i / n;
      flag.lineTo(tip.dx + un * 0.135 * f, tip.dy + un * 0.060 + wave(f, 0.3) - un * 0.022 * f);
    }
    flag.close();
    final cloth = Rect.fromLTWH(tip.dx, tip.dy, un * 0.135, un * 0.06);
    c.drawPath(
      flag,
      Paint()
        ..shader = Gradient.linear(
          cloth.centerLeft,
          cloth.centerRight,
          [
            for (var i = 0; i <= 6; i++)
              litBy(
                s,
                mix(
                  const Color(0xFFA23A26),
                  const Color(0xFFF08A58),
                  0.5 + 0.5 * math.cos(i / 6 * 6.0 - t * 5.2),
                ),
              ),
          ],
          [for (var i = 0; i <= 6; i++) i / 6],
        ),
    );
    for (final (dx, dy, r, i) in const [
      (-0.022, 0.004, 0.036, 5),
      (0.022, 0.006, 0.034, 3),
      (0.0, -0.018, 0.030, 1),
    ]) {
      final at = pole + Offset(dx, dy) * un;
      Gpu.sprite(
        c,
        Gpu.ready ? Gpu.rock(i) : Gpu.blank,
        Rect.fromCenter(center: at, width: r * un * 2.6, height: r * un * 2.4),
        tint: s.tint,
      );
    }

    // Sisyphus, at rest against the stone, the light in his face.
    drawStone(
      c,
      top + Offset(-k * 0.80, -k * 0.53),
      k * 0.57,
      skin,
      sky: s,
      roll: 0.6,
      spin: 0.2,
      light: (0.80, -0.26, 0.20),
    );
    if (Gpu.ready) {
      final breath = 1 + 0.008 * math.sin(t * 1.1);
      final v = Pose.sitting.view;
      Gpu.sprite(
        c,
        Gpu.figure(Pose.sitting, lightX: 1, sky: s),
        Rect.fromLTWH(top.dx + v.left * k, top.dy - v.top * k * breath, v.width * k, v.height * k * breath),
        tint: s.tint,
      );
    }
    for (final (dx, g) in const [(-1.42, 0.12), (0.28, 0.08), (1.05, 0.11)]) {
      drawTuft(
        c,
        top + Offset(k * dx, k * 0.07),
        k * g,
        t * 1.4,
        (dx * 90).round() + 300,
        litBy(s, const Color(0xFF4F5630)),
        litBy(s, const Color(0xFFB9AE66)),
      );
    }
    drawMotes(
      c,
      Rect.fromLTRB(0, h * 0.45, w, h * 0.95),
      t,
      mix(s.sun, const Color(0xFFFFFFFF), 0.3),
      count: 18,
    );

    // Down into the page.
    c.drawRect(
      Rect.fromLTRB(0, h * 0.86, w, h + 1),
      Paint()..shader = Gradient.linear(Offset(0, h * 0.86), Offset(0, h), [fade(base, 0), base]),
    );
    c.drawRect(
      Rect.fromLTWH(0, 0, w, h * 0.34),
      Paint()
        ..shader = Gradient.linear(Offset.zero, Offset(0, h * 0.34), const [
          Color(0x40080A18),
          Color(0x00080A18),
        ]),
    );
  }

  @override
  bool shouldRepaint(covariant SummitPainter old) => true;
}
