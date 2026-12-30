import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'gpu.dart';
import 'kit.dart';

/// Colours used across the app: fired clay, black glaze, bone and gold.
abstract final class Vase {
  static const clay = Color(0xFFC9683E);
  static const clayLight = Color(0xFFDC8B5B);
  static const clayDeep = Color(0xFFA14B2A);
  static const ink = Color(0xFF1D1613);
  static const inkSoft = Color(0xFF30231D);
  static const bone = Color(0xFFF0E3C9);
  static const gold = Color(0xFFE2AE4A);
  static const night = Color(0xFF0B0E1B);
  static const nightSoft = Color(0xFF171B2C);
}

/// Light as the shaders take it: how much red, green and blue (can be over
/// one).
class Light {
  const Light(this.r, this.g, this.b);
  final double r, g, b;
  static Light lerp(Light a, Light b, double t) =>
      Light(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t);
}

class _Hour {
  const _Hour(this.u, this.top, this.mid, this.low, this.sun, this.sunLight, this.air, this.tint);
  final double u;
  final Color top, mid, low, sun;
  final Light sunLight, air;
  final Color tint;
}

/// The sky and its light at a point of the session: dawn at the start, high
/// noon, a gold evening, dusk and first stars at the summit. At night it
/// stays dark and the moon crosses, with a little dawn at the very end.
class Sky {
  const Sky._({
    required this.top,
    required this.mid,
    required this.low,
    required this.sun,
    required this.sunLight,
    required this.airLight,
    required this.tint,
    required this.stars,
    required this.moon,
    required this.night,
    required this.u,
  });

  /// The air, from overhead to the horizon.
  final Color top, mid, low;

  /// The sun's (or moon's) own colour.
  final Color sun;

  /// Light falling on things: from the sun, and from the sky around.
  final Light sunLight, airLight;

  /// The same light as one colour, for art painted in daylight.
  final Color tint;

  final double stars;
  final bool moon, night;

  /// Where in the session (0..1).
  final double u;

  static const _day = [
    _Hour(
      0,
      Color(0xFF46558A),
      Color(0xFFC98F92),
      Color(0xFFFBD3A0),
      Color(0xFFFFD79A), //
      Light(1.30, 0.92, 0.64),
      Light(0.42, 0.42, 0.56),
      Color(0xFFFFDFCB),
    ),
    _Hour(
      0.38,
      Color(0xFF2A6596),
      Color(0xFF7DB1C8),
      Color(0xFFE6E8D2),
      Color(0xFFFFF1CC), //
      Light(1.28, 1.17, 0.98),
      Light(0.42, 0.52, 0.66),
      Color(0xFFFFFFFA),
    ),
    _Hour(
      0.74,
      Color(0xFF3A4A80),
      Color(0xFFC97863),
      Color(0xFFFFB765),
      Color(0xFFFFC36B), //
      Light(1.42, 0.84, 0.46),
      Light(0.40, 0.37, 0.50),
      Color(0xFFFFD9B4),
    ),
    _Hour(
      0.92,
      Color(0xFF232550),
      Color(0xFF8E4668),
      Color(0xFFFF9155),
      Color(0xFFFFA054), //
      Light(1.25, 0.58, 0.34),
      Light(0.32, 0.27, 0.46),
      Color(0xFFE9B0A0),
    ),
    _Hour(
      1,
      Color(0xFF10142F),
      Color(0xFF463261),
      Color(0xFFC05F54),
      Color(0xFFF3E9D2), //
      Light(0.62, 0.40, 0.42),
      Light(0.22, 0.22, 0.40),
      Color(0xFFA08BA6),
    ),
  ];

  static const _night = [
    _Hour(
      0,
      Color(0xFF070B1D),
      Color(0xFF121C3D),
      Color(0xFF2F3E66),
      Color(0xFFE9E6D8), //
      Light(0.46, 0.55, 0.78),
      Light(0.13, 0.17, 0.32),
      Color(0xFF6E7FAE),
    ),
    _Hour(
      0.72,
      Color(0xFF060918),
      Color(0xFF131A3C),
      Color(0xFF34406C),
      Color(0xFFE9E6D8), //
      Light(0.46, 0.55, 0.78),
      Light(0.13, 0.17, 0.32),
      Color(0xFF6E7FAE),
    ),
    _Hour(
      1,
      Color(0xFF0A1029),
      Color(0xFF2A2A58),
      Color(0xFF8A5A72),
      Color(0xFFF1E6D2), //
      Light(0.55, 0.52, 0.72),
      Light(0.17, 0.18, 0.34),
      Color(0xFF8583AE),
    ),
  ];

  factory Sky.at(double u, {required bool night}) {
    u = u.clamp(0.0, 1.0);
    final hours = night ? _night : _day;
    var i = 0;
    while (i < hours.length - 2 && u > hours[i + 1].u) {
      i++;
    }
    final a = hours[i], b = hours[i + 1];
    final f = smooth((u - a.u) / (b.u - a.u));
    return Sky._(
      top: mix(a.top, b.top, f),
      mid: mix(a.mid, b.mid, f),
      low: mix(a.low, b.low, f),
      sun: mix(a.sun, b.sun, f),
      sunLight: Light.lerp(a.sunLight, b.sunLight, f),
      airLight: Light.lerp(a.air, b.air, f),
      tint: mix(a.tint, b.tint, f),
      stars: night ? 1 : smooth((u - 0.86) / 0.14),
      moon: night || u > 0.97,
      night: night,
      u: u,
    );
  }

  /// Home: a gold evening (night: the moon up).
  factory Sky.home({required bool night}) => Sky.at(night ? 0.3 : 0.74, night: night);

  /// Light thrown back up by the ground.
  Light get earthLight =>
      night ? const Light(0.05, 0.06, 0.10) : Light(sunLight.r * 0.26, sunLight.g * 0.20, sunLight.b * 0.15);

  /// Text on the sky.
  Color get text => Vase.bone;

  /// Dark shapes against the light: birds, far trees.
  Color get figure => night ? const Color(0xFF0A0D1A) : mix(const Color(0xFF241C22), top, 0.25);

  /// What distance fades into.
  Color get haze => mix(low, mid, 0.35);

  /// The colour at the screen's top edge.
  Color get edge => top;

  @override
  bool operator ==(Object other) => other is Sky && other.u == u && other.night == night;

  @override
  int get hashCode => Object.hash(u, night);
}

/// The sky over [r], whose foot is the horizon, with the sun or moon at
/// [sunAt] (in the canvas). [unit] is a phone's width in pixels: details
/// keep their size on a wide screen. No stars inside [clear] (text). [keep]:
/// where it's kept between frames.
void drawSky(
  Canvas c,
  Rect r,
  Sky s,
  double t, {
  required Offset sunAt,
  required double sunR,
  required double unit,
  double cloud = 0.5,
  double flash = 0,
  List<Rect> clear = const [],
  Rect? art,
  Moving? keep,
  double scale = 1,
}) {
  // [art]: the box the sky is composed in, when [r] shows more or less.
  final own = art ?? r;
  if (!Gpu.ready) {
    c.drawRect(
      r,
      Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, [s.top, s.mid, s.low], [0, 0.55, 1]),
    );
    glow(c, sunAt, sunR * 5, fade(s.sun, 0.5));
    c.drawCircle(sunAt, sunR, fill(s.sun));
    return;
  }
  final sh = Gpu.shader('sky');
  Rect? box(int i) => i < clear.length ? clear[i].shift(-own.topLeft) : null;
  Uniforms(sh)
    ..size(own.size)
    ..f(t)
    ..colour(s.top)
    ..colour(s.mid)
    ..colour(s.low)
    ..at(sunAt - own.topLeft)
    ..f(sunR)
    ..colour(s.sun)
    ..f(s.stars)
    ..f(s.moon ? 1 : 0)
    ..f(cloud)
    ..f(flash)
    ..rect(box(0))
    ..rect(box(1))
    ..f(unit)
    ..noise();
  // (Tests, with coarse art, really paint each kept picture: slower there.)
  if (keep != null && Gpu.detail == 1) {
    // A shooting star or lightning needs every frame.
    final falling = s.stars > 0.01 && (t % 17 - 6).clamp(0.0, 1.2) == t % 17 - 6;
    keep.draw(
      c,
      r,
      (s.night, unit),
      t,
      sh,
      own.topLeft,
      scale: scale,
      // Clouds are soft: a browser draws them coarser by day. Stars aren't.
      fine: kIsWeb && s.stars < 0.01 ? 0.7 : 1,
      now: falling || flash > 0.002,
    );
    return;
  }
  c
    ..save()
    ..translate(own.left, own.top)
    ..drawRect(r.shift(-own.topLeft), Paint()..shader = sh)
    ..restore();
}

/// Birds wheeling far off.
void drawBirds(Canvas c, Rect r, double t, Color color, {int count = 5, double size = 6}) {
  for (var i = 0; i < count; i++) {
    final a = t * (0.10 + 0.03 * hash(i * 3)) + i * 1.9;
    final x = r.center.dx + math.cos(a) * r.width * (0.28 + 0.18 * hash(i * 5));
    final y = r.center.dy + math.sin(a * 1.3 + i) * r.height * (0.25 + 0.2 * hash(i * 7));
    final s = size * (0.6 + 0.5 * hash(i * 11));
    // Glide, then a few beats.
    final beat = smooth((math.sin(t * 0.55 + i * 2.2) + 0.15) * 1.6);
    final flap = -0.25 + math.sin(t * (7 + hash(i) * 2) + i) * 0.75 * beat;
    final turn = math.sin(a) * 0.25;
    c
      ..save()
      ..translate(x, y)
      ..rotate(turn);
    final p = Path()
      ..moveTo(-s, -s * 0.55 * flap - s * 0.12)
      ..quadraticBezierTo(-s * 0.45, -s * 0.50 - s * 0.2 * flap, 0, 0)
      ..quadraticBezierTo(s * 0.45, -s * 0.50 - s * 0.2 * flap, s, -s * 0.55 * flap - s * 0.12)
      ..quadraticBezierTo(s * 0.45, -s * 0.22 - s * 0.1 * flap, 0, s * 0.20)
      ..quadraticBezierTo(-s * 0.45, -s * 0.22 - s * 0.1 * flap, -s, -s * 0.55 * flap - s * 0.12)
      ..close();
    c
      ..drawPath(p, fill(color))
      ..restore();
  }
}
