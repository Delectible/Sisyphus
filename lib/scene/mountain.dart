import 'dart:math' as math;
import 'dart:ui';

import '../core/plan.dart';
import 'gpu.dart';
import 'kit.dart';
import 'sky.dart';

/// Where a plan mountain stands: its foot, summit and far side across, the
/// ground and the height a full-size one would reach.
class Site {
  const Site({
    required this.footX,
    required this.summitX,
    required this.backX,
    required this.baseY,
    required this.peakY,
  });
  final double footX, summitX, backX, baseY, peakY;

  double get height => baseY - peakY;

  /// The skyline at [x] across the climb (0..1), [h] high (0..1).
  Offset at(double x, double h) => Offset(footX + (summitX - footX) * x, baseY - height * h);

  /// Where a session stands after a fraction [u] of its time.
  Offset point(Plan plan, double u) => at(plan.xAt(u), plan.heightAt(u));
}

/// The mountain's outline, roughened into rock. The ledges stay level.
Path mountainPath(List<double> profile, Site s, {int seed = 1, double rough = 1}) {
  final pts = mountainOutline(
    profile,
    footX: s.footX,
    summitX: s.summitX,
    baseY: s.baseY,
    peakY: s.peakY,
    backX: s.backX,
  );
  final path = Path()..moveTo(pts.first.$1, pts.first.$2);
  final face = profile.length;
  final amp = s.height * 0.010 * rough;
  for (var i = 1; i < pts.length; i++) {
    final a = pts[i - 1], b = pts[i];
    final dx = b.$1 - a.$1, dy = b.$2 - a.$2;
    final len = math.sqrt(dx * dx + dy * dy);
    // Steps finer on the long far side; level ground stays level.
    final back = i > face && i < pts.length - 1;
    final cuts = back ? 14 : 2;
    final steep = len > 0 ? (dy.abs() / len) : 0.0;
    final wild = back ? 1.5 : steep;
    if (i >= pts.length - 1 || len == 0) {
      path.lineTo(b.$1, b.$2);
      continue;
    }
    for (var k = 1; k <= cuts; k++) {
      final f = k / cuts;
      final last = k == cuts;
      final n = (hash(seed * 977 + i * 31 + k * 7) - 0.5) + (hash(seed * 611 + i * 13 + k ~/ 3) - 0.5);
      final off = last && !back ? 0.0 : n * amp * wild;
      path.lineTo(a.$1 + dx * f - dy / len * off, a.$2 + dy * f + dx / len * off);
    }
  }
  return path..close();
}

/// A plan mountain: rock, snow and pasture under the sky's light, with the
/// climb's own path cut along its face.
void drawMountain(
  Canvas c,
  List<double> profile,
  Site s,
  Sky sky, {
  double lightX = -0.7,
  double haze = 0.1,
  double snow = 1,
  double green = 1,
  int seed = 1,
  bool trail = true,
  int slot = 0,
  Path? path,
}) {
  path ??= mountainPath(profile, s, seed: seed);
  final top = s.at(1, profile.last);
  if (!Gpu.ready) {
    c.drawPath(
      path,
      Paint()
        ..shader = Gradient.linear(top, Offset(top.dx, s.baseY), [
          mix(const Color(0xFFA8A496), sky.haze, haze),
          mix(const Color(0xFF6F7560), sky.haze, haze),
        ]),
    );
  } else {
    final sh = Gpu.shader('mountain', slot);
    final n = math.sqrt(lightX * lightX + 0.55 * 0.55 + 0.42 * 0.42);
    Uniforms(sh)
      ..at(top)
      ..f(s.baseY)
      ..f(s.footX)
      ..f(s.backX)
      ..v3(lightX / n, -0.55 / n, 0.42 / n)
      ..colour(sky.night ? const Color(0xFF8E93A8) : const Color(0xFFB3A493))
      ..light(sky.sunLight)
      ..light(sky.airLight)
      ..colour(sky.haze)
      ..f(haze)
      ..f(snow)
      ..f(green)
      ..f(seed * 1.37)
      ..colour(const Color(0xFF75864C))
      ..noise();
    c.drawPath(path, Paint()..shader = sh);
  }
  if (!trail) return;
  // The path up: pale trodden stone just inside the skyline, its outer
  // edge catching the light.
  final n = profile.length - 1;
  final wide = math.max(0.9, s.height * 0.0062);
  final way = Path();
  for (var k = 0; k <= n; k++) {
    final o = s.at(k / n, profile[k]) + Offset(wide * 1.1, wide * 1.5);
    k == 0 ? way.moveTo(o.dx, o.dy) : way.lineTo(o.dx, o.dy);
  }
  c
    ..save()
    ..clipPath(path)
    ..drawPath(way.shift(Offset(0, wide * 0.8)), stroke(const Color(0x59100C14), wide * 1.7))
    ..drawPath(way, stroke(mix(_lit(const Color(0xFFEAD9B8), sky), sky.haze, haze), wide))
    ..restore();
}

Color _lit(Color c, Sky sky) =>
    Color.from(alpha: 1, red: c.r * sky.tint.r, green: c.g * sky.tint.g, blue: c.b * sky.tint.b);

/// [c] as it looks in the sky's light.
Color litBy(Sky sky, Color c) => _lit(c, sky);

/// Far ranges: rows of peaks, paler the further off.
void drawRanges(
  Canvas c,
  double w,
  double baseY,
  double tall,
  Sky sky, {
  int seed = 3,
  double lightX = -0.7,
  double? unit,
}) {
  // [unit]: the width of one screen of peaks (a wide window has more).
  final wide = w / (unit ?? w);
  for (var row = 0; row < 3; row++) {
    final h = tall * (1 - row * 0.24);
    final p = Path()..moveTo(-20, baseY + 2);
    final n = (46 * wide).round();
    for (var i = 0; i <= n; i++) {
      final x = -20 + (w + 40) * i / n;
      final f = i / n * wide * (3.2 + row * 1.6) + seed * 7 + row * 13.0;
      final k = f.floor();
      final e = f - k;
      // Peaks joined by saddles, with smaller teeth on them.
      final big = hash(k * 17) + (hash(k * 17 + 17) - hash(k * 17)) * smooth(e);
      final teeth = hash(i * 7 + row * 100 + seed) * 0.16;
      p.lineTo(x, baseY - h * (0.22 + 0.62 * big + teeth));
    }
    p
      ..lineTo(w + 20, baseY + 2)
      ..close();
    final near = mix(sky.top, sky.mid, 0.45);
    final col = mix(near, sky.haze, 0.74 - row * 0.20);
    c.drawPath(
      p,
      Paint()
        ..shader = Gradient.linear(Offset(0, baseY - h), Offset(0, baseY), [col, mix(col, sky.haze, 0.62)]),
    );
  }
}

/// Mist lying in the low ground, drifting.
void drawMist(Canvas c, Rect r, double t, Color color, {double alpha = 0.5, int seed = 1}) {
  for (var i = 0; i < 6; i++) {
    final w = r.width * (0.5 + 0.4 * hash(seed + i * 3));
    final x =
        r.left +
        ((hash(seed + i * 7) * (r.width + w) + t * (3 + 4 * hash(seed + i))) % (r.width + w)) -
        w / 2;
    // It comes and goes softly where it starts over.
    final ends = smooth((x - r.left + w / 2) / (w / 2)) * smooth((r.right + w / 2 - x) / (w / 2));
    final y = r.top + r.height * (0.3 + 0.5 * hash(seed + i * 11));
    final h = r.height * (0.5 + 0.5 * hash(seed + i * 13));
    c
      ..save()
      ..translate(x, y)
      ..scale(1, h / w);
    glow(c, Offset.zero, w / 2, fade(color, ends * alpha * (0.5 + 0.5 * math.sin(t * 0.13 + i * 1.7).abs())));
    c.restore();
  }
}
