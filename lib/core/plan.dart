import 'dart:math' as math;

/// A session's shape: its phases in order (ascent, rest, ascent ... ascent),
/// in minutes. Drawn as a mountain: each ascent a slope as long as its
/// minutes, each rest a ledge, the summit at the end.
///
/// Pure Dart (no Flutter), so `tool/web/first_frame.dart` can draw the same
/// mountain into the web page's first picture.
class Plan {
  Plan(List<double> phases) : phases = List.unmodifiable(phases);

  final List<double> phases;

  /// The plan Settings would start.
  factory Plan.of({
    required int focus,
    required int rest,
    required int climbs,
    int longMinutes = 0,
    int longEvery = 4,
  }) {
    final out = <double>[];
    for (var i = 0; i < climbs * 2 - 1; i++) {
      if (i.isEven) {
        out.add(focus.toDouble());
      } else {
        final long = longMinutes > 0 && longEvery > 0 && ((i + 1) ~/ 2) % longEvery == 0;
        out.add((long ? longMinutes : rest).toDouble());
      }
    }
    return Plan(out);
  }

  /// A finished session from what was saved about it: the climbs it really
  /// made, the focus shared between them. Records from before 0.2.3 keep no
  /// rest length: that's worked out from the time the session took.
  factory Plan.record({
    required Duration focus,
    required Duration length,
    required int climbsDone,
    required int climbsPlanned,
    int? focusMinutes,
    int? restMinutes,
  }) {
    final climbs = math.max(1, climbsDone);
    final f = math.max(1.0, focus.inSeconds / 60 / climbs);
    final restTotal = math.max(0.0, length.inSeconds / 60 - focus.inSeconds / 60);
    final r = restMinutes?.toDouble() ?? (climbs > 1 ? (restTotal / (climbs - 1)).clamp(1.0, 60.0) : 5.0);
    return Plan([for (var i = 0; i < climbs * 2 - 1; i++) i.isEven ? f : r]);
  }

  /// The default plan (25 / 5 / 4): the web page's first picture uses it.
  static final standard = Plan.of(focus: 25, rest: 5, climbs: 4);

  int get climbs => (phases.length + 1) ~/ 2;
  double get total => phases.fold(0.0, (a, b) => a + b);

  int get rests => phases.length ~/ 2;

  /// How tall the mountain stands (0..1): longer sessions are taller, eased
  /// between a floor and a ceiling (a short one still reads as a mountain).
  double get height {
    final x = ((total - 20) / 280).clamp(0.0, 1.0);
    return 0.55 + 0.45 * (1 - (1 - x) * (1 - x));
  }

  /// Where each phase starts and ends across the mountain's width (0..1).
  /// Rests are drawn as ledges wide enough to read (at least 10% of the
  /// width each, less when there are many; a long rest wider still); the
  /// slopes share the rest of the width by their minutes.
  late final List<double> edges = () {
    final tot = total;
    final n = phases.length;
    if (tot <= 0 || n == 0) return [0.0, 1.0];
    final minLedge = rests == 0 ? 0.0 : math.min(0.1, 0.5 / rests);
    final shortest = [for (var i = 1; i < n; i += 2) phases[i]].fold(double.infinity, math.min);
    final widths = List<double>.filled(n, 0);
    var ledges = 0.0;
    for (var i = 1; i < n; i += 2) {
      final long = phases[i] > shortest * 1.5;
      widths[i] = math.max(phases[i] / tot, minLedge * (long ? 1.9 : 1));
      ledges += widths[i];
    }
    final climbMinutes = [for (var i = 0; i < n; i += 2) phases[i]].fold(0.0, (a, b) => a + b);
    for (var i = 0; i < n; i += 2) {
      widths[i] = (1 - ledges) * (climbMinutes > 0 ? phases[i] / climbMinutes : 1 / climbs);
    }
    final out = [0.0];
    for (final w in widths) {
      out.add(out.last + w);
    }
    out[out.length - 1] = 1;
    return out;
  }();

  /// Across the width (0..1) after a fraction [u] of the time.
  double xAt(double u) {
    final tot = total;
    if (tot <= 0) return u.clamp(0.0, 1.0);
    var at = u.clamp(0.0, 1.0) * tot;
    for (var i = 0; i < phases.length; i++) {
      final len = phases[i];
      if (at <= len || i == phases.length - 1) {
        final f = len > 0 ? (at / len).clamp(0.0, 1.0) : 1.0;
        return edges[i] + (edges[i + 1] - edges[i]) * f;
      }
      at -= len;
    }
    return 1;
  }

  /// Height (0..1 of a full-height mountain) at [x] across the width: a
  /// staircase, slopes eased into flat ledges.
  double heightAtX(double x) {
    x = x.clamp(0.0, 1.0);
    final step = 1 / climbs;
    for (var i = 0; i < phases.length; i++) {
      if (x <= edges[i + 1] || i == phases.length - 1) {
        final span = edges[i + 1] - edges[i];
        final done = (i ~/ 2) * step;
        if (i.isOdd) return (done + step) * height;
        final f = span > 0 ? ((x - edges[i]) / span).clamp(0.0, 1.0) : 1.0;
        final eased = 0.65 * f + 0.35 * f * f * (3 - 2 * f);
        return (done + step * eased) * height;
      }
    }
    return height;
  }

  /// Height after a fraction [u] of the time (for the gold mark).
  double heightAt(double u) => heightAtX(xAt(u));

  /// [n] + 1 heights evenly across the width, with a little rock in the
  /// slopes; ledges stay level so the rests read as rests.
  List<double> profile(int n, {double jag = 0.008, int seed = 1}) {
    final out = List<double>.filled(n + 1, 0);
    for (var k = 0; k <= n; k++) {
      final x = k / n;
      var h = heightAtX(x);
      final i = _phaseAtX(x);
      if (i.isEven && k > 0 && k < n) {
        final span = edges[i + 1] - edges[i];
        final f = span > 0 ? (x - edges[i]) / span : 0.0;
        // A little roughness, fading out toward the ledges.
        final rock = math.sin(f * math.pi) * (hash(seed * 131 + k) - 0.5);
        h += rock * jag;
      }
      out[k] = h.clamp(0.0, 1.0);
    }
    return out;
  }

  int _phaseAtX(double x) {
    for (var i = 0; i < phases.length; i++) {
      if (x <= edges[i + 1]) return i;
    }
    return phases.length - 1;
  }
}

/// The outline of a plan mountain, as points: [profile] (heights 0..1)
/// from the foot at [footX] to the summit at [summitX] over the ground at
/// [baseY] (a full-height summit would reach [peakY]), then down its steeper
/// far side to [backX]. Closed along the ground.
List<(double, double)> mountainOutline(
  List<double> profile, {
  required double footX,
  required double summitX,
  required double baseY,
  required double peakY,
  required double backX,
}) {
  final n = profile.length - 1;
  final start = footX - (summitX - footX) * 0.04;
  final out = <(double, double)>[(start, baseY)];
  for (var k = 0; k <= n; k++) {
    out.add((footX + (summitX - footX) * k / n, baseY - (baseY - peakY) * profile[k]));
  }
  final top = baseY - (baseY - peakY) * profile.last;
  final drop = baseY - top;
  const back = [(0.18, 0.12), (0.34, 0.38), (0.5, 0.46), (0.72, 0.74), (1.0, 1.0)];
  for (final (fx, fy) in back) {
    out.add((summitX + (backX - summitX) * fx, top + drop * fy));
  }
  out
    ..add((backX, baseY + 2))
    ..add((start, baseY + 2));
  return out;
}

/// Where the home picture puts things, as fractions of the screen's width
/// (x) and height (y). The web page's first picture uses the same numbers.
abstract final class HomeLayout {
  /// The ground line, as a fraction of the screen's height.
  static const ground = 0.70;

  /// The scene is always drawn in the same space, [refW] x [refH] with the
  /// ground at [refGround], then scaled to [scene] wide and centred on the
  /// ground line. So the web page's first picture (web/first/, made by
  /// tool/web/first_art.dart) lies exactly under it in any window.
  static const refW = 412.0, refH = 915.0, refGround = refH * ground;

  /// How wide the scene is on a screen [w] x [h]; [side]: a phone on its
  /// side, where the plan sits beside the painting.
  static double scene(double w, double h, {bool side = false}) => side ? h * 0.6 : math.min(w, h * 0.45);

  /// On its side: where the painting melts into the plan's half, before and
  /// after the line between them (fractions of the height).
  static const meltFrom = 0.24, meltTo = 0.03;

  /// The mountain: foot, summit and peak height (fractions of the space).
  static const footX = 0.31, summitX = 0.80, peakY = 0.325;

  /// Its far side comes down to here.
  static const backX = 1.06;

  /// The sun (or moon), radius as a fraction of the width.
  static const sunX = 0.2, sunY = 0.42, sunR = 0.055;

  /// The boulder at the mountain's foot: its middle and radius (fractions
  /// of the width). Sisyphus leans on it from the left.
  static const stoneX = 0.245, stoneR = 0.064;

  /// Samples along the mountain's face.
  static const samples = 72;

  // The first picture's layers: left, top, width, height in the space.
  static const skyBox = (-66.0, -84.0, 544.0, 732.0);
  static const skyWide = (-948.0, 0.0, 2308.0, 648.0);
  static const landBox = (-66.0, 256.0, 544.0, 448.0);
  static const landWide = (-948.0, 256.0, 2308.0, 448.0);
  static const shadowBox = (4.0, 628.0, 160.0, 30.0);
  static const stoneBox = (68.94, 583.13, 64.0, 64.0);
  static const figureBox = (16.0, 584.0, 68.0, 60.0);
}

/// Deterministic 0..1 noise for an integer seed.
double hash(int n) {
  var x = (n * 374761393 + 668265263) & 0x7fffffff;
  x = ((x ^ (x >> 13)) * 1274126177) & 0x7fffffff;
  return (x & 0xffffff) / 0xffffff;
}
