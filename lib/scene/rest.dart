import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import '../core/laurels.dart';
import '../core/plan.dart';
import 'clock.dart';
import 'kit.dart';
import 'vase.dart';

/// The valley: Sisyphus sits against the boulder at the foot of the
/// mountain (the session's own, with a gold mark where you are). An olive
/// tree, sheep, a small temple, an owl on a broken column. Flat, like a
/// vase: black-figure by day, red-figure at night.
class RestPainter extends CustomPainter {
  RestPainter(
    this.clock, {
    required this.dark,
    this.owlAt = -100,
    this.skin = granite,
    this.longRest = false,
    this.plan,
    this.day = 0,
  }) : super(repaint: clock);

  /// The boulder's stone.
  final Skin skin;

  /// A long rest: a campfire burns by the stream.
  final bool longRest;

  final SceneClock clock;
  final bool dark;

  /// Clock time the owl was last tapped (it ruffles).
  final double owlAt;

  /// The session's plan, and how far through it (0..1).
  final Plan? plan;
  final double day;

  /// The size things are drawn at: the width, or less on a wide screen.
  static double unit(Size s) => math.min(s.width, s.height * 0.55);

  static Rect owlRect(Size s) => Rect.fromCenter(
    center: Offset(s.width * 0.17, s.height * 0.56),
    width: unit(s) * 0.16,
    height: unit(s) * 0.18,
  );

  @override
  void paint(Canvas c, Size size) {
    final t = clock.t;
    final w = size.width, h = size.height;
    final horizon = h * 0.52;
    final un = unit(size);
    final sky = Sky.at(day, night: dark);
    c.clipRect(Offset.zero & size);
    final fig = sky.figure;
    final floor = dark ? Vase.nightSoft : Vase.clayDeep;
    final floorNear = dark ? const Color(0xFF1B1311) : const Color(0xFF8E3F22);
    final incise = dark ? fade(Vase.clay, 0.35) : fade(Vase.ink, 0.35);

    // The sun crosses beyond the peak, below the timer.
    final sunY = horizon - h * 0.2 - h * 0.07 * math.sin(math.pi * day);
    paintSky(
      c,
      Rect.fromLTWH(0, 0, w, horizon + 4),
      sky,
      t,
      bodyAt: Offset(0.76 + 0.18 * day, sunY / (horizon + 4)),
      bodyR: un * 0.05,
      clear: [Rect.fromLTWH(0, 0, w, h * 0.25)],
    );

    // Slow flat clouds.
    final cloudCol = mix(sky.mid, sky.top, 0.5);
    for (var i = 0; i < 3; i++) {
      final cw = w * (0.3 + 0.25 * hash(i * 19));
      final x = ((hash(i * 7) * (w + cw) + t * (2 + 2 * hash(i))) % (w + cw * 1.4)) - cw * 0.7;
      final y = h * (0.08 + 0.14 * hash(i * 13));
      final ch = cw * 0.085;
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, cw, ch), Radius.circular(ch / 2)),
        fill(cloudCol),
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + cw * 0.3, y - ch * 0.7, cw * 0.45, ch),
          Radius.circular(ch / 2),
        ),
        fill(cloudCol),
      );
    }

    // Far hills.
    final hills = Path()..moveTo(0, horizon);
    for (var i = 0; i <= 8; i++) {
      final x = w * i / 8;
      hills.quadraticBezierTo(x - w / 16, horizon - h * (0.03 + 0.03 * hash(i * 5)), x, horizon - h * 0.015);
    }
    hills
      ..lineTo(w, horizon + 2)
      ..lineTo(0, horizon + 2)
      ..close();
    c.drawPath(hills, fill(sky.far));

    // The mountain: the session's plan, the gold mark where you are.
    final pl = plan ?? Plan.standard;
    final footX = w * 0.02, summitX = w * 0.6, peakY = h * 0.25, base = horizon + 2;
    final prof = pl.profile(56, seed: 5);
    c.drawPath(
      planMountain(prof, footX: footX, summitX: summitX, baseY: base, peakY: peakY, backX: w * 0.98),
      fill(fig),
    );
    inciseMountain(
      c,
      prof,
      footX: footX,
      summitX: summitX,
      baseY: base,
      peakY: peakY,
      color: fade(sky.low, 0.45),
    );
    final at = planPoint(pl, day, footX: footX, summitX: summitX, baseY: base, peakY: peakY);
    c.drawCircle(at, 4.5, fill(Vase.gold));
    c.drawCircle(at, 8, stroke(fade(Vase.gold, 0.5), 1.2));

    // A small temple on the right, black-figure.
    _temple(c, Offset(w * 0.84, horizon - h * 0.01), un * 0.2, fig, sky.low);

    // The meadow: two flat bands of floor.
    c.drawRect(Rect.fromLTRB(0, horizon, w, h), fill(floor));
    c.drawRect(Rect.fromLTRB(0, h * 0.8, w, h), fill(floorNear));
    keyBand(c, Rect.fromLTWH(0, h * 0.8 - 7, w, 14), fade(dark ? Vase.clay : Vase.ink, 0.35), unit: 2.6);

    // The stream, winding toward us, with ripples drifting.
    final water = dark ? const Color(0xFF3A2A25) : mix(sky.low, Vase.bone, 0.25);
    final stream = Path();
    const n = 20;
    final left = <Offset>[], right = <Offset>[];
    for (var k = 0; k <= n; k++) {
      final u = k / n;
      final y = horizon + (h * 0.8 - horizon) * u;
      final x = w * (0.55 + 0.12 * math.sin(u * 4.2 + 0.6) - 0.06 * u);
      final hw = w * (0.006 + 0.05 * u * u);
      left.add(Offset(x - hw, y));
      right.add(Offset(x + hw, y));
    }
    stream.moveTo(left.first.dx, left.first.dy);
    for (final q in left.skip(1)) {
      stream.lineTo(q.dx, q.dy);
    }
    for (final q in right.reversed) {
      stream.lineTo(q.dx, q.dy);
    }
    stream.close();
    c.drawPath(stream, fill(water));
    for (var k = 0; k < 8; k++) {
      final u = ((k / 8) + t * 0.02) % 1.0;
      final i = (u * n).floor().clamp(0, n - 1);
      final a = Offset.lerp(left[i], right[i], 0.3)!, b = Offset.lerp(left[i], right[i], 0.7)!;
      c.drawLine(a, b, stroke(fade(dark ? Vase.clay : Vase.bone, 0.45), 1 + u * 1.5));
    }

    // Sheep grazing, drifting slowly across the far meadow.
    for (var i = 0; i < 3; i++) {
      final x = w * (0.62 + 0.13 * i) + math.sin(t * 0.05 + i * 2) * w * 0.03;
      final y = horizon + h * (0.035 + 0.025 * i);
      _sheep(c, Offset(x, y), un * (0.016 + 0.003 * i), t + i * 3, facingLeft: i.isOdd);
    }

    // The olive tree.
    _olive(c, Offset(w * 0.8, h * 0.74), un * 0.3, fig, floor, t);

    // Broken column with the owl.
    final owl = owlRect(size);
    final perch = Offset(owl.center.dx, owl.bottom - owl.height * 0.02);
    final colW = owl.width * 0.62;
    final colBase = h * 0.76;
    final shaft = Rect.fromLTRB(perch.dx - colW / 2, perch.dy + colW * 0.24, perch.dx + colW / 2, colBase);
    c.drawRect(shaft, fill(fig));
    for (var k = 1; k < 4; k++) {
      final x = shaft.left + shaft.width * k / 4;
      c.drawLine(Offset(x, shaft.top + 4), Offset(x, shaft.bottom - 4), stroke(incise, 1.2));
    }
    // Broken top and a base.
    c.drawPath(
      Path()
        ..moveTo(shaft.left - colW * 0.1, shaft.top)
        ..lineTo(shaft.left - colW * 0.1, perch.dy + colW * 0.06)
        ..lineTo(shaft.center.dx - colW * 0.1, perch.dy)
        ..lineTo(shaft.center.dx + colW * 0.1, perch.dy + colW * 0.12)
        ..lineTo(shaft.right + colW * 0.1, perch.dy + colW * 0.02)
        ..lineTo(shaft.right + colW * 0.1, shaft.top)
        ..close(),
      fill(fig),
    );
    c.drawRect(
      Rect.fromLTRB(shaft.left - colW * 0.16, colBase - colW * 0.16, shaft.right + colW * 0.16, colBase),
      fill(fig),
    );
    _owl(c, perch, owl.width, t, fig);

    // Sisyphus sitting against his stone, looking out at the mountain.
    final box = Rect.fromLTWH(w * 0.45 - un * 0.15, h * 0.8 - un * 0.3 * 0.985, un * 0.3, un * 0.3);
    final breath = math.sin(t * 1.1);
    final shapes = sitter(breathe: breath);
    final u = box.width / 100;
    flatBoulder(c, box.topLeft + Offset(72 * u, 66 * u), 32 * u, skin, light: const Offset(-0.7, -0.5));
    paintShapes(c, shapes, box, fig, from: 1);
    // The eye, a bone dot.
    final head = shapes[1] as Disc;
    c.drawCircle(
      box.topLeft + Offset((head.x - 2.6) * u, (head.y - 0.6) * u),
      0.9 * u,
      fill(dark ? Vase.ink : Vase.bone),
    );

    // A long rest: a fire burns by the stream.
    if (longRest) _fire(c, Offset(w * 0.45 + un * 0.23, h * 0.785), un * 0.045, t);

    // Birds by day, fireflies at night.
    if (dark) {
      for (var k = 0; k < 14; k++) {
        final x = w * hash(k * 7) + math.sin(t * 0.4 + k) * 20;
        final y = horizon + h * 0.3 * hash(k * 11) + math.cos(t * 0.5 + k * 2) * 12;
        final glow = 0.5 + 0.5 * math.sin(t * 2 + k * 1.7);
        c.drawCircle(Offset(x, y), 1.6, fill(fade(Vase.gold, 0.25 + 0.75 * glow)));
      }
    } else {
      for (var i = 0; i < 3; i++) {
        final bx = (w * (0.2 + 0.3 * i) + t * (12 + 4 * i)) % (w + 40) - 20;
        final by = h * (0.2 + 0.05 * i) + math.sin(t * 0.7 + i) * 8;
        final flap = math.sin(t * 6 + i) * 2.5;
        c.drawPath(
          Path()
            ..moveTo(bx - 6, by - flap)
            ..lineTo(bx, by)
            ..lineTo(bx + 6, by - flap),
          stroke(fig, 1.6),
        );
      }
    }

    // Foreground grass and poppies, swaying.
    final grass = dark ? fade(Vase.clay, 0.5) : fade(Vase.ink, 0.45);
    for (var k = 0; k < 34; k++) {
      final x = w * hash(k * 31);
      final y = h * (0.84 + 0.15 * hash(k * 37));
      final sway = math.sin(t * 1.2 + k) * 3;
      final len = h * (0.02 + 0.02 * hash(k * 41));
      c.drawLine(Offset(x, y), Offset(x + sway, y - len), stroke(grass, 1.4));
      c.drawLine(Offset(x + 3, y), Offset(x + 5 + sway, y - len * 0.7), stroke(grass, 1.2));
      if (k % 4 == 0) {
        c.drawCircle(
          Offset(x + sway, y - len),
          3.2,
          fill(k % 8 == 0 ? Vase.gold : (dark ? Vase.clayLight : Vase.clay)),
        );
      }
    }
  }

  void _temple(Canvas c, Offset base, double tw, Color col, Color gap) {
    final th = tw * 0.5;
    final stylo = Rect.fromLTWH(base.dx - tw / 2, base.dy - th * 0.12, tw, th * 0.12);
    c.drawRect(stylo, fill(col));
    final top = base.dy - th * 0.78;
    c.drawRect(Rect.fromLTWH(base.dx - tw / 2, top, tw, th * 0.12), fill(col));
    c.drawPath(
      Path()
        ..moveTo(base.dx - tw * 0.54, top)
        ..lineTo(base.dx, top - th * 0.26)
        ..lineTo(base.dx + tw * 0.54, top)
        ..close(),
      fill(col),
    );
    for (var k = 0; k < 5; k++) {
      final x = base.dx - tw / 2 + tw * (0.06 + 0.22 * k);
      c.drawRect(Rect.fromLTRB(x, top + th * 0.1, x + tw * 0.07, stylo.top), fill(col));
    }
  }

  void _olive(Canvas c, Offset root, double size, Color col, Color floor, double t) {
    final s = size / 100;
    // Twisted trunk.
    c.drawPath(
      Path()
        ..moveTo(root.dx - 6 * s, root.dy)
        ..quadraticBezierTo(root.dx + 6 * s, root.dy - 30 * s, root.dx - 4 * s, root.dy - 52 * s)
        ..lineTo(root.dx + 4 * s, root.dy - 54 * s)
        ..quadraticBezierTo(root.dx + 14 * s, root.dy - 30 * s, root.dx + 7 * s, root.dy)
        ..close(),
      fill(col),
    );
    c.drawLine(root + Offset(-2 * s, -56 * s), root + Offset(-22 * s, -70 * s), stroke(col, 4 * s));
    c.drawLine(root + Offset(2 * s, -56 * s), root + Offset(20 * s, -74 * s), stroke(col, 4 * s));
    // Leaves: flat almonds in clusters, the tips stirring.
    for (var k = 0; k < 46; k++) {
      final a = hash(k * 13) * math.pi * 2;
      final r = 30 * s * math.sqrt(hash(k * 17));
      final ctr = root + Offset(math.cos(a) * r * 1.4, -72 * s + math.sin(a) * r * 0.7);
      final ang = hash(k * 19) * math.pi + math.sin(t * 0.8 + k) * 0.06;
      c.save();
      c.translate(ctr.dx, ctr.dy);
      c.rotate(ang);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: 12 * s, height: 4 * s), fill(col));
      c.restore();
    }
    // Olives.
    for (var k = 0; k < 7; k++) {
      final a = hash(k * 23 + 3) * math.pi * 2;
      c.drawCircle(
        root + Offset(math.cos(a) * 28 * s, -70 * s + math.sin(a) * 14 * s),
        1.6 * s,
        fill(Vase.gold),
      );
    }
  }

  void _sheep(Canvas c, Offset at, double s, double t, {bool facingLeft = false}) {
    final d = facingLeft ? -1.0 : 1.0;
    final graze = (math.sin(t * 0.6) + 1) / 2;
    final wool = dark ? Vase.clayLight : Vase.bone;
    final ink = dark ? Vase.ink : Vase.ink;
    for (final lx in [-1.6, -0.6, 0.6, 1.6]) {
      c.drawLine(at + Offset(lx * s, 0), at + Offset(lx * s, s * 1.6), stroke(ink, s * 0.45));
    }
    c.drawOval(Rect.fromCenter(center: at, width: s * 5, height: s * 3), fill(wool));
    c.drawOval(Rect.fromCenter(center: at, width: s * 5, height: s * 3), stroke(ink, s * 0.25));
    final head = at + Offset(d * s * 2.8, -s * 0.6 + graze * s * 1.6);
    c.drawOval(Rect.fromCenter(center: head, width: s * 1.9, height: s * 1.3), fill(ink));
  }

  void _fire(Canvas c, Offset at, double s, double t) {
    // Stones and crossed logs.
    for (var k = 0; k < 6; k++) {
      final a = k / 6 * math.pi;
      c.drawOval(
        Rect.fromCenter(
          center: at + Offset(math.cos(a) * s * 1.2, s * 0.2 + math.sin(a) * s * 0.15),
          width: s * 0.5,
          height: s * 0.35,
        ),
        fill(dark ? Vase.clay : Vase.ink),
      );
    }
    c.drawLine(at + Offset(-s, s * 0.1), at + Offset(s, -s * 0.2), stroke(Vase.ink, s * 0.25));
    c.drawLine(at + Offset(-s, -s * 0.2), at + Offset(s, s * 0.1), stroke(Vase.ink, s * 0.25));
    // Flames: flat tongues in gold and clay, flickering.
    for (var k = 0; k < 3; k++) {
      final fh = s * (1.8 - k * 0.4) * (0.85 + 0.15 * math.sin(t * (9 + k * 3) + k));
      final fw = s * (0.9 - k * 0.2);
      final x = at.dx + math.sin(t * 5 + k) * s * 0.1;
      c.drawPath(
        Path()
          ..moveTo(x - fw, at.dy)
          ..quadraticBezierTo(x - fw * 0.6, at.dy - fh * 0.6, x, at.dy - fh)
          ..quadraticBezierTo(x + fw * 0.6, at.dy - fh * 0.6, x + fw, at.dy)
          ..close(),
        fill([Vase.clay, Vase.gold, Vase.bone][k]),
      );
    }
    // Sparks.
    for (var k = 0; k < 5; k++) {
      final life = (t * 0.7 + k / 5) % 1.0;
      c.drawCircle(
        at + Offset(math.sin(k * 2.0 + t) * s * 0.6, -s * 2 - life * s * 3),
        1.4 * (1 - life),
        fill(fade(Vase.gold, 1 - life)),
      );
    }
  }

  void _owl(Canvas c, Offset perch, double cw, double t, Color col) {
    final s = cw * 0.09;
    final ruffle = math.max(0.0, 1 - (t - owlAt) / 0.8);
    final bob = math.sin((t - owlAt) * 20) * ruffle * s * 0.6;
    final body = perch + Offset(0, -s * 4.2 + bob);
    final cut = dark ? Vase.ink : Vase.clayLight;
    c.drawOval(Rect.fromCenter(center: body, width: s * 6.2 * (1 + ruffle * 0.15), height: s * 8), fill(col));
    // Incised breast feathers.
    for (var k = 0; k < 3; k++) {
      for (final dx in [-0.9, 0.9]) {
        c.drawArc(
          Rect.fromCenter(
            center: body + Offset(dx * s, s * (0.4 + k * 1.3)),
            width: s * 1.4,
            height: s * 0.9,
          ),
          0.2,
          2.7,
          false,
          stroke(fade(cut, 0.8), s * 0.22),
        );
      }
    }
    final head = body + Offset(0, -s * 4.4);
    c.drawOval(Rect.fromCenter(center: head, width: s * 5.6, height: s * 4.4), fill(col));
    for (final d in [-1.0, 1.0]) {
      c.drawPath(
        Path()
          ..moveTo(head.dx + d * s * 1.4, head.dy - s * 1.6)
          ..lineTo(head.dx + d * s * 2.6, head.dy - s * 3.2)
          ..lineTo(head.dx + d * s * 2.6, head.dy - s * 1.2)
          ..close(),
        fill(col),
      );
    }
    // Eyes: bone rings, gold irises; blink every few seconds.
    final blink = (t % 4.3) < 0.14 || ruffle > 0.5;
    for (final d in [-1.0, 1.0]) {
      final e = head + Offset(d * s * 1.25, -s * 0.1);
      c.drawCircle(e, s * 1.15, fill(Vase.bone));
      if (blink) {
        c.drawLine(e - Offset(s * 0.7, 0), e + Offset(s * 0.7, 0), stroke(Vase.ink, s * 0.35));
      } else {
        c.drawCircle(e, s * 0.75, fill(Vase.gold));
        c.drawCircle(e, s * 0.38, fill(Vase.ink));
      }
    }
    c.drawPath(
      Path()
        ..moveTo(head.dx - s * 0.4, head.dy + s * 0.6)
        ..lineTo(head.dx + s * 0.4, head.dy + s * 0.6)
        ..lineTo(head.dx, head.dy + s * 1.5)
        ..close(),
      fill(Vase.gold),
    );
  }

  @override
  bool shouldRepaint(covariant RestPainter old) =>
      old.dark != dark || old.owlAt != owlAt || old.skin.id != skin.id || old.day != day || old.plan != plan;
}
