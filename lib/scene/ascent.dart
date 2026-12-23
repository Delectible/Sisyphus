import 'dart:math' as math;

import 'package:flutter/rendering.dart' hide Gradient;

import '../core/laurels.dart';
import '../core/plan.dart';
import 'clock.dart';
import 'kit.dart';
import 'vase.dart';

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
/// goes from dawn to dusk as the session goes on. Flat, like a vase.
class AscentPainter extends CustomPainter {
  AscentPainter(this.clock, this.state) : super(repaint: clock);

  final SceneClock clock;
  final AscentState state;

  static const _period = 1.7; // one step, seconds

  /// Where the boulder sits for a canvas [size] (for tap detection too).
  static (Offset, double) boulderAt(Size size) {
    final r = math.min(size.width * 0.43, size.height * 0.26);
    return (Offset(size.width * 0.5, size.height * 0.57), r);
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
    c.clipRect(Offset.zero & size);

    // Lightning: now and then, a gold bolt behind the ridge.
    final win = (t / 83).floor();
    final strikeAt = win * 83 + 20 + hash(win * 13) * 50;
    final since = t - strikeAt;
    final strikes = hash(win * 7 + 1) < 0.55;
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
    final full = Rect.fromLTWH(-10, -20, w + 20, h + 40);
    final horizonY = h * 0.345;

    final skyRect = Rect.fromLTRB(full.left, full.top, full.right, horizonY + 30);
    // The sun crosses low, between the timer and the ridge.
    final sunY = horizonY - h * 0.02 - h * 0.08 * math.sin(math.pi * state.day);
    paintSky(
      c,
      skyRect,
      sky,
      t,
      bodyAt: Offset(0.1 + 0.8 * state.day, (sunY - skyRect.top) / skyRect.height),
      bodyR: w * 0.05,
    );
    if (flash > 0) {
      c.drawRect(
        Rect.fromLTRB(full.left, full.top, full.right, horizonY),
        fill(fade(Vase.bone, flash * 0.22)),
      );
    }

    // Flat clouds drifting in the sky's middle band.
    final cloudCol = mix(sky.mid, sky.top, 0.55);
    for (var i = 0; i < 4; i++) {
      final cw = w * (0.32 + 0.3 * hash(i * 9));
      final x = ((hash(i * 3) * (w + cw) + t * (3 + 3 * hash(i * 5))) % (w + cw * 1.4)) - cw * 0.7;
      final y = h * (0.07 + 0.2 * hash(i * 11));
      final ch = cw * 0.09;
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, cw, ch), Radius.circular(ch / 2)),
        fill(cloudCol),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + cw * 0.18, y - ch * 0.7, cw * 0.5, ch),
          Radius.circular(ch / 2),
        ),
        fill(cloudCol),
      );
    }

    // The session's mountain, far off, with a gold mark where you are.
    {
      final footX = w * 0.1, summitX = w * 0.72, base = horizonY + 6, peak = horizonY - h * 0.11;
      final prof = state.plan.profile(48);
      c.drawPath(
        planMountain(prof, footX: footX, summitX: summitX, baseY: base, peakY: peak, backX: w * 0.96),
        fill(sky.far),
      );
      final at = planPoint(state.plan, state.day, footX: footX, summitX: summitX, baseY: base, peakY: peak);
      c.drawCircle(at, 4.5, fill(Vase.gold));
      c.drawCircle(at, 8, stroke(fade(Vase.gold, 0.5), 1.2));
    }

    // Ravens circling far off.
    for (var i = 0; i < 3; i++) {
      final a = t * (0.18 + 0.05 * i) + i * 2.1;
      final bx = w * (0.62 - 0.08 * i) + math.cos(a) * w * (0.18 + 0.05 * i);
      final by = horizonY - h * (0.07 + 0.02 * i) + math.sin(a) * h * 0.015;
      final flap = math.sin(t * 5 + i * 1.7) * 2.2;
      final bs = 5.5 - i * 0.8;
      c.drawPath(
        Path()
          ..moveTo(bx - bs, by - flap)
          ..lineTo(bx, by)
          ..lineTo(bx + bs, by - flap),
        stroke(sky.figure, 1.6),
      );
    }
    if (strikes && since > 0 && since < 0.35) {
      _bolt(c, Offset(w * (0.15 + 0.7 * hash(win * 3)), 0), horizonY - h * 0.05, win);
    }

    // The slope's geometry: rises toward the viewer; the ridge comes
    // closer as we climb.
    final ground = h * 0.95;
    double yAt(double z) => horizonY + (ground - horizonY) / z;
    double xAt(double x, double z) => w / 2 + x * (w * 0.32) / z;
    final ridgeZ = 30 - 26 * smooth(p);
    final ridgeY = yAt(ridgeZ);
    final slope = sky.figure;
    final incise = night ? fade(Vase.ink, 0.55) : fade(sky.low, 0.3);

    // Crags flanking the far end of the path (a step lighter than the
    // slope, so they read).
    final crag = mix(slope, sky.far, 0.45);
    for (final side in [-1.0, 1.0]) {
      final base = ridgeY + 8;
      final x0 = side < 0 ? full.left : full.right;
      final reach = w * (0.34 + 0.08 * p);
      final height = h * (0.05 + 0.05 * smooth(p));
      final path = Path()..moveTo(x0, base + h * 0.03);
      for (var k = 0; k <= 7; k++) {
        final f = k / 7;
        final hgt = height * (1 - f * f) * (0.55 + 0.45 * hash(k * 13 + (side < 0 ? 1 : 2)));
        path.lineTo(x0 - side * reach * f, base - hgt);
      }
      path
        ..lineTo(x0 - side * reach, base + 2)
        ..close();
      c.drawPath(path, fill(crag));
    }

    // The slope: one flat field of glaze.
    final ridge = Path()..moveTo(full.left, ridgeY + 8);
    for (var i = 0; i <= 12; i++) {
      ridge.lineTo(full.left + full.width * i / 12, ridgeY + (hash(i * 3 + 7) - 0.5) * 10);
    }
    ridge
      ..lineTo(full.right, full.bottom)
      ..lineTo(full.left, full.bottom)
      ..close();
    c.drawPath(ridge, fill(slope));

    // Incised lines: the path's edges, and contour lines coming toward us.
    final walked = this.walked(t);
    for (final edge in [-1.0, 1.0]) {
      c.drawLine(
        Offset(xAt(edge * 0.27, ridgeZ), ridgeY + 2),
        Offset(xAt(edge * 1.3, 0.9), yAt(0.9)),
        stroke(incise, 1.4),
      );
    }
    for (var k = 0; k < 16; k++) {
      final z = 0.9 + ((k * 1.1 - walked) % 17.6 + 17.6) % 17.6;
      if (z > ridgeZ) continue;
      final y = yAt(z);
      final half = 1.25 / z * (w * 0.32) * (0.6 + 0.3 * hash(k * 5));
      c.drawLine(
        Offset(w / 2 - half, y),
        Offset(w / 2 + half, y),
        stroke(fade(incise, 0.6), math.max(0.8, 2.2 / z)),
      );
    }

    // Ridge-top markers: a dead tree and a cairn, nearer as we climb.
    {
      final sc = (6 / ridgeZ).clamp(0.2, 1.4);
      final tx = xAt(4.2, ridgeZ), ty = ridgeY + 3;
      final trunkH = h * 0.11 * sc;
      final ink = crag;
      c.drawPath(taper(Offset(tx, ty), Offset(tx - trunkH * 0.1, ty - trunkH), 7 * sc, 2.5 * sc), fill(ink));
      for (final (f, ang, len) in [(0.55, -0.9, 0.45), (0.7, 0.7, 0.4), (0.85, -0.4, 0.3), (0.4, 1.1, 0.3)]) {
        final from = Offset(tx - trunkH * 0.1 * f, ty - trunkH * f);
        final to = from + Offset(math.sin(ang) * trunkH * len, -math.cos(ang) * trunkH * len);
        c.drawPath(taper(from, to, 3 * sc, 1.2 * sc), fill(ink));
      }
      final cx = xAt(-3.4, ridgeZ);
      for (var k = 0; k < 4; k++) {
        final r = (9 - k * 1.8) * sc;
        c.drawOval(
          Rect.fromCenter(
            center: Offset(cx + (k.isEven ? 1 : -1) * sc, ty - r * 0.7 - k * 8 * sc),
            width: r * 2.2,
            height: r * 1.3,
          ),
          fill(ink),
        );
      }
    }

    // Stones, tufts, shards and bones, coming toward us: flat shapes with
    // incised edges.
    final (bc, br) = boulderAt(size);
    final contactY = bc.dy + br * 0.92;
    final items = <(double z, double x, int i)>[];
    const depth = 14.0;
    for (var i = 0; i < 90; i++) {
      final z = 0.85 + ((hash(i * 17) * depth - walked) % depth + depth) % depth;
      if (z > ridgeZ) continue;
      final big = hash(i * 59) < 0.12;
      final x = big
          ? (hash(i * 23) < 0.5 ? -1.0 : 1.0) * (2.2 + hash(i * 61) * 2.5)
          : (hash(i * 23) - 0.5) * 8;
      items.add((z, x, i));
    }
    items.sort((a, b) => b.$1.compareTo(a.$1));
    final stone = mix(slope, sky.low, night ? 0.25 : 0.2);
    final lineCol = night ? Vase.ink : sky.low;
    void drawItem((double, double, int) it) {
      final (z, x, i) = it;
      final y = yAt(z);
      final sx = xAt(x, z);
      final s = (w * 0.05) / z;
      final big = hash(i * 59) < 0.12;
      final kind = hash(i * 41);
      final lw = math.max(0.7, s * 0.1);
      if (big) {
        final r = s * (2.2 + 1.6 * hash(i * 67));
        final rock = Path()
          ..moveTo(sx - r * 1.2, y)
          ..lineTo(sx - r * 1.0, y - r * 0.8)
          ..lineTo(sx - r * 0.3, y - r * 1.25)
          ..lineTo(sx + r * 0.6, y - r * 1.1)
          ..lineTo(sx + r * 1.2, y - r * 0.4)
          ..lineTo(sx + r * 1.15, y)
          ..close();
        c.drawPath(rock, fill(stone));
        c.drawPath(
          Path()
            ..moveTo(sx + r * 0.6, y - r * 1.1)
            ..lineTo(sx + r * 1.2, y - r * 0.4)
            ..lineTo(sx + r * 1.15, y)
            ..lineTo(sx + r * 0.3, y)
            ..close(),
          fill(slope),
        );
        c.drawPath(rock, stroke(fade(lineCol, 0.55), lw));
      } else if (kind < 0.4) {
        final rr = Rect.fromCenter(center: Offset(sx, y - s * 0.2), width: s * 2, height: s * 1.1);
        c.drawOval(rr, fill(stone));
        c.drawOval(rr, stroke(fade(lineCol, 0.4), lw));
      } else if (kind < 0.66) {
        final sway = math.sin(t * 1.3 + i) * s * 0.25;
        for (var k = -2; k <= 2; k++) {
          c.drawLine(
            Offset(sx + k * s * 0.2, y),
            Offset(sx + k * s * 0.45 + sway, y - s * (1.4 - k.abs() * 0.25)),
            stroke(fade(lineCol, 0.6), math.max(0.8, s * 0.12)),
          );
        }
      } else if (kind < 0.8) {
        // A shard of an old pot, terracotta with a black band.
        final r = Rect.fromCenter(center: Offset(sx, y), width: s * 1.8, height: s * 1.1);
        c.drawArc(r, 3.4, 1.8, true, fill(night ? Vase.clayLight : Vase.clay));
        c.drawArc(r.deflate(s * 0.18), 3.6, 1.2, false, stroke(Vase.ink, math.max(0.6, s * 0.12)));
      } else if (kind < 0.86) {
        final a = Offset(sx - s * 0.8, y), b = Offset(sx + s * 0.8, y - s * 0.2);
        c.drawLine(a, b, stroke(Vase.bone, math.max(0.8, s * 0.22)));
        c.drawCircle(a, s * 0.2, fill(Vase.bone));
        c.drawCircle(b, s * 0.2, fill(Vase.bone));
      } else {
        c.drawLine(
          Offset(sx - s * 1.5, y),
          Offset(sx + s * 1.2, y + s * 0.15),
          stroke(fade(lineCol, 0.4), lw),
        );
      }
    }

    for (final it in items) {
      if (yAt(it.$1) < contactY) drawItem(it);
    }

    // A hard shadow under the boulder.
    c.drawOval(
      Rect.fromCenter(center: Offset(bc.dx + br * 0.15, contactY), width: br * 2.1, height: br * 0.34),
      fill(night ? fade(Vase.ink, 0.5) : const Color(0xFF0C0908)),
    );
    final rollR = walked / (br / (w * 0.32)) * 0.9;
    flatBoulder(
      c,
      bc + Offset(0, -kick * 4),
      br,
      state.skin,
      roll: rollR,
      spin: math.sin(t * 0.3) * 0.05,
      light: Offset(-0.8 + 1.6 * state.day, -0.6),
    );
    if (flash > 0) c.drawCircle(bc, br, fill(fade(Vase.bone, flash * 0.15)));

    for (final it in items) {
      if (yAt(it.$1) >= contactY) drawItem(it);
    }

    // Weather: night rain, day dust; flat strokes.
    if (night) {
      final rain = stroke(fade(Vase.clayLight, 0.22), 1);
      for (var k = 0; k < 50; k++) {
        final speed = 520 + 200 * hash(k * 3);
        final x = (hash(k * 7) * (w + 80) + t * 60) % (w + 80) - 40;
        final y = (hash(k * 11) * h + t * speed) % (h + 40) - 20;
        c.drawLine(Offset(x, y), Offset(x - 4, y + 14), rain);
      }
    } else {
      for (var k = 0; k < 20; k++) {
        final x = (hash(k * 7) * (w + 60) + t * (30 + 25 * hash(k))) % (w + 60) - 30;
        final y = h * (0.45 + 0.5 * hash(k * 13)) + math.sin(t * 0.8 + k) * 14;
        c.drawCircle(Offset(x, y), 0.8 + 1.2 * hash(k * 5), fill(fade(Vase.bone, 0.3 + 0.2 * hash(k))));
      }
    }

    // The hands.
    final push = kick * 0.08 - slip * 0.1;
    for (final side in [-1, 1]) {
      final phase = (side < 0 ? step : -step) * state.motion + breathe * 0.5;
      final reach = 0.02 * phase + push;
      final palm = bc + Offset(side * br * 0.5, br * (0.32 - reach * 3));
      final elbow = Offset(w / 2 + side * w * 0.52, h * 1.08);
      _arm(c, elbow, palm, side, w, night);
    }

    c.restore();
  }

  void _bolt(Canvas c, Offset top, double bottom, int seed) {
    final path = Path()..moveTo(top.dx, top.dy);
    var x = top.dx, y = top.dy;
    var i = 0;
    while (y < bottom) {
      y += 14 + hash(seed * 50 + i) * 18;
      x += (hash(seed * 70 + i) - 0.5) * 34;
      path.lineTo(x, y);
      i++;
    }
    c.drawPath(path, stroke(Vase.gold, 4.5)..strokeJoin = StrokeJoin.miter);
    c.drawPath(path, stroke(Vase.bone, 1.4));
  }

  /// A forearm and hand: flat skin, a hard-edged shadow down one side, a
  /// black bracer with a gold band, everything outlined in ink.
  void _arm(Canvas c, Offset elbow, Offset palm, int side, double w, bool night) {
    const skin = Color(0xFFD69A6E), shade = Color(0xFFAD6E47), ink = Vase.ink;
    final dir = palm - elbow;
    final u = dir / dir.distance;
    final n = Offset(-u.dy, u.dx) * side.toDouble();
    final wrist = palm - u * (w * 0.05);
    final line = stroke(ink, 2);
    // Forearm, with its shadow side.
    final arm = taper(elbow, wrist, w * 0.24, w * 0.12);
    c.drawPath(arm, fill(skin));
    c.save();
    c.clipPath(arm);
    c.drawPath(taper(elbow - n * (w * 0.08), wrist - n * (w * 0.04), w * 0.12, w * 0.06), fill(shade));
    c.restore();
    c.drawPath(arm, line);
    // Bracer.
    final b0 = wrist - u * (w * 0.03), b1 = wrist - u * (w * 0.13);
    final bracer = taper(b1, b0, w * 0.155, w * 0.13);
    c.drawPath(bracer, fill(ink));
    final mid = Offset.lerp(b1, b0, 0.5)!;
    c.drawLine(mid + n * (w * 0.068), mid - n * (w * 0.068), stroke(Vase.gold, 2.2));
    c.drawLine(b1 + n * (w * 0.074), b1 - n * (w * 0.074), stroke(fade(Vase.gold, 0.6), 1));
    // Hand.
    c.save();
    c.translate(wrist.dx, wrist.dy);
    c.rotate(math.atan2(u.dy, u.dx) + math.pi / 2);
    final s = w * 0.0118;
    final hand = Path()
      ..moveTo(-5 * s, 0.5 * s)
      ..cubicTo(-7.6 * s, -2 * s, -8.6 * s, -6.5 * s, -7.4 * s, -9.6 * s)
      ..quadraticBezierTo(0, -11.6 * s, 7 * s, -9.8 * s)
      ..cubicTo(8.2 * s, -6.5 * s, 7.4 * s, -2 * s, 5 * s, 0.5 * s)
      ..quadraticBezierTo(0, 1.6 * s, -5 * s, 0.5 * s)
      ..close();
    const fingers = [(-5.4, 7.6, -0.16), (-1.8, 9.0, -0.05), (1.8, 8.6, 0.05), (5.2, 6.8, 0.15)];
    final fl = stroke(ink, 1.5);
    for (final f in fingers) {
      final base = Offset(f.$1 * s * side, -9 * s);
      final tip = base + Offset(math.sin(f.$3 * side) * f.$2 * s, -math.cos(f.$3) * f.$2 * s);
      final finger = taper(base, tip, 3.6 * s, 3.0 * s);
      c.drawPath(finger, fill(f.$1 * side > 3 ? shade : skin));
      c.drawPath(finger, fl);
      final crease = Offset.lerp(base, tip, 0.5)!;
      c.drawLine(crease - Offset(s, 0), crease + Offset(s, 0), stroke(fade(ink, 0.6), 1));
    }
    final tb = Offset(-5.5 * s * side, -3 * s);
    final thumb = taper(tb, tb + Offset(-5.5 * s * side, -4.5 * s), 4 * s, 3 * s);
    c.drawPath(thumb, fill(skin));
    c.drawPath(thumb, fl);
    c.drawPath(hand, fill(skin));
    c.save();
    c.clipPath(hand);
    c.drawRect(
      Rect.fromLTRB(side > 0 ? 2.5 * s : -9 * s, -12 * s, side > 0 ? 9 * s : -2.5 * s, 2 * s),
      fill(shade),
    );
    c.restore();
    c.drawPath(hand, stroke(ink, 1.8));
    for (final f in fingers) {
      c.drawLine(
        Offset(f.$1 * s * side * 0.5, -2.5 * s),
        Offset(f.$1 * s * side * 0.9, -7 * s),
        stroke(fade(ink, 0.35), 1),
      );
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant AscentPainter old) => true;
}
