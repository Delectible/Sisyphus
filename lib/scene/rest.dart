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

/// The valley: Sisyphus sits against his stone and looks at the mountain
/// (the session's own, a light where he is on it). A stream, sheep, an
/// olive tree, a temple, an owl on a broken column.
class RestPainter extends CustomPainter {
  RestPainter(
    this.clock, {
    required this.dark,
    this.owlAt = -100,
    this.skin = granite,
    this.longRest = false,
    this.plan,
    this.day = 0.4,
  }) : super(repaint: clock);

  final SceneClock clock;
  final bool dark;

  /// When the owl was last tapped (clock time).
  final double owlAt;
  final Skin skin;

  /// A long rest: a campfire burns by the stream.
  final bool longRest;

  /// The session's plan (its mountain) and how far through it we are.
  final Plan? plan;
  final double day;

  static final _far = Still();

  /// The size things are drawn at: the width, or less on a wide screen.
  static double unit(Size s) => math.min(s.width, s.height * 0.55);

  static Rect owlRect(Size s) => Rect.fromCenter(
    center: Offset(s.width * 0.17, s.height * 0.605 - unit(s) * 0.060),
    width: unit(s) * 0.105,
    height: unit(s) * 0.120,
  );

  /// The stream's middle and half width at [u] (0 far .. 1 near). The same
  /// curve as in meadow.frag.
  static (Offset, double) stream(double u, Size s) {
    final w = s.width, h = s.height, hor = h * 0.52;
    return (
      Offset(
        w * (0.50 + 0.55 * u) + math.sin(u * 7.2) * w * 0.07 * (u + 0.25),
        hor + h * 0.012 + math.pow(u, 1 / 0.8) * (h * 0.90 - hor),
      ),
      1.4 + unit(s) * 0.062 * math.pow(u, 1.5),
    );
  }

  static final _air = Moving(), _field = Moving(0.02), _near = Moving(0.045);

  @override
  void paint(Canvas c, Size size) {
    final t = clock.t;
    final w = size.width, h = size.height;
    final horizon = h * 0.52;
    final un = unit(size);
    final sky = Sky.at(day, night: dark);
    c.clipRect(Offset.zero & size);

    // The sun crosses beyond the peak, below the timer.
    final sun = Offset(w * (0.74 + 0.20 * day), horizon - h * 0.10 - h * 0.13 * math.sin(math.pi * day));
    drawSky(
      c,
      Rect.fromLTWH(0, 0, w, horizon + 6),
      sky,
      t,
      sunAt: sun,
      sunR: un * 0.048,
      unit: un,
      keep: _air,
      cloud: 0.55,
      clear: [timerSky(size)],
    );

    final pl = plan ?? Plan.standard;
    // (A peak in a wide window too, not a long low hill.)
    final across = math.min(w * 0.96, h * 0.277 * 2.9);
    final site = Site(
      footX: w * 0.58 - across * 0.583,
      summitX: w * 0.58,
      backX: w * 0.58 + across * 0.417,
      baseY: horizon + h * 0.012,
      peakY: h * 0.255,
    );
    final hour = Sky.at((day * 90).round() / 90, night: dark);
    _far.draw(c, Rect.fromLTRB(0, h * 0.20, w, horizon + h * 0.03), (hour, pl, w, h), (c) {
      drawRanges(c, w, horizon + 4, h * 0.10, hour, seed: 5, lightX: 0.7, unit: math.min(w, h * 0.6));
      drawMountain(c, pl.profile(72, seed: 5), site, hour, lightX: 0.75, haze: 0.16, seed: 2, slot: 2);
      drawLedges(c, pl, site, hour, haze: 0.18);
      // A temple on the rise to the right, cypresses round it.
      final rise = Path()
        ..moveTo(w * 0.55, horizon + h * 0.03)
        ..quadraticBezierTo(w * 0.80, horizon - h * 0.050, w * 1.05, horizon - h * 0.012)
        ..lineTo(w * 1.05, horizon + h * 0.03)
        ..close();
      c.drawPath(
        rise,
        Paint()
          ..shader = Gradient.linear(Offset(0, horizon - h * 0.04), Offset(0, horizon + h * 0.02), [
            mix(litBy(hour, const Color(0xFF9FA764)), hour.haze, 0.25),
            mix(litBy(hour, const Color(0xFF8B9A58)), hour.haze, 0.40),
          ]),
      );
      final foot = Offset(w * 0.845, horizon - h * 0.017);
      for (final (dx, k) in const [(-0.115, 0.24), (-0.075, 0.18), (0.118, 0.26), (0.150, 0.20)]) {
        Props.draw(c, Props.cypress, foot + Offset(un * dx, un * 0.012), un * k, hour, haze: 0.18);
      }
      Props.draw(c, Props.temple, foot, un * 0.105, hour, flip: true, haze: 0.10);
    });
    drawBeacons(c, pl, site, sky, t);
    final here = site.point(pl, day);
    final beat = 0.5 + 0.5 * math.sin(t * 2.2);
    glow(c, here, 15 + 4 * beat, fade(Vase.gold, 0.75));
    c
      ..drawCircle(here, 3.6, fill(const Color(0xFFFFF0C4)))
      ..drawCircle(here, 6 + 6 * beat, stroke(fade(Vase.gold, 0.7 * (1 - beat)), 1.3));

    // Where Sisyphus sits: his foot of ground, and how big he is.
    final seat = Offset(w * 0.47, h * 0.805);
    final k = un * 0.262;
    final fire = seat + Offset(k * 1.42, k * 0.10);

    final gDark = litBy(sky, const Color(0xFF3F5226)), gLit = litBy(sky, const Color(0xFF9CA956));
    final owl = owlRect(size);
    final perch = Offset(owl.center.dx, owl.bottom);
    _field.layer(c, Rect.fromLTRB(0, horizon - h * 0.03, w, h), (sky, longRest), t, (c) {
      // The meadow and the stream.
      if (Gpu.ready) {
        final sh = Gpu.shader('meadow');
        Uniforms(sh)
          ..size(size)
          ..f(horizon)
          ..f(t)
          ..colour(const Color(0xFFA9AE68))
          ..colour(const Color(0xFF6C8440))
          ..light(sky.sunLight)
          ..light(sky.airLight)
          ..colour(mix(sky.mid, sky.top, 0.35))
          ..colour(sky.haze)
          ..f(sun.dx / w)
          ..f(dark ? 1 : 0)
          ..v4(
            fire.dx,
            fire.dy,
            un * 0.42,
            longRest ? (dark ? 0.55 : 0.30) * (1 + 0.1 * math.sin(t * 8.3)) : 0,
          )
          ..noise();
        fillArea(c, Rect.fromLTRB(0, horizon, w, h), sh);
      } else {
        c.drawRect(
          Rect.fromLTRB(0, horizon, w, h),
          Paint()
            ..shader = Gradient.linear(Offset(0, horizon), Offset(0, h), [
              litBy(sky, const Color(0xFFA9AE68)),
              litBy(sky, const Color(0xFF4A5C2C)),
            ]),
        );
      }
      drawMist(
        c,
        Rect.fromLTRB(0, horizon - h * 0.02, w, horizon + h * 0.03),
        t,
        sky.haze,
        alpha: dark ? 0.35 : 0.40,
      );

      // Reeds along the banks.
      for (var i = 0; i < 18; i++) {
        final u = 0.18 + 0.8 * i / 18;
        final (m, half) = stream(u, size);
        final side = i.isEven ? -1.0 : 1.0;
        drawTuft(
          c,
          m + Offset(side * (half * 1.12 + 2 + 5 * u), 2),
          un * (0.018 + 0.045 * u) * (0.8 + 0.5 * hash(i)),
          t,
          i * 5,
          gDark,
          gLit,
          blades: 5,
        );
      }

      // Sheep grazing, drifting slowly across the far meadow.
      for (var i = 0; i < 4; i++) {
        final x = w * (0.30 + 0.095 * i + (i == 3 ? 0.17 : 0)) + math.sin(t * 0.05 + i * 2) * w * 0.02;
        final y = horizon + h * (0.040 + 0.018 * (i % 3));
        _sheep(
          c,
          Offset(x, y),
          un * (0.017 + 0.003 * (i % 3)),
          t + i * 3.7,
          sky,
          left: math.cos(t * 0.05 + i * 2) < 0,
        );
      }

      // The olive tree, its crown moving in the wind.
      final tree = Offset(w * 0.86, h * 0.725);
      drawShadow(c, tree + Offset(-un * 0.06, 0), un * 0.42, un * 0.075, 0.42);
      c
        ..save()
        ..translate(tree.dx, tree.dy)
        ..skew(math.sin(t * 0.8) * 0.012 + math.sin(t * 1.9) * 0.005, 0);
      Props.draw(c, Props.olive, Offset(0, un * 0.012), un * 0.40, sky, flip: true);
      c.restore();
      for (var i = 0; i < 5; i++) {
        drawTuft(
          c,
          tree + Offset(un * (-0.07 + 0.033 * i), un * (0.012 + 0.006 * (i % 2))),
          un * 0.045,
          t,
          i * 9 + 500,
          gDark,
          gLit,
        );
      }
      // A leaf or two let go.
      for (var i = 0; i < 3; i++) {
        final life = (t * 0.07 + i / 3) % 1.0;
        final p =
            tree +
            Offset(-un * (0.05 + 0.30 * life) + math.sin(t * 1.6 + i) * un * 0.02, -un * 0.26 * (1 - life));
        c
          ..save()
          ..translate(p.dx, p.dy)
          ..rotate(t * 1.8 + i);
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: un * 0.013, height: un * 0.005),
          fill(fade(gLit, math.min(1, (1 - life) * 5))),
        );
        c.restore();
      }

      // The broken column with the owl.
      final colBase = h * 0.765;
      final colH = (colBase - perch.dy) / 0.915;
      drawShadow(c, Offset(perch.dx - colH * 0.12, colBase), colH * 0.85, colH * 0.12, 0.45);
      Props.draw(c, Props.column, Offset(perch.dx, colBase), colH, sky, flip: true);
      Gpu.sprite(
        c,
        Gpu.ready ? Gpu.rock(2) : Gpu.blank,
        Rect.fromCenter(
          center: Offset(perch.dx + colH * 0.34, colBase),
          width: colH * 0.26,
          height: colH * 0.24,
        ),
        tint: sky.tint,
      );
      drawTuft(c, Offset(perch.dx - colH * 0.20, colBase + 5), un * 0.055, t, 71, gDark, gLit, blades: 9);
      drawTuft(c, Offset(perch.dx + colH * 0.17, colBase + 8), un * 0.050, t, 83, gDark, gLit, blades: 9);
    });
    _owl(c, perch, owl.width, t, sky);

    // Sisyphus, sitting back against his stone.
    final stoneC = seat + Offset(-k * 0.80, -k * 0.53);
    drawShadow(c, seat + Offset(-k * 0.35, k * 0.03), k * 2.9, k * 0.40, 0.55);
    drawStone(c, stoneC, k * 0.57, skin, sky: sky, roll: 0.6, spin: 0.2, light: (0.72, -0.62, 0.45));
    if (Gpu.ready) {
      // Breathing: his chest lifts a hair.
      final breath = 1 + 0.008 * math.sin(t * 1.1);
      final v = Pose.sitting.view;
      Gpu.sprite(
        c,
        Gpu.figure(Pose.sitting, lightX: 1, sky: sky),
        Rect.fromLTWH(seat.dx + v.left * k, seat.dy - v.top * k * breath, v.width * k, v.height * k * breath),
        tint: longRest ? mix(sky.tint, const Color(0xFFFFC890), 0.45) : sky.tint,
      );
    }
    for (final (dx, s) in const [(-1.32, 0.17), (-0.42, 0.13), (0.30, 0.12), (0.98, 0.15)]) {
      drawTuft(
        c,
        seat + Offset(k * dx, k * 0.09),
        k * s,
        t,
        (dx * 100).round() + 200,
        gDark,
        gLit,
        blades: 8,
      );
    }

    // A long rest: a fire burns by the stream.
    if (longRest) drawCampfire(c, fire, un * 0.045, t, sky);

    // Butterflies and birds by day, fireflies at night.
    if (dark) {
      drawFireflies(c, Rect.fromLTRB(0, horizon + h * 0.04, w, h * 0.86), t, count: 16);
    } else {
      if (day < 0.85) {
        for (var i = 0; i < 3; i++) {
          _butterfly(c, size, t, i, sky);
        }
      }
      drawBirds(c, Rect.fromLTRB(w * 0.05, h * 0.26, w * 0.6, h * 0.40), t, fade(sky.figure, 0.8), size: 7);
      drawMotes(
        c,
        Rect.fromLTRB(0, horizon, w, h * 0.9),
        t,
        mix(sky.sun, const Color(0xFFFFFFFF), 0.4),
        count: 14,
      );
    }

    _near.layer(c, Rect.fromLTRB(0, h * 0.86, w, h), sky, t, (c) {
      // The foreground: tall grass and poppies against the light.
      for (var i = 0; i < 30; i++) {
        final x = w * (i + 0.8 * hash(i * 13)) / 30;
        final s = h * (0.045 + 0.055 * hash(i * 19));
        final at = Offset(x, h + 6);
        drawTuft(
          c,
          at,
          s,
          t,
          i * 11,
          mix(gDark, const Color(0xFF0C1008), 0.45),
          mix(gLit, gDark, 0.35 + 0.4 * hash(i)),
        );
        if (hash(i * 29) > 0.62) {
          final sway = math.sin(t * 1.4 + x * 0.018) * 0.10;
          final f = at + Offset(s * (sway + 0.1), -s * 1.22);
          c.drawLine(at, f, stroke(gDark, 1.2));
          final red = hash(i * 31) > 0.35;
          _poppy(
            c,
            f,
            4.6 + 2 * hash(i),
            litBy(sky, red ? const Color(0xFFE2472E) : const Color(0xFFFBF3DE)),
          );
        }
      }
    });
    final r = Offset.zero & size;
    c.drawRect(
      r,
      Paint()
        ..shader = Gradient.linear(
          r.topCenter,
          r.bottomCenter,
          [
            Color.fromRGBO(8, 10, 24, dark ? 0.10 : 0.20),
            const Color(0x00080A18),
            const Color(0x00080A18),
            const Color(0x66090B08),
          ],
          const [0, 0.30, 0.78, 1],
        ),
    );
  }

  void _poppy(Canvas c, Offset at, double r, Color col) {
    for (var k = 0; k < 4; k++) {
      final a = k * math.pi / 2 + 0.5;
      final p = at + Offset(math.cos(a) * r * 0.5, math.sin(a) * r * 0.32);
      c.drawOval(
        Rect.fromCenter(center: p, width: r * 1.35, height: r * 1.05),
        fill(mix(col, k < 2 ? const Color(0xFF2A0C10) : const Color(0xFFFFFFFF), k < 2 ? 0.22 : 0.10)),
      );
    }
    c.drawCircle(at, r * 0.30, fill(const Color(0xFF241812)));
  }

  void _butterfly(Canvas c, Size size, double t, int i, Sky sky) {
    final w = size.width, h = size.height;
    final at = Offset(
      w * (0.35 + 0.25 * i) + math.sin(t * 0.37 + i * 4) * w * 0.14 + math.sin(t * 1.3 + i) * 9,
      h * (0.74 - 0.05 * i) + math.cos(t * 0.5 + i * 2) * h * 0.045 + math.sin(t * 2.4 + i) * 6,
    );
    // Beats in bursts, gliding between.
    final open = 0.25 + 0.75 * math.sin(t * 13 + i * 2).abs();
    final col = litBy(sky, const [Color(0xFFF2A93B), Color(0xFFFBF4E0), Color(0xFF7FA9D8)][i]);
    c
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(math.sin(t * 0.9 + i) * 0.6);
    for (final d in [-1.0, 1.0]) {
      c
        ..drawOval(
          Rect.fromCenter(center: Offset(d * 3.6 * open, -1.8), width: 7.2 * open, height: 6.4),
          fill(col),
        )
        ..drawOval(
          Rect.fromCenter(center: Offset(d * 2.8 * open, 2.4), width: 5.2 * open, height: 4.4),
          fill(mix(col, const Color(0xFF3A1E12), 0.25)),
        )
        ..drawCircle(Offset(d * 5.2 * open, -2.6), 0.8, fill(const Color(0xCC2A1A14)));
    }
    c
      ..drawLine(const Offset(0, -3.4), const Offset(0, 3.6), stroke(const Color(0xFF2A1A14), 1.2))
      ..restore();
  }

  void _sheep(Canvas c, Offset at, double s, double t, Sky sky, {bool left = false}) {
    drawShadow(c, at + Offset(-s * 0.3, s * 0.78), s * 3.1, s * 0.6, 0.38);
    c
      ..save()
      ..translate(at.dx, at.dy);
    if (left) c.scale(-1, 1);
    // Grazing, then a look around.
    final down = smooth(0.5 + 0.9 * math.sin(t * 0.33));
    final chew = down * math.sin(t * 5) * 0.04;
    final face = litBy(sky, const Color(0xFF3B302B));
    for (final x in [-0.62, -0.32, 0.38, 0.66]) {
      c.drawPath(taper(Offset(x * s, s * 0.2), Offset(x * s, s * 0.78), s * 0.17, s * 0.10), fill(face));
    }
    final head = Offset(s * (1.18 - 0.05 * down), s * (-0.42 + down * 0.88 + chew));
    c.drawPath(taper(Offset(s * 0.7, -s * 0.28), head, s * 0.44, s * 0.30), fill(face));
    // Wool: curls, dark beneath and lit on top.
    for (var i = 0; i < 26; i++) {
      final a = hash(i * 3) * math.pi * 2, q = math.sqrt(hash(i * 5)) * 0.8;
      final p = Offset(math.cos(a) * q * 1.08, math.sin(a) * q * 0.66 - 0.18);
      final lit = (0.55 - p.dy * 0.75 + p.dx * 0.18 + (i / 26 - 0.5) * 0.2).clamp(0.0, 1.0);
      c.drawCircle(
        p * s,
        s * (0.24 + 0.08 * hash(i)),
        fill(litBy(sky, mix(const Color(0xFF9A8E80), const Color(0xFFFFF9EC), lit))),
      );
    }
    c
      ..drawPath(
        taper(head + Offset(-s * 0.10, -s * 0.04), head + Offset(s * 0.18, s * 0.16), s * 0.40, s * 0.24),
        fill(face),
      )
      ..drawOval(
        Rect.fromCenter(center: head + Offset(-s * 0.26, -s * 0.12), width: s * 0.36, height: s * 0.15),
        fill(mix(face, const Color(0xFFFFFFFF), 0.12)),
      )
      ..drawCircle(head + Offset(-s * 0.10, -s * 0.24), s * 0.20, fill(litBy(sky, const Color(0xFFF4ECDC))))
      ..drawCircle(head + Offset(s * 0.04, -s * 0.02), s * 0.035, fill(const Color(0xFFEFE2C0)))
      ..restore();
  }

  void _owl(Canvas c, Offset perch, double cw, double t, Sky sky) {
    final s = cw * 0.098;
    final since = t - owlAt;
    final ruffle = math.max(0.0, 1 - since / 0.9);
    final bob = since < 0.9 ? math.sin(since * 22) * ruffle * s * 0.5 : 0.0;
    Color lit(Color x) => litBy(sky, x);
    final dark = lit(const Color(0xFF4A3524)), mid = lit(const Color(0xFF8A6A48));
    final pale = lit(const Color(0xFFE9D8B4)), warm = lit(const Color(0xFFC49A66));
    final puff = 1 + 0.10 * ruffle + 0.012 * math.sin(t * 1.4);
    c
      ..save()
      ..translate(perch.dx, perch.dy + bob);
    // Tail and feet.
    c.drawPath(taper(Offset(0, -s * 1.4), Offset(s * 0.2, s * 1.5), s * 2.0, s * 1.2), fill(dark));
    final claw = lit(const Color(0xFFC9A24C));
    for (final d in [-1.0, 1.0]) {
      for (var k = -1; k <= 1; k++) {
        c.drawLine(
          Offset(d * s * 1.0, -s * 0.5),
          Offset(d * s * 1.0 + k * s * 0.5, s * 0.35),
          stroke(claw, s * 0.34),
        );
      }
    }
    // Body.
    final body = Rect.fromCenter(center: Offset(0, -s * 4.0), width: s * 6.0 * puff, height: s * 7.8);
    c.drawOval(
      body,
      Paint()
        ..shader = Gradient.radial(
          body.center + Offset(s * 1.2, -s * 1.8),
          s * 5.4,
          [warm, mid, dark],
          [0, 0.5, 1],
        ),
    );
    // A pale breast, flecked in rows.
    final breast = Rect.fromCenter(center: Offset(0, -s * 3.4), width: s * 3.9 * puff, height: s * 6.0);
    c.drawOval(
      breast,
      Paint()..shader = Gradient.linear(breast.topCenter, breast.bottomCenter, [pale, mix(pale, mid, 0.55)]),
    );
    for (var row = 0; row < 5; row++) {
      final y = -s * (5.4 - row * 1.0);
      final n = row.isEven ? 3 : 4;
      for (var k = 0; k < n; k++) {
        final x = (k - (n - 1) / 2) * s * 0.85;
        c.drawPath(
          Path()
            ..moveTo(x - s * 0.20, y)
            ..quadraticBezierTo(x, y + s * 0.62, x + s * 0.20, y)
            ..close(),
          fill(fade(dark, 0.75)),
        );
      }
    }
    // Folded wings (thrown out when ruffled), with feather edges.
    for (final d in [-1.0, 1.0]) {
      c
        ..save()
        ..translate(d * s * 2.5, -s * 6.2)
        ..rotate(-d * (0.10 + 0.85 * ruffle * (0.6 + 0.4 * math.sin(since * 26))));
      for (var k = 0; k < 4; k++) {
        c.drawPath(
          taper(
            Offset(d * s * 0.10, s * 0.3 * k),
            Offset(d * s * (0.5 - 0.22 * k), s * (5.6 - 0.75 * k)),
            s * 1.7,
            s * 0.55,
          ),
          fill(mix(dark, warm, 0.12 + 0.16 * k)),
        );
      }
      c.restore();
    }
    // Head: turns to look about, tilts when tapped.
    final look = math.sin(t * 0.37) > 0.55 ? smooth((math.sin(t * 0.37) - 0.55) * 5) : 0.0;
    final away = math.sin(t * 0.23) > 0 ? 1.0 : -1.0;
    c
      ..translate(0, -s * 8.1)
      ..rotate(0.22 * ruffle * math.sin(since * 9) + 0.05 * look * away);
    final head = Rect.fromCenter(center: Offset.zero, width: s * 6.1 * puff, height: s * 5.0);
    for (final d in [-1.0, 1.0]) {
      c.drawPath(
        Path()
          ..moveTo(d * s * 1.0, -s * 1.7)
          ..quadraticBezierTo(d * s * 2.3, -s * 2.4, d * s * 2.9, -s * 3.7)
          ..quadraticBezierTo(d * s * 3.2, -s * 1.8, d * s * 2.5, -s * 0.8)
          ..close(),
        fill(dark),
      );
    }
    c.drawOval(
      head,
      Paint()..shader = Gradient.radial(Offset(s * 0.8, -s * 1.4), s * 4.2, [warm, mid, dark], [0, 0.55, 1]),
    );
    final turn = look * away * s * 0.55;
    final blink = (t % 4.7) < 0.15 || ruffle > 0.55;
    for (final d in [-1.0, 1.0]) {
      final e = Offset(d * s * 1.28 + turn, s * 0.05);
      // The facial disc: fine rays around each eye.
      c.drawCircle(
        e,
        s * 1.55,
        Paint()
          ..shader = Gradient.radial(
            e,
            s * 1.55,
            [pale, mix(pale, mid, 0.35), mix(mid, dark, 0.4)],
            [0, 0.72, 1],
          ),
      );
      for (var k = 0; k < 14; k++) {
        final a = k * math.pi / 7;
        final o = Offset(math.cos(a), math.sin(a));
        c.drawLine(e + o * s * 0.95, e + o * s * 1.42, stroke(fade(dark, 0.30), s * 0.08));
      }
      if (blink) {
        c.drawArc(Rect.fromCircle(center: e, radius: s * 0.75), 0.2, 2.74, false, stroke(dark, s * 0.26));
      } else {
        c
          ..drawCircle(e, s * 0.95, fill(const Color(0xFF1A120C)))
          ..drawCircle(
            e,
            s * 0.82,
            Paint()..shader = Gradient.radial(e, s * 0.82, const [Color(0xFFFFD65A), Color(0xFFD98A1E)]),
          )
          ..drawCircle(
            e + Offset(turn * 0.25, 0),
            s * (dark == mid ? 0.4 : 0.45),
            fill(const Color(0xFF0E0907)),
          )
          ..drawCircle(e + Offset(s * 0.22, -s * 0.28), s * 0.17, fill(const Color(0xF2FFFFFF)));
      }
      // Brows.
      c.drawLine(
        e + Offset(-d * s * 0.7, -s * 0.85),
        e + Offset(d * s * 1.2, -s * 1.5),
        stroke(mix(pale, mid, 0.2), s * 0.42),
      );
    }
    c
      ..drawPath(
        Path()
          ..moveTo(turn - s * 0.38, s * 0.55)
          ..quadraticBezierTo(turn, s * 0.25, turn + s * 0.38, s * 0.55)
          ..quadraticBezierTo(turn + s * 0.22, s * 1.3, turn, s * 1.75)
          ..quadraticBezierTo(turn - s * 0.22, s * 1.3, turn - s * 0.38, s * 0.55)
          ..close(),
        fill(lit(const Color(0xFF3A2E22))),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(covariant RestPainter old) => true;
}
