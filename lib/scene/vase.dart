import 'dart:math' as math;
import 'dart:ui';

import '../core/laurels.dart';
import '../core/plan.dart';
import 'kit.dart';

/// The painted world: every scene is a flat vase painting in a few tones.
/// By day it's black-figure (dark figures on a terracotta sky); at night
/// red-figure (terracotta figures on black). Line work is "incised": thin
/// lines in the ground colour cut through a shape.
abstract final class Vase {
  static const clay = Color(0xFFC9683E);
  static const clayLight = Color(0xFFDC8B5B);
  static const clayDeep = Color(0xFFA14B2A);
  static const ink = Color(0xFF1D1613);
  static const inkSoft = Color(0xFF30231D);
  static const bone = Color(0xFFF0E3C9);
  static const gold = Color(0xFFE2AE4A);
  static const night = Color(0xFF130E0E);
  static const nightSoft = Color(0xFF241917);
}

/// The sky at a point of the session: dawn at the start, high noon, dusk,
/// first stars at the summit. At night it stays dark and the moon crosses.
class Sky {
  const Sky._({
    required this.top,
    required this.mid,
    required this.low,
    required this.figure,
    required this.far,
    required this.text,
    required this.body,
    required this.stars,
    required this.moon,
    required this.night,
    required this.u,
  });

  /// The three bands, top to horizon.
  final Color top, mid, low;

  /// Mountains and figures (black glaze by day, terracotta at night).
  final Color figure;

  /// Distant ranges.
  final Color far;

  /// Text that reads on this sky.
  final Color text;

  /// The sun or the moon.
  final Color body;
  final double stars;
  final bool moon, night;

  /// Where in the session (0..1).
  final double u;

  static const _day = [
    // u, top, mid, low, body
    (0.0, Color(0xFFB4704F), Color(0xFFD69468), Color(0xFFECC193), Color(0xFFF7E0B0)),
    (0.4, Color(0xFFB65634), Color(0xFFC9683E), Color(0xFFD98150), Color(0xFFF0E3C9)),
    (0.76, Color(0xFF773125), Color(0xFFA6472B), Color(0xFFD37A3E), Color(0xFFEBB14C)),
    (1.0, Color(0xFF2A191B), Color(0xFF4C2521), Color(0xFF853F29), Color(0xFFF0E3C9)),
  ];

  factory Sky.at(double u, {required bool night}) {
    u = u.clamp(0.0, 1.0);
    if (night) {
      // A little warmth creeps into the horizon toward the summit.
      final warm = smooth((u - 0.7) / 0.3) * 0.35;
      return Sky._(
        top: Vase.night,
        mid: const Color(0xFF1B1414),
        low: mix(const Color(0xFF281C19), const Color(0xFF4A2619), warm),
        figure: Vase.clay,
        far: const Color(0xFF3C2820),
        text: Vase.bone,
        body: Vase.bone,
        stars: 1,
        moon: true,
        night: true,
        u: u,
      );
    }
    var i = 0;
    while (i < _day.length - 2 && u > _day[i + 1].$1) {
      i++;
    }
    final a = _day[i], b = _day[i + 1];
    final f = smooth((u - a.$1) / (b.$1 - a.$1));
    final mid = mix(a.$3, b.$3, f);
    return Sky._(
      top: mix(a.$2, b.$2, f),
      mid: mid,
      low: mix(a.$4, b.$4, f),
      figure: Vase.ink,
      far: mix(mid, Vase.ink, 0.34),
      text: _readable(mix(a.$2, b.$2, f)),
      body: mix(a.$5, b.$5, f),
      stars: smooth((u - 0.84) / 0.16),
      moon: u > 0.93,
      night: false,
      u: u,
    );
  }

  /// Ink or bone, whichever reads better on [bg].
  static Color _readable(Color bg) {
    final l = bg.computeLuminance();
    double ratio(Color fg) {
      final f = fg.computeLuminance();
      return (math.max(f, l) + 0.05) / (math.min(f, l) + 0.05);
    }

    return ratio(Vase.ink) >= ratio(Vase.bone) ? Vase.ink : Vase.bone;
  }

  /// Home: the sky at the height of the day (night: the dark one).
  factory Sky.home({required bool night}) => Sky.at(0.4, night: night);

  /// The colour at the screen's top edge.
  Color get edge => top;

  /// Where the sun / moon is across the session, as a fraction of the sky.
  Offset get bodyAt => Offset(0.14 + 0.72 * u, 0.78 - 0.56 * math.sin(math.pi * u));
}

/// Flat sky in three hard-edged bands over [r], stars, and the sun or moon
/// at [bodyAt] (fraction of [r]) with radius [bodyR] (pixels).
void paintSky(Canvas c, Rect r, Sky s, double t, {Offset? bodyAt, double? bodyR, bool still = false}) {
  final b = HomeLayout.bands;
  final y1 = r.top + r.height * b[1], y2 = r.top + r.height * b[2];
  c.drawRect(Rect.fromLTRB(r.left, r.top, r.right, y1 + 0.5), fill(s.top));
  c.drawRect(Rect.fromLTRB(r.left, y1, r.right, y2 + 0.5), fill(s.mid));
  c.drawRect(Rect.fromLTRB(r.left, y2, r.right, r.bottom), fill(s.low));
  if (s.stars > 0) {
    final p = Paint();
    for (var i = 0; i < 48; i++) {
      final x = r.left + hash(3000 + i) * r.width;
      final y = r.top + math.pow(hash(4000 + i), 1.5) * r.height * 0.8;
      final tw = still ? 0.8 : 0.6 + 0.4 * math.sin(t * (0.5 + hash(i) * 1.2) + i);
      p.color = fade(Vase.bone, s.stars * tw * (0.4 + 0.6 * hash(i * 31)));
      final size = 0.7 + hash(5000 + i) * 1.2;
      if (i % 9 == 0) {
        // A few four-point stars, as painted.
        final at = Offset(x, y);
        c.drawLine(at - Offset(size * 2.2, 0), at + Offset(size * 2.2, 0), stroke(p.color, 0.8));
        c.drawLine(at - Offset(0, size * 2.2), at + Offset(0, size * 2.2), stroke(p.color, 0.8));
      } else {
        c.drawCircle(Offset(x, y), size, p);
      }
    }
  }
  final at = bodyAt ?? s.bodyAt;
  final ctr = Offset(r.left + at.dx * r.width, r.top + at.dy * r.height);
  final rad = bodyR ?? r.width * 0.06;
  if (s.moon) {
    c.drawCircle(ctr, rad * 0.8, fill(s.body));
    final behind = ctr.dy < y1 ? s.top : (ctr.dy < y2 ? s.mid : s.low);
    c.drawCircle(ctr + Offset(rad * 0.36, -rad * 0.14), rad * 0.72, fill(behind));
  } else {
    c.drawCircle(ctr, rad, fill(s.body));
    // An incised ring, as on a painted sun.
    c.drawCircle(ctr, rad * 0.74, stroke(fade(s.mid, 0.55), math.max(1, rad * 0.05)));
  }
}

/// The plan mountain. [profile] is heights (0..1) from the foot at
/// [footX] to the summit at [summitX]; [baseY] is the ground and [peakY]
/// the summit's height. Its far side comes down to [backX]. Returns the
/// outline.
Path planMountain(
  List<double> profile, {
  required double footX,
  required double summitX,
  required double baseY,
  required double peakY,
  required double backX,
}) {
  final n = profile.length - 1;
  final path = Path()..moveTo(footX - (summitX - footX) * 0.04, baseY);
  for (var k = 0; k <= n; k++) {
    final x = footX + (summitX - footX) * k / n;
    final y = baseY - (baseY - peakY) * profile[k];
    path.lineTo(x, y);
  }
  // The far side: steeper, a couple of shoulders.
  final drop = baseY - peakY;
  const back = [(0.18, 0.12), (0.34, 0.38), (0.5, 0.46), (0.72, 0.74), (1.0, 1.0)];
  for (final (fx, fy) in back) {
    path.lineTo(summitX + (backX - summitX) * fx, peakY + drop * fy);
  }
  path
    ..lineTo(backX, baseY + 2)
    ..lineTo(footX - (summitX - footX) * 0.04, baseY + 2)
    ..close();
  return path;
}

/// A point on the plan mountain's face at time fraction [u].
Offset planPoint(
  Plan plan,
  double u, {
  required double footX,
  required double summitX,
  required double baseY,
  required double peakY,
}) => Offset(footX + (summitX - footX) * u, baseY - (baseY - peakY) * plan.heightAt(u));

/// Incised line work on the mountain: a line just inside the face, and
/// ticks where the rests are.
void inciseMountain(
  Canvas c,
  List<double> profile, {
  required double footX,
  required double summitX,
  required double baseY,
  required double peakY,
  required Color color,
  double width = 1.2,
}) {
  final n = profile.length - 1;
  final inset = (baseY - peakY) * 0.06;
  final line = Path();
  var started = false;
  for (var k = 2; k <= n - 1; k++) {
    final x = footX + (summitX - footX) * k / n;
    final y = baseY - (baseY - peakY) * profile[k] + inset;
    if (y > baseY - inset * 0.5) continue;
    started ? line.lineTo(x, y) : line.moveTo(x, y);
    started = true;
  }
  c.drawPath(line, stroke(color, width));
}

/// Shapes from plan.dart drawn into [box] (100 units wide), mirrored with
/// [flip]. [from] skips the first few (the boulder is drawn on its own).
void paintShapes(Canvas c, List<Shape> shapes, Rect box, Color color, {bool flip = false, int from = 0}) {
  final s = box.width / 100;
  Offset at(double x, double y) => Offset(box.left + (flip ? 100 - x : x) * s, box.top + y * s);
  final p = fill(color);
  for (var i = from; i < shapes.length; i++) {
    switch (shapes[i]) {
      case Disc(:final x, :final y, :final r):
        c.drawCircle(at(x, y), r * s, p);
      case Poly(:final points):
        if (points.length < 3) continue;
        final path = Path()..moveTo(at(points[0].$1, points[0].$2).dx, at(points[0].$1, points[0].$2).dy);
        for (final q in points.skip(1)) {
          final o = at(q.$1, q.$2);
          path.lineTo(o.dx, o.dy);
        }
        c.drawPath(path..close(), p);
    }
  }
}

/// The boulder, flat: its stone, a hard-edged shadow on the side away
/// from [light], a lit sliver, speckles turning with [roll], an incised
/// outline.
void flatBoulder(
  Canvas c,
  Offset center,
  double r,
  Skin skin, {
  double roll = 0,
  Offset light = const Offset(-0.5, -0.6),
  Color outline = Vase.ink,
  double spin = 0,
}) {
  final rect = Rect.fromCircle(center: center, radius: r);
  final disc = Path()..addOval(rect);
  c.drawCircle(center, r, fill(skin.base));
  c.save();
  c.clipPath(disc);
  // Shadow: the disc minus a copy moved toward the light.
  final lightDir = light / light.distance;
  c.drawPath(
    Path.combine(
      PathOperation.difference,
      disc,
      Path()..addOval(Rect.fromCircle(center: center + lightDir * (r * 0.42), radius: r * 1.05)),
    ),
    fill(skin.shade),
  );
  // Lit sliver.
  c.drawPath(
    Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: center + lightDir * (r * 0.38), radius: r * 0.5)),
      Path()..addOval(Rect.fromCircle(center: center + lightDir * (r * 0.26), radius: r * 0.5)),
    ),
    fill(skin.lit),
  );
  // Speckles or veins, turning with the roll.
  final cr = math.cos(roll), sr = math.sin(roll);
  final cs = math.cos(spin), ss = math.sin(spin);
  Offset? onSphere(double lat, double lon) {
    final x = math.cos(lat) * math.sin(lon);
    final y = math.sin(lat);
    final z = math.cos(lat) * math.cos(lon);
    final y2 = y * cr + z * sr;
    final z2 = -y * sr + z * cr;
    if (z2 <= 0.08) return null;
    return center + Offset((x * cs - y2 * ss) * r, -(x * ss + y2 * cs) * r);
  }

  if (skin.veined) {
    for (var k = 0; k < 5; k++) {
      final lat0 = (hash(77 + k * 31) - 0.5) * 2.2;
      final lon0 = hash(99 + k * 37) * math.pi * 2;
      final path = Path();
      var started = false;
      for (var j = 0; j < 20; j++) {
        final pt = onSphere(lat0 + math.sin(j * 0.6 + k) * 0.22, lon0 + j * 0.13);
        if (pt == null) {
          started = false;
          continue;
        }
        started ? path.lineTo(pt.dx, pt.dy) : path.moveTo(pt.dx, pt.dy);
        started = true;
      }
      c.drawPath(path, stroke(fade(skin.shade, 0.6), r * 0.012));
    }
  } else {
    final dots = Paint();
    for (var i = 0; i < (skin.metal ? 10 : 30); i++) {
      final pt = onSphere(math.asin(hash(1100 + i) * 2 - 1), hash(1200 + i) * math.pi * 2);
      if (pt == null) continue;
      final size = r * (0.025 + 0.06 * hash(1300 + i));
      dots.color = hash(1400 + i) < 0.6 ? skin.shade : skin.lit;
      c.drawCircle(pt, size, dots);
    }
  }
  // Two cracks, incised.
  for (var k = 0; k < 2; k++) {
    final lat0 = (hash(11 + k * 17) - 0.5) * 1.6;
    final lon0 = hash(11 + k * 29) * math.pi * 2;
    final path = Path();
    var started = false;
    for (var j = 0; j < 7; j++) {
      final pt = onSphere(lat0 + j * 0.09, lon0 + math.sin(j * 1.7 + k) * 0.08);
      if (pt == null) {
        started = false;
        continue;
      }
      started ? path.lineTo(pt.dx, pt.dy) : path.moveTo(pt.dx, pt.dy);
      started = true;
    }
    c.drawPath(path, stroke(outline, math.max(1, r * 0.014)));
  }
  if (skin.metal) {
    final hl = center + lightDir * (r * 0.5);
    c.drawCircle(hl, r * 0.09, fill(fade(Vase.bone, 0.9)));
  }
  c.restore();
  c.drawCircle(center, r, stroke(outline, math.max(1.2, r * 0.025)));
}

/// A Greek key band, sparingly: the vase's shoulder or foot.
void keyBand(Canvas c, Rect r, Color color, {double unit = 4}) => meander(c, r, color, unit: unit);
