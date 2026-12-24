import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/animation.dart' show Animation;
import 'package:flutter/foundation.dart' show Listenable;
import 'package:flutter/rendering.dart' show CustomPainter;

import '../core/laurels.dart';
import '../core/plan.dart';
import 'clock.dart';
import 'gpu.dart';
import 'kit.dart';
import 'mountain.dart';
import 'props.dart';
import 'sky.dart';

/// The dark earth under home, where the plan and Begin are.
Color homeGround({required bool night}) => night ? const Color(0xFF0B0E18) : const Color(0xFF231917);

/// Home: a gold evening (or the moon up), the mountain of the next session
/// with something standing on each ledge and a fire at the top, your past
/// mountains behind it, Sisyphus leaning into his stone at its foot.
class HomePainter extends CustomPainter {
  HomePainter(
    this.clock, {
    required this.go,
    required this.profile,
    required this.plan,
    required this.settled,
    required this.grow,
    required this.sky,
    required this.skin,
    this.range = const [],
    this.clear = const [],
    this.past = 0,
  }) : super(repaint: Listenable.merge([clock, go]));

  final SceneClock clock;

  /// 0 .. 1 as the climb begins: he starts to push.
  final Animation<double> go;

  /// The mountain's skyline now (it eases from one plan to the next), and
  /// the plan it's going to. [settled]: it has arrived.
  final List<double> profile;
  final Plan plan;
  final bool settled;

  /// How far what stands on the ledges has come up (0..1).
  final double grow;
  final Sky sky;
  final Skin skin;

  /// Past sessions, newest first.
  final List<Plan> range;

  /// Where text sits on the sky (no stars there).
  final List<Rect> clear;

  /// How far the painting reaches past the page on each side (a browser on
  /// a wide screen).
  final double past;

  static final _back = Still(), _front = Still();

  /// The hill's edge at [x]: level where he stands, rolling elsewhere.
  static double _hill(double x, double w, double groundY) =>
      groundY + w * 0.012 * math.sin((x / w - 0.31) * 7.0) * smooth((x / w - 0.33) * 5);

  @override
  void paint(Canvas c, Size size) {
    final t = clock.t;
    final w = size.width - 2 * past, h = size.height;
    final left = -past, right = w + past, wide = size.width / w;
    final groundY = h * HomeLayout.ground;
    final night = sky.night;
    final sun = Offset(w * HomeLayout.sunX, h * HomeLayout.sunY);
    final ground = homeGround(night: night);
    c
      ..clipRect(Offset.zero & size)
      ..translate(past, 0);
    drawSky(
      c,
      Rect.fromLTRB(left, 0, right, groundY + 8),
      sky,
      t,
      sunAt: sun,
      sunR: w * HomeLayout.sunR,
      unit: w,
      cloud: 0.60,
      clear: clear,
    );

    final site = Site(
      footX: w * HomeLayout.footX,
      summitX: w * HomeLayout.summitX,
      backX: w * HomeLayout.backX,
      baseY: groundY + h * 0.012,
      peakY: h * HomeLayout.peakY,
    );
    // Far peaks and your own range, oldest furthest off.
    _back.draw(
      c,
      Rect.fromLTRB(left, groundY - h * 0.24, right, groundY + h * 0.03),
      (sky, w, h, past, range.length, range.isEmpty ? 0 : range.first.total),
      (c) {
        c
          ..save()
          ..translate(left, 0);
        drawRanges(c, size.width, groundY + 6, h * 0.135, sky, seed: 4, unit: w);
        c.restore();
        for (var i = range.length - 1; i >= 0; i--) {
          final p = range[i];
          final mw = w * (0.30 + 0.10 * math.min(1, p.total / 180)) * (1 - i * 0.05);
          final x0 = w * (-0.09 + 0.135 * i) + w * 0.04 * hash(i * 7);
          drawMountain(
            c,
            p.profile(40, seed: i + 3),
            Site(
              footX: x0,
              summitX: x0 + mw * 0.72,
              backX: x0 + mw * 1.08,
              baseY: groundY + 6,
              peakY: groundY - h * (0.155 - 0.010 * i),
            ),
            sky,
            haze: 0.46 + 0.055 * i,
            seed: i + 5,
            slot: 5 + i,
          );
        }
      },
    );
    drawMist(
      c,
      Rect.fromLTRB(left, groundY - h * 0.075, right, groundY),
      t,
      sky.haze,
      alpha: night ? 0.30 : 0.42,
    );

    void mountain(Canvas c) {
      drawMountain(c, profile, site, sky, haze: 0.05, slot: 3);
      drawLedges(c, plan, site, sky, grow: smooth((grow - 0.55) / 0.45), haze: 0.04);
    }

    if (settled) {
      _front.draw(c, Rect.fromLTRB(left, h * 0.28, right, groundY + h * 0.03), (
        sky,
        w,
        h,
        past,
        plan.phases.join(','),
      ), mountain);
      drawBeacons(c, plan, site, sky, t, size: 1.15);
    } else {
      mountain(c);
    }
    // Low cloud lying across its flank.
    drawMist(
      c,
      Rect.fromLTRB(w * 0.3, groundY - h * 0.13, w * 1.1, groundY - h * 0.05),
      t * 0.8,
      sky.haze,
      alpha: night ? 0.16 : 0.24,
      seed: 21,
    );
    drawBirds(
      c,
      Rect.fromLTRB(w * 0.02, h * 0.33, w * 0.62, h * 0.50),
      t,
      fade(sky.figure, 0.9),
      size: w * 0.018,
    );

    // The hill he stands on, dark earth below.
    final hill = Path()..moveTo(left - 4, h);
    final bits = (40 * wide).round();
    for (var i = 0; i <= bits; i++) {
      final x = left - 4 + (size.width + 8) * i / bits;
      hill.lineTo(x, _hill(x, w, groundY));
    }
    hill
      ..lineTo(right + 4, h)
      ..close();
    final turf = litBy(sky, const Color(0xFF6F7440)), soil = litBy(sky, const Color(0xFF5B4433));
    c.drawPath(
      hill,
      Paint()
        ..shader = Gradient.linear(
          Offset(0, groundY - 4),
          Offset(0, groundY + h * 0.062),
          [turf, mix(turf, soil, 0.65), mix(soil, ground, 0.55), ground],
          const [0, 0.16, 0.45, 1],
        ),
    );

    // Sisyphus and his stone. Waiting, he leans in and eases off; on Begin
    // he puts his back into it.
    final u = w * HomeLayout.stoneR / Pose.stoneR;
    final g = go.value;
    final lean = math.sin(t * 1.25);
    final went = g * g * 2.3; // strides
    final stoneC = Offset(w * HomeLayout.stoneX + lean * 0.5, groundY - u * Pose.stoneR + 1);
    drawShadow(c, Offset(stoneC.dx + u * 0.35, groundY + 2.5), u * 2.7, u * 0.34, 0.62);
    drawShadow(c, Offset(stoneC.dx - u * 1.7, groundY + 2.5), u * 2.1, u * 0.24, 0.45);
    drawStone(
      c,
      stoneC,
      u * Pose.stoneR,
      skin,
      sky: sky,
      roll: 0.6,
      spin: math.pi / 2 + 0.02 * lean + went * 1.1,
      light: (-0.62, -0.42, 0.50),
      slot: 20,
    );
    if (Gpu.ready) {
      final step = g > 0 ? (went * Pose.strides).floor() % Pose.strides : 0;
      final v = Pose.pushing(step).view;
      c
        ..save()
        ..translate(stoneC.dx, groundY + 1.5)
        ..skew(-0.012 * lean, 0);
      Gpu.sprite(
        c,
        Gpu.figure(Pose.pushing(step), lightX: -1, sky: sky),
        Rect.fromLTWH(v.left * u, -v.top * u, v.width * u, v.height * u),
        tint: sky.tint,
      );
      c.restore();
    }
    if (g > 0) {
      final dust = mix(litBy(sky, const Color(0xFFDCC4A0)), sky.haze, 0.3);
      for (var k = 0; k < 12; k++) {
        final life = (g * 2.6 + hash(k * 3)) % 1.0;
        final at = Offset(
          stoneC.dx - u * (0.4 + 2.2 * hash(k * 5)) - u * 0.6 * life,
          groundY - u * 0.35 * life,
        );
        glow(c, at, u * (0.12 + 0.42 * life), fade(dust, 0.5 * (1 - life) * smooth(g * 4)));
      }
    }

    // Grass and flowers along the edge, bending in the wind.
    final gDark = litBy(sky, const Color(0xFF454C28)), gLit = litBy(sky, const Color(0xFFB3AE5C));
    final tufts = (46 * wide).round();
    for (var i = 0; i < tufts; i++) {
      final x = left + size.width * (i + hash(i * 13)) / tufts;
      final under = (x - stoneC.dx).abs() < u * 2.4;
      final s = w * (0.014 + 0.024 * hash(i * 19)) * (under ? 0.55 : 1);
      final at = Offset(x, _hill(x, w, groundY) + 3 + 5 * hash(i * 23));
      drawTuft(c, at, s, t, i * 11, gDark, gLit, blades: 6);
      if (hash(i * 29) > 0.72 && !under) {
        final sway = math.sin(t * 1.4 + x * 0.018) * 0.10;
        c.drawCircle(
          at + Offset(s * (sway + 0.05), -s * 1.2),
          w * 0.0042,
          fill(litBy(sky, hash(i * 31) > 0.4 ? const Color(0xFFE2472E) : const Color(0xFFFFF3DC))),
        );
      }
    }
    if (night) {
      drawFireflies(
        c,
        Rect.fromLTRB(left, groundY - h * 0.10, right, groundY + h * 0.01),
        t,
        count: (10 * wide).round(),
        size: 0.85,
      );
    } else {
      drawMotes(
        c,
        Rect.fromLTRB(left, groundY - h * 0.22, right, groundY + 8),
        t,
        mix(sky.sun, const Color(0xFFFFFFFF), 0.35),
        count: (18 * wide).round(),
      );
    }
    // A little dusk at the top, behind the words.
    c.drawRect(
      Rect.fromLTRB(left, 0, right, h * 0.30),
      Paint()
        ..shader = Gradient.linear(Offset.zero, Offset(0, h * 0.30), const [
          Color(0x4D080A18),
          Color(0x00080A18),
        ]),
    );
  }

  @override
  bool shouldRepaint(covariant HomePainter old) => true;
}
