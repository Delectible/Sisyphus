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

/// What the ascent painter needs besides the clock.
class AscentState {
  /// How far up this climb, 0..1.
  double progress = 0;

  /// Clock times of shoves (Motivate) still settling, the distance of the
  /// ones that have settled, and the last slip.
  final List<double> shoves = [];
  double shoveBase = 0;
  double slipAt = -100;

  /// Ground each shove adds (world units) and how fast it eases in.
  static const shoveDistance = 1.2;
  static const shoveRate = 4.0;

  /// Adds a shove at clock time [t]. Shoves older than 3 s have settled
  /// (within a millionth) and fold into [shoveBase], so the ground never
  /// jumps however fast Motivate is tapped.
  void shove(double t) {
    shoves.removeWhere((s) {
      if (t - s < 3) return false;
      shoveBase += shoveDistance;
      return true;
    });
    shoves.add(t);
  }

  bool dark = false;

  /// The whole session's plan and how far through it we are (0..1): the
  /// far mountain is the plan, the sky the time of day.
  Plan plan = Plan.standard;
  double day = 0;

  /// The boulder's stone (a laurel reward).
  Skin skin = skins.first;

  /// Paused (or waiting): Sisyphus eases to a stop and leans on the stone.
  bool paused = false;

  /// 0 (standing still) .. 1 (climbing), eased toward [paused].
  double motion = 1;

  /// Climbing time: clock time scaled by [motion], so steps and the ground
  /// slow down and stop smoothly instead of freezing.
  double walkT = 0;
  double _lastT = double.nan;

  /// Moves the climb on to clock time [t] (once per frame).
  void advance(double t) {
    final dt = _lastT.isNaN ? 0.0 : (t - _lastT).clamp(0.0, 0.25);
    _lastT = t;
    final target = paused ? 0.0 : 1.0;
    // About 0.7 s to stop, a little quicker to get going again.
    final rate = paused ? 3.2 : 4.0;
    motion += (target - motion) * (1 - math.exp(-dt * rate));
    if ((motion - target).abs() < 0.001) motion = target;
    walkT += dt * motion;
  }
}

/// POV: Sisyphus's hands on the boulder, the slope rising to a ridge. Far
/// off, the session's own mountain with a gold mark where you are; the sky
/// goes from dawn to dusk as the session goes on.
class AscentPainter extends CustomPainter {
  AscentPainter(this.clock, this.state) : super(repaint: clock);

  final SceneClock clock;
  final AscentState state;

  static const _period = 1.7; // one step, seconds

  /// Where the boulder sits for a canvas [size] (for tap detection too).
  static (Offset, double) boulderAt(Size size) {
    // Its top stays at the horizon, so it never hides what's beyond. In a
    // wide window it sits lower, the horizon with it; on a phone on its
    // side, between the timer and the buttons.
    final wide = wideness(size), h = size.height;
    final low = wide * smooth((h - 420) / 200);
    final r = math.min(size.width * 0.43, h * (0.205 - 0.015 * wide + 0.025 * low));
    return (Offset(size.width * 0.5, h * (0.57 + 0.02 * wide + 0.04 * low)), r);
  }

  /// 0 for an upright screen (a phone, a tablet) .. 1 for a wide window.
  /// The view is framed anew for a wide one, not stretched.
  static double wideness(Size s) => smooth((s.width / s.height - 0.78) / 0.55);

  /// The session's mountain keeps a mountain's shape at any width: across the
  /// view on a phone, a tall peak to the right of the stone in a wide window.
  static Site siteFor(Size size) {
    final w = size.width, h = size.height, wide = wideness(size);
    final (_, br) = boulderAt(size);
    final horizon = h * (0.345 + 0.075 * wide);
    final tall = h * (0.157 + 0.158 * wide);
    final across = math.min(w * 0.85, tall * 2.7);
    final least = w * 0.10 + (w * 0.40 + br * 0.55) * wide;
    final foot = (w * 0.95 - across).clamp(least, math.max(least, w * 0.5 + br * 0.9)).toDouble();
    final back = math.min(foot + across, w * 0.97);
    return Site(
      footX: foot,
      summitX: foot + (back - foot) * 0.706,
      backX: back,
      baseY: horizon + h * 0.035,
      peakY: horizon + h * 0.035 - tall,
    );
  }

  /// Ground travelled (world units).
  double walked(double t) {
    final m = state.walkT;
    var w = m * 0.55 + 0.12 * math.sin(m * math.pi * 2 / _period) + state.shoveBase;
    for (final s in state.shoves) {
      final d = t - s;
      if (d > 0) w += AscentState.shoveDistance * (1 - math.exp(-d * AscentState.shoveRate));
    }
    // The slip eases back to nothing (gone to a thousandth by 12 s).
    final ds = t - state.slipAt;
    if (ds > 0 && ds < 12) w -= 2.2 * math.sin(math.min(ds / 0.6, 1) * math.pi / 2) * math.exp(-ds * 0.9);
    return w;
  }

  double _shoveKick(double t) {
    var k = 0.0;
    for (final s in state.shoves) {
      final d = t - s;
      if (d > 0 && d < 0.8) k = math.max(k, math.sin(d / 0.8 * math.pi));
    }
    return k;
  }

  // The far mountains only change with the hour.
  static final _far = Still();

  /// How hard it's raining (0..1): showers come and go on a night climb.
  static double rainAt(double t, {required bool night}) =>
      night ? smooth((math.sin((t - 75) / 48) - 0.25) * 1.6) : 0;

  static final _air = Moving();

  @override
  void paint(Canvas c, Size size) {
    final t = clock.t;
    final night = state.dark;
    final w = size.width, h = size.height;
    final p = state.progress.clamp(0.0, 1.0);
    final kick = _shoveKick(t);
    final ds = t - state.slipAt;
    final slip = ds > 0 && ds < 2.5
        ? math.sin(math.min(ds / 0.4, 1) * math.pi / 2) * math.exp(-ds * 1.6)
        : 0.0;
    final sky = Sky.at(state.day, night: night);
    final rain = rainAt(t, night: night);
    c.clipRect(Offset.zero & size);

    // Lightning, in the heavy part of a shower.
    final win = (t / 23).floor();
    final since = t - win * 23 - 6 - hash(win * 13) * 12;
    final strikes = rain > 0.5 && hash(win * 7 + 1) < 0.7;
    final flash = strikes && since > 0 && since < 1.2
        ? math.exp(-since * 6) + (since > 0.18 ? 0.6 * math.exp(-(since - 0.18) * 9) : 0)
        : 0.0;

    // Camera bob with each step (a jolt on a shove / slip). Standing still,
    // only slow breathing.
    state.advance(t);
    final m = state.walkT;
    final rest = 1 - state.motion;
    final step = math.sin(m * math.pi * 2 / _period);
    final breathe = math.sin(t * 1.3) * rest;
    c.save();
    c.translate(
      math.sin(m * math.pi / _period) * 2.5,
      step * 3.5 * state.motion + breathe * 2.5 - kick * 6 + slip * 14,
    );
    final full = Rect.fromLTWH(-12, -24, w + 24, h + 48);
    final wide = wideness(size);
    final horizonY = h * (0.345 + 0.075 * wide);
    final unit = math.min(w, h * (0.55 + 0.12 * wide));

    // The sun rises on the left, stands high at noon behind the timer's
    // foot, and goes down on the right. (In a wide window it keeps to the
    // open sky left of the timer: the mountain has the right.)
    final arc = math.sin(math.pi * (0.06 + 0.88 * state.day));
    final sun = Offset(
      w * (0.12 - 0.04 * wide + (0.76 - 0.46 * wide) * state.day),
      horizonY + h * 0.012 - h * (0.115 + 0.13 * wide) * arc,
    );
    final lightX = (sun.dx / w - 0.5) * 1.5;
    drawSky(
      c,
      Rect.fromLTRB(full.left, full.top, full.right, horizonY + 24),
      sky,
      t,
      sunAt: sun,
      sunR: unit * 0.050,
      unit: unit,
      keep: _air,
      cloud: 0.56 + 0.4 * rain,
      flash: flash * 0.7,
      // The timer's place: no stars through it.
      clear: [timerSky(size)],
    );

    // Far ranges and the session's own mountain, a gold light where you are.
    final site = siteFor(size);
    final hour = Sky.at((state.day * 90).round() / 90, night: night);
    _far.draw(
      c,
      Rect.fromLTRB(full.left, site.peakY - h * (0.068 + 0.05 * wide), full.right, horizonY + h * 0.06),
      (hour, state.plan, w, h),
      (c) {
        drawRanges(
          c,
          w,
          horizonY + h * 0.03,
          h * (0.075 + 0.035 * wide),
          hour,
          lightX: lightX,
          unit: math.min(w, h * 0.6),
        );
        drawMountain(c, state.plan.profile(64), site, hour, lightX: lightX, haze: 0.30, green: 0.6, slot: 1);
        drawLedges(c, state.plan, site, hour, haze: 0.35);
      },
    );
    drawBeacons(c, state.plan, site, sky, t, size: 0.72);
    final here = site.point(state.plan, state.day);
    final beat = 0.5 + 0.5 * math.sin(t * 2.2);
    glow(c, here, 13 + 4 * beat, fade(Vase.gold, 0.75));
    c
      ..drawCircle(here, 3.4, fill(const Color(0xFFFFF0C4)))
      ..drawCircle(here, 5.5 + 5 * beat, stroke(fade(Vase.gold, 0.7 * (1 - beat)), 1.2));
    drawMist(c, Rect.fromLTRB(0, horizonY - h * 0.03, w, horizonY + h * 0.035), t, sky.haze, alpha: 0.42);
    drawBirds(
      c,
      Rect.fromLTRB(w * 0.1, horizonY - h * 0.10, w * 0.95, horizonY - h * 0.01),
      t,
      fade(sky.figure, 0.85),
      count: 4,
      size: 6.5,
    );
    if (strikes && since > 0 && since < 0.35) {
      _bolt(c, Offset(w * (0.15 + 0.7 * hash(win * 3)), -20), horizonY, win, since);
    }

    // The slope's geometry: rises toward the viewer; the ridge comes
    // closer as we climb.
    final ground = h * 0.95;
    final span = unit * 0.32 / 0.98;
    double yAt(double z) => horizonY + (ground - horizonY) / z;
    double xAt(double x, double z) => w / 2 + x * span / z;
    final ridgeZ = 30 - 26 * smooth(p);
    final ridgeY = yAt(ridgeZ);
    final walked = this.walked(t);
    final (bc, br) = boulderAt(size);
    final contactY = bc.dy + br * 0.94;

    // Beyond the ridge the ground drops away into mist.
    c.drawRect(
      Rect.fromLTRB(full.left, horizonY - h * 0.030, full.right, ridgeY + 44),
      Paint()
        ..shader = Gradient.linear(
          Offset(0, horizonY - h * 0.030),
          Offset(0, math.max(ridgeY, horizonY + h * 0.05) + 20),
          [fade(sky.haze, 0), mix(sky.haze, sky.sun, night ? 0 : 0.12), mix(sky.haze, sky.top, 0.30)],
          const [0, 0.30, 1],
        ),
    );
    drawMist(c, Rect.fromLTRB(0, horizonY + h * 0.02, w, ridgeY + 10), t, sky.haze, alpha: 0.6, seed: 9);
    _ridge(c, w, h, unit, ridgeY, ridgeZ, sky, t);
    if (Gpu.ready) {
      final sh = Gpu.shader('ground');
      Uniforms(sh)
        ..size(Size(w, h))
        ..f(horizonY)
        ..f(ground)
        ..f(span)
        ..f(ridgeZ)
        ..f(walked)
        ..v3(lightX, -0.72, 0.5)
        ..colour(const Color(0xFF7C6550))
        ..colour(const Color(0xFFB79B78))
        ..colour(const Color(0xFF7E8347))
        ..v3(sky.sunLight.r + flash, sky.sunLight.g + flash, sky.sunLight.b + flash)
        ..light(sky.airLight)
        ..colour(sky.haze)
        ..v4(bc.dx - lightX * br * 0.55, contactY + br * 0.10, br * 1.45, br * 0.34)
        ..f(t)
        ..f(rain)
        ..v3(bc.dx, bc.dy - kick * 4, br * 0.90)
        ..noise();
      fillArea(c, Rect.fromLTRB(full.left, ridgeY - 40, full.right, full.bottom), sh);
    } else {
      c.drawRect(
        Rect.fromLTRB(full.left, ridgeY, full.right, full.bottom),
        Paint()
          ..shader = Gradient.linear(Offset(0, ridgeY), Offset(0, h), [
            litBy(sky, const Color(0xFFA08A6C)),
            litBy(sky, const Color(0xFF5A4838)),
          ]),
      );
    }

    // Stones, tufts, shards and bones, coming toward us.
    final items = <(double z, double x, int i)>[];
    const depth = 14.0;
    // (A wide window sees more of the slope either side.)
    final broad = (w / span / 3.1).clamp(1.0, 2.2);
    final count = (90 * (0.4 + 0.6 * broad)).round();
    for (var i = 0; i < count; i++) {
      final z = 0.85 + ((hash(i * 17) * depth - walked) % depth + depth) % depth;
      if (z > ridgeZ) continue;
      final big = hash(i * 59) < 0.16;
      final x = big
          ? (hash(i * 23) < 0.5 ? -1.0 : 1.0) * (2.1 + hash(i * 61) * 2.6 * (2 * broad - 1))
          : (hash(i * 23) - 0.5) * 8 * broad;
      if (x.abs() * span / z > w * 0.5 + unit * 0.3 / z) continue;
      items.add((z, x, i));
    }
    items.sort((a, b) => b.$1.compareTo(a.$1));
    void drawItem((double, double, int) it) {
      final (z, x, i) = it;
      // Come up out of the haze, not out of nothing.
      final seen = smooth((depth + 0.85 - z) / 2.2);
      if (seen <= 0) return;
      _item(c, Offset(xAt(x, z), yAt(z)), unit * 0.05 / z, x, z, i, t, sky, lightX, seen);
    }

    for (final it in items) {
      if (yAt(it.$1) < contactY) drawItem(it);
    }

    // Dust kicked back with each step, and a cloud of it on a shove.
    _dust(c, Offset(bc.dx, contactY), br, t, m, sky, night ? 0.45 : 1);

    final rollR = walked / (br / span) * 0.9;
    drawStone(
      c,
      bc + Offset(0, -kick * 4),
      br,
      state.skin,
      sky: sky,
      roll: rollR,
      spin: math.sin(t * 0.3) * 0.05,
      light: (lightX, -0.72, 0.62),
      flash: flash * 0.8,
    );

    for (final it in items) {
      if (yAt(it.$1) >= contactY) drawItem(it);
    }

    // The hands, pressing in turn.
    final push = kick * 0.08 - slip * 0.1;
    for (final side in [-1, 1]) {
      final phase = (side < 0 ? step : -step) * state.motion + breathe * 0.5;
      final reach = 0.02 * phase + push;
      _hand(
        c,
        bc + Offset(side * br * (0.47 + 0.01 * phase), br * (0.56 - reach * 3)),
        br,
        side,
        phase,
        sky,
        flash,
      );
    }

    // Weather in front of everything.
    if (rain > 0.02) _rain(c, size, t, rain, contactY, sky);
    if (!night) {
      drawMotes(c, Rect.fromLTRB(0, h * 0.36, w, h), t, mix(sky.sun, const Color(0xFFFFFFFF), 0.4));
    } else if (rain < 0.3) {
      drawFireflies(c, Rect.fromLTRB(0, h * 0.42, w, h * 0.8), t, count: 7);
    }
    c.restore();
    _vignette(c, size, night);
  }

  /// Darkens the corners a little, and the foot, where the buttons are.
  void _vignette(Canvas c, Size size, bool night) {
    final r = Offset.zero & size;
    c.drawRect(
      r,
      Paint()
        ..shader = Gradient.linear(
          r.topCenter,
          r.bottomCenter,
          [
            Color.fromRGBO(8, 10, 24, night ? 0.10 : 0.20),
            const Color(0x00080A18),
            const Color(0x00080A18),
            const Color(0x800A0710),
          ],
          const [0, 0.30, 0.72, 1],
        ),
    );
  }

  /// The far edge of the slope: broken crags either side, a wind-bent tree
  /// and a cairn, nearer as we climb.
  void _ridge(Canvas c, double w, double h, double unit, double ridgeY, double ridgeZ, Sky sky, double t) {
    final near = (6 / ridgeZ).clamp(0.2, 1.4);
    final tint = mix(sky.tint, sky.haze, (0.62 - 0.4 * near).clamp(0.0, 1.0));
    for (var k = 0; k < 16; k++) {
      final side = k.isEven ? -1.0 : 1.0;
      final x = 1.3 + 5.5 * math.pow(hash(k * 7), 0.8);
      final r = unit * (0.05 + 0.08 * hash(k * 11)) * (0.5 + 0.75 * near) * (0.55 + 0.12 * x);
      final at = Offset(w / 2 + side * x * w * 0.105 * (0.8 + 0.5 * near), ridgeY + r * 0.10);
      Gpu.sprite(
        c,
        Gpu.ready ? Gpu.rock(k % Gpu.rocks) : Gpu.blank,
        Rect.fromCenter(center: at + Offset(0, -r * 0.45), width: r * 2.7, height: r * 2.5),
        tint: tint,
        flip: k % 3 == 0,
      );
    }
    // (On the left in a wide window, clear of the mountain.)
    final tx = w / 2 + (wideness(Size(w, h)) > 0.5 ? -3.9 : 3.1) * w * 0.105 * (0.8 + 0.5 * near);
    final sway = math.sin(t * 0.9) * 0.02;
    c
      ..save()
      ..translate(tx, ridgeY + 6)
      ..rotate(0.06 + sway);
    Props.draw(c, Props.olive, Offset.zero, h * 0.125 * near, sky, haze: (0.5 - 0.4 * near).clamp(0.0, 1.0));
    c.restore();
    for (var k = 0; k < 2; k++) {
      Props.draw(
        c,
        Props.cypress,
        Offset(w / 2 - (3.0 + 0.75 * k) * w * 0.105 * (0.8 + 0.5 * near), ridgeY + 6),
        h * (0.13 - 0.03 * k) * near,
        sky,
        haze: (0.5 - 0.4 * near).clamp(0.0, 1.0),
      );
    }
  }

  void _item(
    Canvas c,
    Offset at,
    double s,
    double x,
    double z,
    int i,
    double t,
    Sky sky,
    double lightX,
    double seen,
  ) {
    final far = smooth((z - 2) / 12);
    final tint = mix(sky.tint, sky.haze, far * 0.55);
    final big = hash(i * 59) < 0.16;
    final kind = hash(i * 41);
    void shadow(double r, double lift) => c.drawOval(
      Rect.fromCenter(center: at + Offset(-lightX * r * 0.7, lift), width: r * 2.5, height: r * 0.55),
      fill(Color.fromRGBO(12, 8, 14, 0.34 * seen * (1 - 0.6 * far))),
    );
    void rock(double r) {
      shadow(r, r * 0.02);
      Gpu.sprite(
        c,
        Gpu.ready ? Gpu.rock(i % Gpu.rocks) : Gpu.blank,
        Rect.fromCenter(center: at + Offset(0, -r * 0.42), width: r * 2.9, height: r * 2.7),
        tint: mix(tint, const Color(0xFFE8CFAE), 0.18),
        alpha: seen,
        flip: hash(i * 3) < 0.5,
      );
    }

    final dark = litBy(sky, const Color(0xFF4F5630)), lit = litBy(sky, const Color(0xFFA7A258));
    if (big) {
      rock(s * (2.2 + 1.8 * hash(i * 67)));
      drawTuft(
        c,
        at + Offset(s * 2.2, s * 0.15),
        s * 1.5,
        t,
        i,
        fade(mix(dark, sky.haze, far * 0.5), seen),
        fade(mix(lit, sky.haze, far * 0.5), seen),
      );
    } else if (kind < 0.42) {
      rock(s * (0.55 + 0.6 * hash(i * 9)));
    } else if (kind < 0.82) {
      if (x.abs() < 0.9) return;
      drawTuft(
        c,
        at,
        s * (1.3 + 0.9 * hash(i * 9)),
        t,
        i * 3,
        fade(mix(dark, sky.haze, far * 0.5), seen),
        fade(mix(lit, sky.haze, far * 0.5), seen),
        blades: 9,
      );
      if (hash(i * 31) < 0.4 && z < 8) {
        // A few wild flowers in it.
        for (var k = 0; k < 3; k++) {
          final f =
              at +
              Offset(
                (k - 1) * s * 0.6 + math.sin(t * 1.4 + at.dx * 0.018) * s * 0.12,
                -s * (1.3 + 0.4 * hash(i + k)),
              );
          c
            ..drawCircle(
              f,
              s * 0.17,
              fill(fade(litBy(sky, i.isEven ? const Color(0xFFD9503A) : const Color(0xFFF4EBD2)), seen)),
            )
            ..drawCircle(f, s * 0.06, fill(fade(litBy(sky, const Color(0xFF3A2418)), seen)));
        }
      }
    } else if (kind < 0.93) {
      // A shard of an old pot: terracotta with a black key band.
      shadow(s * 0.8, 0);
      final r = Rect.fromCenter(center: at + Offset(0, -s * 0.05), width: s * 2.2, height: s * 1.5);
      c
        ..drawArc(
          r,
          3.35,
          1.9,
          true,
          Paint()
            ..shader = Gradient.linear(r.topLeft, r.bottomRight, [
              fade(litBy(sky, const Color(0xFFE08A58)), seen),
              fade(litBy(sky, const Color(0xFF8E4325)), seen),
            ]),
        )
        ..drawArc(
          r.deflate(s * 0.22),
          3.5,
          1.5,
          false,
          stroke(fade(const Color(0xFF1C1210), seen), math.max(0.6, s * 0.16)),
        );
    } else {
      final a = at + Offset(-s * 0.8, 0), b = at + Offset(s * 0.8, -s * 0.2);
      final bone = fade(litBy(sky, const Color(0xFFF2E8D2)), seen);
      shadow(s * 0.7, s * 0.1);
      c
        ..drawPath(taper(a, b, s * 0.24, s * 0.2), fill(bone))
        ..drawCircle(a + Offset(0, -s * 0.10), s * 0.17, fill(bone))
        ..drawCircle(a + Offset(-s * 0.05, s * 0.10), s * 0.17, fill(bone))
        ..drawCircle(b + Offset(0, -s * 0.10), s * 0.16, fill(bone))
        ..drawCircle(b + Offset(s * 0.05, s * 0.09), s * 0.16, fill(bone));
    }
  }

  void _dust(Canvas c, Offset at, double br, double t, double m, Sky sky, double much) {
    final col = mix(litBy(sky, const Color(0xFFDCC4A0)), sky.haze, 0.25);
    void puff(double life, int seed, double power) {
      if (life <= 0 || life >= 1) return;
      final side = seed.isEven ? -1.0 : 1.0;
      final out = 1 - math.pow(1 - life, 2.2).toDouble();
      final p =
          at +
          Offset(
            side * br * (0.30 + (0.55 + 0.75 * hash(seed * 3)) * out * power),
            br * (0.05 - (0.10 + 0.30 * hash(seed * 5)) * out * power),
          );
      glow(c, p, br * (0.10 + 0.34 * out) * (0.7 + 0.6 * power), fade(col, 0.42 * (1 - life) * much));
    }

    final n = (m / (_period / 2)).floor();
    for (var s = n; s > n - 3 && s >= 0; s--) {
      final life = (m - s * _period / 2) / 1.7;
      for (var k = 0; k < 4; k++) {
        puff(life, s * 7 + k, 0.55);
      }
    }
    for (final s in state.shoves) {
      for (var k = 0; k < 10; k++) {
        puff((t - s) / (0.9 + 0.7 * hash(k)), k * 3 + (s * 10).floor() % 50, 1.25);
      }
    }
  }

  void _rain(Canvas c, Size size, double t, double rain, double contactY, Sky sky) {
    final w = size.width, h = size.height;
    for (var layer = 0; layer < 3; layer++) {
      final near = layer / 2;
      final path = Path();
      final n = (46 * rain).round();
      for (var k = 0; k < n; k++) {
        final seed = layer * 1000 + k;
        final speed = h * (0.95 + 0.75 * near + 0.2 * hash(seed * 3));
        final len = h * (0.018 + 0.030 * near);
        final y = (hash(seed * 11) * h + t * speed) % (h + len * 2) - len;
        final x = (hash(seed * 7) * (w + 90) + y * -0.10) % (w + 90) - 20;
        path
          ..moveTo(x, y)
          ..lineTo(x - len * 0.10, y + len);
      }
      c.drawPath(path, stroke(Color.fromRGBO(190, 208, 240, 0.12 + 0.16 * near), 0.7 + 0.7 * near));
    }
    // Splashes on the track.
    for (var k = 0; k < (30 * rain).round(); k++) {
      final cycle = t * 1.9 + hash(k * 3);
      final life = cycle % 1.0, turn = cycle.floor();
      final y = h * (0.44 + 0.50 * hash(k * 17 + turn * 31));
      final z = (y / h - 0.34) * 1.6;
      final x = w * hash(k * 19 + turn * 37);
      c.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 16 * z * life, height: 5 * z * life),
        stroke(Color.fromRGBO(200, 215, 245, 0.42 * (1 - life)), 0.9),
      );
    }
  }

  /// A hand and forearm on the stone: sculpted and lit once (hand.frag),
  /// moved here, with its soft shadow on the rock.
  void _hand(Canvas c, Offset wrist, double br, int side, double phase, Sky sky, double flash) {
    if (!Gpu.ready) return;
    final u = br * 0.735;
    final box = Rect.fromLTWH(-0.72 * u, -1.12 * u, Gpu.handBox.width * u, Gpu.handBox.height * u);
    c
      ..save()
      ..translate(wrist.dx, wrist.dy)
      ..rotate(-side * (0.21 + 0.012 * phase));
    // Bent over the curve of the stone: a little shorter than flat.
    c.scale(1, 0.90 + 0.012 * phase);
    Gpu.sprite(
      c,
      Props.handShadow(side),
      box.shift(Offset(side * u * 0.02 + u * 0.03, u * 0.07)),
      alpha: 0.62,
    );
    Gpu.sprite(
      c,
      Gpu.hand(side),
      box,
      tint: mix(sky.tint, const Color(0xFFFFFFFF), math.max(sky.night ? 0.10 : 0.25, flash * 0.8)),
    );
    c.restore();
  }

  void _bolt(Canvas c, Offset top, double bottom, int seed, double since) {
    Path fork(Offset from, double to, int seed, double drift) {
      final path = Path()..moveTo(from.dx, from.dy);
      var x = from.dx, y = from.dy;
      for (var i = 0; y < to; i++) {
        y += 9 + hash(seed * 50 + i) * 15;
        x += (hash(seed * 70 + i) - 0.5) * 26 + drift;
        path.lineTo(x, y);
      }
      return path;
    }

    final main = fork(top, bottom, seed, 0);
    final a = 1 - since / 0.35;
    final at = main.computeMetrics().first;
    for (final f in [0.35, 0.6]) {
      final from = at.getTangentForOffset(at.length * f)!.position;
      final arm = fork(from, from.dy + (bottom - from.dy) * 0.6, seed + (f * 10).round(), f < 0.5 ? 7 : -8);
      c.drawPath(arm, stroke(Color.fromRGBO(200, 214, 255, 0.55 * a), 1));
    }
    c
      ..drawPath(
        main,
        stroke(Color.fromRGBO(140, 170, 255, 0.55 * a), 9)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      )
      ..drawPath(main, stroke(Color.fromRGBO(255, 255, 255, a), 1.8));
  }

  @override
  bool shouldRepaint(covariant AscentPainter old) => true;
}
