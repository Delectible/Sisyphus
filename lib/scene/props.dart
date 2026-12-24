import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui';

import '../core/plan.dart';
import 'gpu.dart';
import 'kit.dart';
import 'mountain.dart';
import 'sky.dart';

/// Things that stand in the scenes. Each is painted once in plain daylight,
/// lit from the left, then shown in whatever light the sky has.
abstract final class Props {
  static Paint _lr(double x0, double x1, List<Color> cs, [List<double>? stops]) => Paint()
    ..shader = Gradient.linear(
      Offset(x0, 0),
      Offset(x1, 0),
      cs,
      stops ?? [for (var i = 0; i < cs.length; i++) i / (cs.length - 1)],
    );

  /// A cypress, 1 wide to 4 high.
  static ui.Image get cypress => Gpu.bake('cypress', const Size(130, 520), (c, s) {
    final w = s.width, h = s.height;
    c.drawPath(
      taper(Offset(w * 0.5, h), Offset(w * 0.5, h * 0.86), w * 0.10, w * 0.07),
      _lr(w * 0.4, w * 0.6, const [Color(0xFF6E5540), Color(0xFF2E2119)]),
    );
    // Feathery sprays, from the shaded inside to the lit tips.
    for (var k = 0; k < 900; k++) {
      final f = math.pow(hash(k * 3), 0.8).toDouble();
      final y = h * (0.02 + 0.92 * f);
      final half = w * 0.45 * math.pow(math.sin(math.pi * (0.06 + 0.90 * math.pow(f, 0.72))), 0.75);
      final u = (hash(k * 5) - 0.5) * 2;
      final x = w / 2 + u * half * (0.55 + 0.45 * k / 900);
      final lit = (0.45 - u * 0.55) * (k / 900) + (hash(k * 7) - 0.5) * 0.35;
      final col = lit < 0.35
          ? mix(const Color(0xFF16241A), const Color(0xFF30472B), lit / 0.35)
          : mix(const Color(0xFF30472B), const Color(0xFF7F9450), (lit - 0.35) / 0.6);
      final len = w * (0.09 + 0.08 * hash(k * 11));
      c.drawPath(
        taper(Offset(x, y + len), Offset(x + u * w * 0.03, y - len), w * 0.055, w * 0.012),
        fill(col),
      );
    }
  });

  /// An olive tree, square, its foot in the middle of the bottom edge.
  static ui.Image get olive => Gpu.bake('olive', const Size(520, 520), (c, s) {
    final w = s.width, h = s.height;
    Paint bark(double x) => _lr(
      x - w * 0.07,
      x + w * 0.07,
      const [Color(0xFFA08870), Color(0xFF6B5442), Color(0xFF2C201A)],
      const [0, 0.45, 1],
    );
    // A twisted trunk of several strands.
    void limbOf(List<Offset> p, double a, double b) {
      for (var i = 0; i + 1 < p.length; i++) {
        final n = p.length - 1;
        c.drawPath(
          taper(p[i] * w, p[i + 1] * w, w * (a + (b - a) * i / n), w * (a + (b - a) * (i + 1) / n)),
          bark(p[i].dx * w),
        );
      }
    }

    limbOf(
      const [
        Offset(0.52, 1.0),
        Offset(0.49, 0.90),
        Offset(0.53, 0.78),
        Offset(0.47, 0.66),
        Offset(0.37, 0.52),
      ],
      0.13,
      0.045,
    );
    limbOf(
      const [
        Offset(0.47, 1.0),
        Offset(0.52, 0.88),
        Offset(0.50, 0.76),
        Offset(0.58, 0.62),
        Offset(0.68, 0.48),
      ],
      0.11,
      0.04,
    );
    limbOf(const [Offset(0.52, 0.72), Offset(0.52, 0.56), Offset(0.50, 0.38)], 0.06, 0.03);
    for (var k = 0; k < 26; k++) {
      final y = 0.74 + 0.25 * hash(k * 3);
      final x = 0.46 + 0.09 * hash(k * 5);
      c.drawLine(
        Offset(x * w, y * h),
        Offset((x + 0.02 * (hash(k * 7) - 0.5)) * w, (y - 0.06) * h),
        stroke(const Color.fromRGBO(24, 16, 12, 0.35), w * 0.006),
      );
    }
    // The crown: clumps of narrow silver-green leaves.
    const clumps = [
      (0.33, 0.42, 0.20), (0.66, 0.38, 0.21), (0.50, 0.24, 0.21), (0.20, 0.50, 0.12), (0.81, 0.48, 0.13), //
      (0.49, 0.44, 0.17), (0.34, 0.26, 0.15), (0.67, 0.22, 0.14),
    ];
    for (final pass in [0, 1]) {
      for (var i = 0; i < clumps.length; i++) {
        final (cx, cy, r) = clumps[i];
        if (pass == 0) {
          c.drawCircle(
            Offset(cx * w, (cy + 0.02) * h),
            r * w * 0.82,
            Paint()
              ..shader = Gradient.radial(
                Offset(cx * w, (cy + 0.02) * h),
                r * w * 0.82,
                const [Color(0xF0232D20), Color(0xC0232D20), Color(0x00232D20)],
                const [0, 0.65, 1],
              ),
          );
          continue;
        }
        for (var k = 0; k < 230; k++) {
          final a = hash(i * 1000 + k * 3) * math.pi * 2, q = math.sqrt(hash(i * 1000 + k * 5));
          final dx = math.cos(a) * q, dy = math.sin(a) * q * 0.86;
          final at = Offset((cx + dx * r * 1.04) * w, (cy + dy * r * 1.04) * h);
          final lit = 0.45 - dx * 0.30 - dy * 0.48 + (hash(k * 7 + i) - 0.5) * 0.45;
          final col = lit < 0.5
              ? mix(const Color(0xFF2B3626), const Color(0xFF66774D), lit / 0.5)
              : mix(const Color(0xFF66774D), const Color(0xFFBFC99C), (lit - 0.5) / 0.6);
          final t = hash(k * 11 + i) * math.pi, len = w * (0.014 + 0.012 * hash(k * 13));
          final d = Offset(math.cos(t), math.sin(t)) * len;
          c.drawPath(taper(at - d, at + d, w * 0.011, w * 0.003), fill(col));
        }
      }
    }
  });

  /// A small Doric temple, 2 wide to 1.2 high.
  static ui.Image get temple => Gpu.bake('temple', const Size(480, 288), (c, s) {
    final w = s.width, h = s.height;
    const lit = Color(0xFFFFF6E2), mid = Color(0xFFDDCDB2), dark = Color(0xFF8E7D6C);
    Rect box(double l, double t, double r, double b) => Rect.fromLTRB(l * w, t * h, r * w, b * h);
    // Steps.
    for (var k = 0; k < 3; k++) {
      final r = box(0.02 + k * 0.022, 0.97 - k * 0.045, 0.98 - k * 0.022, 1.0 - k * 0.045 + 0.02);
      c.drawRect(r, _lr(r.left, r.right, const [lit, mid, dark]));
      c.drawRect(Rect.fromLTWH(r.left, r.top, r.width, h * 0.008), fill(lit));
    }
    // The dark inside, with a lamp burning in it.
    final hall = box(0.11, 0.42, 0.89, 0.875);
    c
      ..drawRect(hall, _lr(hall.left, hall.right, const [Color(0xFF4A3A34), Color(0xFF241A1C)]))
      ..drawRect(
        box(0.40, 0.52, 0.60, 0.875),
        Paint()
          ..shader = Gradient.radial(
            Offset(w * 0.5, h * 0.80),
            w * 0.17,
            const [Color(0xFFFFC777), Color(0xFF7A4326), Color(0xFF2A1C1A)],
            const [0, 0.5, 1],
          ),
      );
    // Six fluted columns.
    for (var k = 0; k < 6; k++) {
      final x = 0.125 + k * 0.15;
      final shaft = Path()
        ..moveTo((x - 0.030) * w, h * 0.875)
        ..lineTo((x - 0.024) * w, h * 0.44)
        ..lineTo((x + 0.024) * w, h * 0.44)
        ..lineTo((x + 0.030) * w, h * 0.875)
        ..close();
      c.drawPath(
        shaft,
        _lr((x - 0.03) * w, (x + 0.03) * w, const [mid, lit, mid, dark], const [0, 0.28, 0.62, 1]),
      );
      for (var j = -2; j <= 2; j++) {
        c.drawLine(
          Offset((x + j * 0.0095) * w, h * 0.45),
          Offset((x + j * 0.0115) * w, h * 0.87),
          stroke(const Color(0x33402E28), w * 0.0022),
        );
      }
      final cap = box(x - 0.040, 0.405, x + 0.040, 0.445);
      c.drawRect(cap, _lr(cap.left, cap.right, const [lit, mid, dark]));
      c.drawRect(box(x - 0.03, 0.445, x + 0.03, 0.470), fill(const Color(0x66382A26)));
    }
    // Beam, frieze and roof.
    final beam = box(0.065, 0.325, 0.935, 0.405);
    c.drawRect(beam, _lr(beam.left, beam.right, const [lit, mid, dark]));
    for (var k = 0; k < 17; k++) {
      c.drawRect(box(0.085 + k * 0.05, 0.340, 0.105 + k * 0.05, 0.388), fill(const Color(0x55503A2E)));
    }
    c.drawRect(box(0.065, 0.392, 0.935, 0.405), fill(const Color(0x55382A26)));
    final roof = Path()
      ..moveTo(w * 0.035, h * 0.325)
      ..lineTo(w * 0.5, h * 0.055)
      ..lineTo(w * 0.965, h * 0.325)
      ..close();
    c.drawPath(roof, _lr(0, w, const [lit, mid, dark], const [0, 0.55, 1]));
    c.drawPath(
      Path()
        ..moveTo(w * 0.13, h * 0.300)
        ..lineTo(w * 0.5, h * 0.105)
        ..lineTo(w * 0.87, h * 0.300)
        ..close(),
      _lr(0, w, const [Color(0xFFC79A7A), Color(0xFF8A5F4C)]),
    );
    c.drawCircle(Offset(w * 0.5, h * 0.225), h * 0.045, fill(const Color(0xFFE9D3AC)));
    c.drawLine(Offset(w * 0.035, h * 0.325), Offset(w * 0.5, h * 0.055), stroke(lit, h * 0.018));
    for (final (x, y) in const [(0.5, 0.045), (0.04, 0.31), (0.96, 0.31)]) {
      c.drawCircle(Offset(x * w, y * h), h * 0.026, fill(lit));
    }
  });

  /// A broken marble column, 1 wide to 2 high, its top at 8% of the height.
  static ui.Image get column => Gpu.bake('column', const Size(260, 520), (c, s) {
    final w = s.width, h = s.height;
    const lit = Color(0xFFFFF8EA), mid = Color(0xFFD9CCB8), dark = Color(0xFF6E6258);
    Paint round(double l, double r) => _lr(
      l * w,
      r * w,
      const [Color(0xFFC9BAA4), lit, mid, dark, Color(0xFF8A7C70)],
      const [0, 0.26, 0.55, 0.9, 1],
    );
    // Base: two rolls on a square block.
    c.drawRect(Rect.fromLTRB(w * 0.06, h * 0.945, w * 0.94, h), round(0.06, 0.94));
    c.drawRect(Rect.fromLTRB(w * 0.06, h * 0.945, w * 0.94, h * 0.951), fill(lit));
    for (final (y, x0) in const [(0.905, 0.11), (0.868, 0.16)]) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(w * x0, h * y, w * (1 - x0), h * (y + 0.040)),
          Radius.circular(h * 0.02),
        ),
        round(x0, 1 - x0),
      );
    }
    // The shaft, broken off at the top.
    final shaft = Path()
      ..moveTo(w * 0.20, h * 0.872)
      ..lineTo(w * 0.225, h * 0.155)
      ..lineTo(w * 0.30, h * 0.118)
      ..lineTo(w * 0.38, h * 0.090)
      ..lineTo(w * 0.60, h * 0.082)
      ..lineTo(w * 0.67, h * 0.115)
      ..lineTo(w * 0.72, h * 0.108)
      ..lineTo(w * 0.775, h * 0.175)
      ..lineTo(w * 0.80, h * 0.872)
      ..close();
    c
      ..save()
      ..clipPath(shaft)
      ..drawRect(Offset.zero & s, round(0.20, 0.80));
    // Flutes: each a shadow with a lit lip, crowding toward the edges.
    for (var k = 0; k <= 11; k++) {
      final a = math.pi * k / 11;
      final x = 0.5 - math.cos(a) * 0.29;
      final wide = 0.004 + 0.021 * math.sin(a);
      c
        ..drawRect(
          Rect.fromLTRB((x - wide / 2) * w, h * 0.08, (x + wide / 2) * w, h * 0.88),
          _lr((x - wide / 2) * w, (x + wide / 2) * w, const [Color(0x705A4A40), Color(0x10FFFFFF)]),
        )
        ..drawRect(
          Rect.fromLTWH((x + wide / 2) * w, h * 0.08, w * 0.006, h * 0.8),
          fill(const Color(0x66FFFFFF)),
        );
    }
    // Drums, weather stains, a long crack, ivy.
    c.drawRect(Rect.fromLTWH(0, h * 0.50, w, h * 0.004), fill(const Color(0x88483A34)));
    for (var k = 0; k < 160; k++) {
      final at = Offset(w * (0.2 + 0.6 * hash(k * 3)), h * (0.1 + 0.78 * hash(k * 5)));
      c.drawCircle(
        at,
        w * (0.004 + 0.012 * hash(k * 7)),
        fill(Color.fromRGBO(70, 58, 48, 0.05 + 0.10 * hash(k))),
      );
    }
    final crack = Path()..moveTo(w * 0.60, h * 0.08);
    for (var k = 1; k < 10; k++) {
      crack.lineTo(w * (0.60 - 0.02 * k + 0.05 * (hash(k * 9) - 0.5)), h * (0.08 + 0.040 * k));
    }
    c.drawPath(crack, stroke(const Color(0xAA3A2E2A), w * 0.010));
    c.restore();
    // The broken top, catching the light.
    c.drawPath(
      Path()
        ..moveTo(w * 0.225, h * 0.155)
        ..lineTo(w * 0.30, h * 0.118)
        ..lineTo(w * 0.38, h * 0.090)
        ..lineTo(w * 0.60, h * 0.082)
        ..lineTo(w * 0.67, h * 0.115)
        ..lineTo(w * 0.72, h * 0.108)
        ..lineTo(w * 0.775, h * 0.175)
        ..lineTo(w * 0.62, h * 0.150)
        ..lineTo(w * 0.44, h * 0.158)
        ..close(),
      fill(lit),
    );
    for (var i = 0; i < 3; i++) {
      var at = Offset(w * (0.24 + 0.20 * i), h * 0.90);
      final top = 0.52 + 0.13 * i;
      var k = 0;
      while (at.dy > h * top && k < 40) {
        final next = at + Offset(w * 0.035 * math.sin(k * 0.9 + i * 2), -h * 0.012);
        c.drawLine(at, next, stroke(const Color(0xFF4A3A28), w * 0.009));
        if (k.isEven) {
          for (final d in [-1.0, 1.0]) {
            final leaf = next + Offset(d * w * 0.032, h * 0.004 * (hash(k) - 0.5));
            c.drawOval(
              Rect.fromCenter(center: leaf, width: w * 0.052, height: w * 0.040),
              fill(mix(const Color(0xFF2E4426), const Color(0xFF7C9350), hash(k * 3 + i + d.toInt()))),
            );
          }
        }
        at = next;
        k++;
      }
    }
  });

  static void draw(
    Canvas c,
    ui.Image img,
    Offset foot,
    double height,
    Sky sky, {
    bool flip = false,
    double haze = 0,
  }) {
    final w = height * img.width / img.height;
    Gpu.sprite(
      c,
      img,
      Rect.fromLTWH(foot.dx - w / 2, foot.dy - height, w, height),
      tint: mix(sky.tint, sky.haze, haze),
      flip: flip,
    );
  }

  /// The hand's shadow on the stone, soft.
  static ui.Image handShadow(int side) =>
      Gpu.bake('handshade$side', Gpu.handBox * (90 * math.sqrt(Gpu.detail)), (c, s) {
        c.saveLayer(
          null,
          Paint()..imageFilter = ImageFilter.blur(sigmaX: s.width * 0.03, sigmaY: s.width * 0.03),
        );
        c.drawImageRect(
          Gpu.hand(side),
          Offset.zero & Size(Gpu.hand(side).width.toDouble(), Gpu.hand(side).height.toDouble()),
          Offset.zero & s,
          Paint()
            ..filterQuality = FilterQuality.medium
            ..colorFilter = const ColorFilter.mode(Color(0xFF0A0608), BlendMode.srcIn),
        );
        c.restore();
      });
}

/// What stands on the ledges (the rests) of a plan mountain: a temple, a
/// pair of cypresses, a cairn. [grow] is how far they've come up (0..1).
void drawLedges(Canvas c, Plan plan, Site site, Sky sky, {double grow = 1, double haze = 0}) {
  if (grow <= 0) return;
  for (var i = 1; i < plan.phases.length; i += 2) {
    final a = plan.edges[i], b = plan.edges[i + 1];
    final wide = (b - a) * (site.summitX - site.footX);
    if (wide < 7) continue;
    final at = site.at((a + b) / 2, plan.heightAtX((a + b) / 2)) + const Offset(0, 1.5);
    final n = i ~/ 2;
    switch (n % 3) {
      case 0:
        Props.draw(c, Props.cypress, at + Offset(-wide * 0.16, 0), wide * 0.92 * grow, sky, haze: haze);
        Props.draw(c, Props.cypress, at + Offset(wide * 0.13, 0), wide * 0.66 * grow, sky, haze: haze);
      case 1:
        Props.draw(c, Props.temple, at, wide * 0.52 * grow, sky, haze: haze);
      default:
        Props.draw(c, Props.olive, at + Offset(wide * 0.05, 0), wide * 0.74 * grow, sky, haze: haze);
    }
  }
}

/// Fires on the ledges after dark, and a beacon on the summit.
void drawBeacons(Canvas c, Plan plan, Site site, Sky sky, double t, {double size = 1}) {
  final top = site.at(1, plan.height);
  final dark = sky.night ? 1.0 : smooth((sky.u - 0.6) / 0.3);
  if (dark > 0) {
    for (var i = 1; i < plan.phases.length; i += 2) {
      final x = plan.edges[i] + (plan.edges[i + 1] - plan.edges[i]) * 0.86;
      final at = site.at(x, plan.heightAtX(x)) + Offset(0, -1.2 * size);
      final f = _flicker(t, i);
      glow(c, at, 15 * size * f, Color.fromRGBO(255, 150, 60, 0.40 * dark));
      c.drawCircle(at, 1.5 * size, fill(Color.fromRGBO(255, 222, 150, dark)));
    }
  }
  final f = _flicker(t, 99);
  final at = top + Offset(0, -4.5 * size);
  glow(c, at, 24 * size * f, Color.fromRGBO(255, 190, 90, sky.night ? 0.60 : 0.75));
  drawFlame(c, top + Offset(0, 0.5 * size), 6.5 * size, t);
}

double _flicker(double t, int i) =>
    1 + 0.10 * math.sin(t * 7.3 + i * 2) + 0.07 * math.sin(t * 12.7 + i) + 0.05 * math.sin(t * 3.1 + i * 5);

/// Flames of height [s] from [at].
void drawFlame(Canvas c, Offset at, double s, double t) {
  for (final (col, k, off) in const [
    (Color(0xD9E2502A), 1.0, 0.0),
    (Color(0xF2FA8F36), 0.74, 1.3),
    (Color(0xFFFFD873), 0.50, 2.9),
    (Color(0xFFFFF6D6), 0.27, 4.1),
  ]) {
    final hgt = s * k * (1 + 0.13 * math.sin(t * 11 + off) + 0.09 * math.sin(t * 17.3 + off * 2));
    final sway = s * k * 0.16 * math.sin(t * 6.1 + off);
    final b = s * 0.30 * k;
    c.drawPath(
      Path()
        ..moveTo(at.dx - b, at.dy - b * 0.4)
        ..cubicTo(
          at.dx - b * 1.25,
          at.dy - hgt * 0.42,
          at.dx - b * 0.1 + sway * 0.4,
          at.dy - hgt * 0.52,
          at.dx + sway,
          at.dy - hgt,
        )
        ..cubicTo(
          at.dx + b * 0.35 + sway * 0.6,
          at.dy - hgt * 0.60,
          at.dx + b * 1.35,
          at.dy - hgt * 0.38,
          at.dx + b,
          at.dy - b * 0.4,
        )
        ..quadraticBezierTo(at.dx, at.dy + b * 0.35, at.dx - b, at.dy - b * 0.4)
        ..close(),
      fill(col),
    );
  }
}

/// A campfire: stones, logs, embers, flames, sparks and smoke.
void drawCampfire(Canvas c, Offset at, double s, double t, Sky sky) {
  final f = _flicker(t, 3);
  glow(c, at + Offset(0, -s * 0.5), s * 5.2 * f, Color.fromRGBO(255, 140, 50, sky.night ? 0.34 : 0.22));
  for (var k = 0; k < 5; k++) {
    final life = (t * 0.10 + k / 5) % 1.0;
    final q = at + Offset(math.sin(t * 0.5 + k * 2) * s * 0.4 + life * s * 1.6, -s * (1.5 + 6 * life));
    glow(
      c,
      q,
      s * (0.45 + 1.1 * life),
      fade(mix(sky.haze, const Color(0xFFB8B0B0), 0.4), 0.26 * math.sin(math.pi * life)),
    );
  }
  void stone(int k) {
    final a = math.pi * 2 * k / 9;
    final p = at + Offset(math.cos(a) * s * 0.95, math.sin(a) * s * 0.30);
    final r = s * (0.52 + 0.12 * hash(k * 3));
    Gpu.sprite(
      c,
      Gpu.rock(k % Gpu.rocks),
      Rect.fromCenter(center: p + Offset(0, -r * 0.15), width: r * 1.5, height: r * 1.5),
      tint: mix(sky.tint, const Color(0xFFFFB070), 0.55),
    );
  }

  for (final k in [5, 6, 7, 8]) {
    stone(k);
  }
  for (final (a, b) in const [
    (Offset(-0.70, 0.12), Offset(0.45, -0.28)),
    (Offset(0.72, 0.10), Offset(-0.42, -0.30)),
    (Offset(-0.15, 0.22), Offset(0.10, -0.42)),
  ]) {
    final p = at + a * s, q = at + b * s;
    c.drawPath(
      taper(p, q, s * 0.21, s * 0.16),
      Paint()
        ..shader = Gradient.linear(
          p,
          q,
          const [Color(0xFF6E4A32), Color(0xFF2A1510), Color(0xFFD8581E)],
          const [0, 0.6, 1],
        ),
    );
  }
  glow(c, at, s * 0.75 * f, const Color(0xCCFF7A28));
  drawFlame(c, at + Offset(0, s * 0.05), s * 1.55, t);
  for (final k in [0, 1, 2, 3, 4]) {
    stone(k);
  }
  for (var k = 0; k < 9; k++) {
    final life = (t * (0.42 + 0.2 * hash(k)) + hash(k * 13)) % 1.0;
    final p =
        at + Offset(math.sin(t * 2.2 + k * 2) * s * 0.55 * life + life * s * 0.5, -s * (0.9 + 3.4 * life));
    c.drawCircle(p, s * 0.045 * (1 - life) + 0.35, fill(Color.fromRGBO(255, 190, 100, 1 - life)));
  }
}

/// A tuft of grass, each blade bending in the wind.
void drawTuft(Canvas c, Offset at, double s, double t, int seed, Color dark, Color lit, {int blades = 7}) {
  final back = Path(), front = Path();
  for (var k = 0; k < blades; k++) {
    final u = blades == 1 ? 0.0 : (k / (blades - 1) - 0.5) * 2;
    final len = s * (0.75 + 0.6 * hash(seed + k * 7)) * (1 - 0.28 * u.abs());
    final wind = math.sin(t * 1.4 + at.dx * 0.018 + k * 0.35) * 0.10 + math.sin(t * 3.7 + seed + k) * 0.025;
    final tip = at + Offset((u * 0.52 + wind) * len + s * 0.15 * u, -len);
    final root = at + Offset(u * s * 0.24, 0);
    final wide = s * 0.055;
    final bend = Offset(root.dx + u * s * 0.06, root.dy - len * 0.55);
    (k.isEven ? back : front)
      ..moveTo(root.dx - wide, root.dy)
      ..quadraticBezierTo(bend.dx - wide * 0.8, bend.dy, tip.dx, tip.dy)
      ..quadraticBezierTo(bend.dx + wide * 0.8, bend.dy, root.dx + wide, root.dy)
      ..close();
  }
  c
    ..drawPath(back, fill(dark))
    ..drawPath(front, fill(lit));
}

/// Fireflies wandering over [r].
void drawFireflies(Canvas c, Rect r, double t, {int count = 14, double size = 1}) {
  for (var k = 0; k < count; k++) {
    final p = Offset(
      r.left + r.width * hash(k * 7) + math.sin(t * 0.31 + k * 1.3) * 26 * size + math.sin(t * 0.9 + k) * 6,
      r.top + r.height * hash(k * 11) + math.cos(t * 0.37 + k * 2.1) * 16 * size,
    );
    final on = smooth(math.sin(t * (0.6 + 0.5 * hash(k)) + k * 2.4) * 1.5 - 0.1);
    if (on <= 0) continue;
    glow(c, p, 11 * size, Color.fromRGBO(214, 240, 110, 0.42 * on));
    c.drawCircle(p, 1.25 * size, fill(Color.fromRGBO(248, 255, 190, on)));
  }
}

/// Motes drifting in the light: dust by day.
void drawMotes(Canvas c, Rect r, double t, Color color, {int count = 26}) {
  for (var k = 0; k < count; k++) {
    final near = hash(k * 5);
    final x = r.left + (hash(k * 7) * (r.width + 60) + t * (8 + 26 * near)) % (r.width + 60) - 30;
    final y = r.top + r.height * hash(k * 13) + math.sin(t * 0.7 + k) * 16;
    final tw = 0.55 + 0.45 * math.sin(t * 1.6 + k * 2.2);
    c.drawCircle(Offset(x, y), 0.6 + 1.5 * near * near, fill(fade(color, (0.20 + 0.45 * near) * tw)));
  }
}
