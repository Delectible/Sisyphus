import 'dart:math' as math;

import 'plan.dart' show hash;

/// The boulder's marks, in a unit circle (radius 1, centre 0,0, y down):
/// angular chips and cracks that turn with the roll, and the broken edge of
/// a lit facet that stays toward the light. Pure Dart, so the web page's
/// first picture draws the very same stone.
class StoneMarks {
  StoneMarks(this.facet, this.chips, this.cracks);

  /// The lit facet along the edge toward the light.
  final List<(double, double)> facet;

  /// Chips: outline, and whether it's a lit one (else shade).
  final List<(List<(double, double)>, bool)> chips;

  /// Cracks (and marble's veins), as polylines.
  final List<List<(double, double)>> cracks;
}

StoneMarks stoneMarks({
  double roll = 0,
  double spin = 0,
  (double, double) light = (-0.5, -0.6),
  bool veined = false,
  bool metal = false,
}) {
  final cr = math.cos(roll), sr = math.sin(roll);
  final cs = math.cos(spin), ss = math.sin(spin);
  // A point on the sphere, turned by the roll, seen from the front (null
  // when it's round the back). Also how squarely it faces us.
  (double, double, double)? onSphere(double lat, double lon) {
    final x = math.cos(lat) * math.sin(lon);
    final y = math.sin(lat);
    final z = math.cos(lat) * math.cos(lon);
    final y2 = y * cr + z * sr;
    final z2 = -y * sr + z * cr;
    if (z2 <= 0.12) return null;
    return (x * cs - y2 * ss, -(x * ss + y2 * cs), z2);
  }

  // The facet: a sliver inside the rim on the light's side, its inner edge
  // broken into straight cuts.
  final la = math.atan2(light.$2, light.$1);
  final outer = <(double, double)>[], inner = <(double, double)>[];
  const steps = 9;
  for (var i = 0; i <= steps; i++) {
    final a = la - 0.95 + 1.9 * i / steps;
    final edge = math.sin(math.pi * i / steps);
    outer.add((math.cos(a) * 0.9, math.sin(a) * 0.9));
    final r = 0.9 - edge * (0.1 + 0.1 * hash(500 + i));
    inner.add((math.cos(a) * r, math.sin(a) * r));
  }
  final facet = [...outer, ...inner.reversed];

  final chips = <(List<(double, double)>, bool)>[];
  final count = metal ? 8 : (veined ? 10 : 18);
  for (var i = 0; i < count; i++) {
    final p = onSphere(math.asin(hash(1100 + i) * 2 - 1), hash(1200 + i) * math.pi * 2);
    if (p == null) continue;
    final (cx, cy, z) = p;
    final size = (0.05 + 0.08 * hash(1300 + i)) * (0.55 + 0.45 * z);
    final corners = 3 + (hash(1500 + i) * 2).floor();
    final turn = hash(1600 + i) * math.pi * 2 + roll;
    final pts = <(double, double)>[];
    for (var k = 0; k < corners; k++) {
      final a = turn + k / corners * math.pi * 2 + (hash(1700 + i * 7 + k) - 0.5) * 0.9;
      final r = size * (0.6 + 0.5 * hash(1800 + i * 5 + k));
      // Foreshortened toward the rim.
      pts.add((cx + math.cos(a) * r, cy + math.sin(a) * r * (0.5 + 0.5 * z)));
    }
    chips.add((pts, hash(1400 + i) > 0.7));
  }

  final cracks = <List<(double, double)>>[];
  final lines = veined ? 6 : 3;
  for (var k = 0; k < lines; k++) {
    final lat0 = (hash(11 + k * 17) - 0.5) * 1.6;
    final lon0 = hash(11 + k * 29) * math.pi * 2;
    var run = <(double, double)>[];
    final n = veined ? 16 : 6;
    for (var j = 0; j < n; j++) {
      final zig = (j.isEven ? 1 : -1) * (veined ? 0.05 : 0.04);
      final p = onSphere(lat0 + j * (veined ? 0.1 : 0.07), lon0 + zig + math.sin(j * 1.7 + k) * 0.05);
      if (p == null) {
        if (run.length > 1) cracks.add(run);
        run = [];
        continue;
      }
      run.add((p.$1, p.$2));
    }
    if (run.length > 1) cracks.add(run);
  }
  return StoneMarks(facet, chips, cracks);
}
