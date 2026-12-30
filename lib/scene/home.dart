import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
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
///
/// Drawn in [HomeLayout]'s own space, in layers from back to front, so
/// the web page's first picture can be made of the same layers.
class HomeScene {
  const HomeScene(this.sky, this.t, this.view, {this.scale = 1});
  final Sky sky;
  final double t;

  /// What the window shows of the space.
  final Rect view;

  /// How much larger than the space it's shown.
  final double scale;

  static const w = HomeLayout.refW, h = HomeLayout.refH, groundY = HomeLayout.refGround;

  /// One unit of [Pose]: the stone's radius is [Pose.stoneR] of them.
  static const u = w * HomeLayout.stoneR / Pose.stoneR;
  static const stoneAt = Offset(w * HomeLayout.stoneX, groundY - u * Pose.stoneR + 1);

  static final _air = Moving(), _hills = Moving(0.02), _turf = Moving(0.045);
  static final _back = Still(), _past = Still(), _front = Still();

  /// The hill's edge at [x]: level where he stands, rolling elsewhere.
  static double _hill(double x) =>
      groundY + w * 0.012 * math.sin((x / w - 0.31) * 7.0) * smooth((x / w - 0.33) * 5);

  Rect _band(double top, double bottom) => Rect.fromLTRB(view.left, top, view.right, bottom);

  /// [live]: on screen, frame after frame.
  void drawAir(Canvas c, {bool live = true}) {
    drawSky(
      c,
      _band(view.top, groundY + 8),
      sky,
      t,
      art: const Rect.fromLTRB(0, 0, w, groundY + 8),
      sunAt: const Offset(w * HomeLayout.sunX, h * HomeLayout.sunY),
      sunR: w * HomeLayout.sunR,
      unit: w,
      cloud: 0.60,
      keep: live ? _air : null,
      scale: scale,
      // Where text sits on the sky: no stars there.
      clear: const [
        Rect.fromLTRB(0, -120, w, 204),
        Rect.fromLTWH(w * HomeLayout.summitX - 120, 252, 120, 46),
      ],
    );
    // A little dusk at the top, behind the words.
    c.drawRect(
      _band(view.top, h * 0.30),
      Paint()
        ..shader = Gradient.linear(Offset.zero, const Offset(0, h * 0.30), const [
          Color(0x4D080A18),
          Color(0x00080A18),
        ]),
    );
  }

  /// Hills, mountain, birds and the ground with its grass. [range]: past
  /// sessions, newest first, come in by [arrive].
  void drawLand(
    Canvas c, {
    required List<double> profile,
    required Plan plan,
    bool settled = true,
    double grow = 1,
    List<Plan> range = const [],
    double arrive = 1,
  }) {
    final night = sky.night;
    final ground = homeGround(night: night);
    const site = Site(
      footX: w * HomeLayout.footX,
      summitX: w * HomeLayout.summitX,
      backX: w * HomeLayout.backX,
      baseY: groundY + h * 0.012,
      peakY: h * HomeLayout.peakY,
    );
    _hills.layer(
      c,
      _band(groundY - h * 0.26, groundY + h * 0.03),
      (sky, range.length, arrive),
      t,
      scale: scale,
      (c) {
        _back.draw(c, _band(groundY - h * 0.17, groundY + 8), sky, scale: scale, (c) {
          // Always the same six screens of them, whatever the window shows.
          const from = -2.5 * w, wide = 6.0 * w;
          c
            ..save()
            ..translate(from, 0);
          drawRanges(c, wide, groundY + 6, h * 0.135, sky, seed: 4, unit: w);
          c.restore();
        });
        // Your own range, oldest furthest off.
        if (range.isNotEmpty && arrive > 0) {
          _past.draw(
            c,
            _band(groundY - h * 0.24, groundY + h * 0.03),
            (sky, range.length, range.first.total),
            scale: scale,
            alpha: arrive,
            (c) {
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
        }
        for (var i = -2; i <= 2; i++) {
          if (view.right < (i - 0.6) * w || view.left > (i + 1.6) * w) continue;
          drawMist(
            c,
            Rect.fromLTRB(i * w, groundY - h * 0.075, (i + 1) * w, groundY),
            t,
            sky.haze,
            alpha: night ? 0.30 : 0.42,
            seed: 1 + i * 40,
          );
        }
      },
    );

    void mountain(Canvas c) {
      drawMountain(c, profile, site, sky, haze: 0.05, slot: 3);
      drawLedges(c, plan, site, sky, grow: smooth((grow - 0.55) / 0.45), haze: 0.04);
    }

    if (settled) {
      _front.draw(
        c,
        const Rect.fromLTRB(w * 0.24, h * 0.28, w * 1.12, groundY + h * 0.03),
        (sky, plan.phases.join(',')),
        mountain,
        scale: scale,
      );
      drawBeacons(c, plan, site, sky, t, size: 1.15);
    } else {
      mountain(c);
    }
    // Low cloud lying across its flank.
    drawMist(
      c,
      const Rect.fromLTRB(w * 0.3, groundY - h * 0.13, w * 1.1, groundY - h * 0.05),
      t * 0.8,
      sky.haze,
      alpha: night ? 0.16 : 0.24,
      seed: 21,
    );
    drawBirds(
      c,
      const Rect.fromLTRB(w * 0.02, h * 0.33, w * 0.62, h * 0.50),
      t,
      fade(sky.figure, 0.9),
      size: w * 0.018,
    );

    // (The earth under the band is one colour.)
    final deep = groundY + h * 0.07;
    if (kIsWeb) c.drawRect(Rect.fromLTRB(view.left, deep - 1, view.right, view.bottom), fill(ground));
    _turf.layer(c, _band(groundY - w * 0.07, kIsWeb ? deep : view.bottom), sky, t, scale: scale, (c) {
      // The hill he stands on, dark earth below.
      const step = w / 40;
      final first = (view.left / step).floor() - 1, last = (view.right / step).ceil() + 1;
      final hill = Path()..moveTo(first * step, view.bottom);
      for (var i = first; i <= last; i++) {
        hill.lineTo(i * step, _hill(i * step));
      }
      hill
        ..lineTo(last * step, view.bottom)
        ..close();
      final turf = litBy(sky, const Color(0xFF6F7440)), soil = litBy(sky, const Color(0xFF5B4433));
      c.drawPath(
        hill,
        Paint()
          ..shader = Gradient.linear(
            const Offset(0, groundY - 4),
            const Offset(0, groundY + h * 0.062),
            [turf, mix(turf, soil, 0.65), mix(soil, ground, 0.55), ground],
            const [0, 0.16, 0.45, 1],
          ),
      );
      // Grass and flowers along the edge, bending in the wind.
      final gDark = litBy(sky, const Color(0xFF454C28)), gLit = litBy(sky, const Color(0xFFB3AE5C));
      const cell = w / 46;
      for (var i = (view.left / cell).floor() - 2; i <= (view.right / cell).ceil() + 1; i++) {
        final n = i + 5000;
        final x = cell * (i + hash(n * 13));
        final under = (x - stoneAt.dx).abs() < u * 2.4;
        final s = w * (0.014 + 0.024 * hash(n * 19)) * (under ? 0.5 : 1);
        final at = Offset(x, _hill(x) + 3 + 5 * hash(n * 23));
        drawTuft(c, at, s, t, n * 11, gDark, gLit, blades: 6);
        if (hash(n * 29) > 0.72 && !under) {
          final sway = math.sin(t * 1.4 + x * 0.018) * 0.10;
          c.drawCircle(
            at + Offset(s * (sway + 0.05), -s * 1.2),
            w * 0.0042,
            fill(litBy(sky, hash(n * 31) > 0.4 ? const Color(0xFFE2472E) : const Color(0xFFFFF3DC))),
          );
        }
      }
    });
  }

  void drawShadows(Canvas c, [double dx = 0]) {
    final x = stoneAt.dx + dx;
    drawShadow(c, Offset(x + u * 0.35, groundY + 2.5), u * 2.7, u * 0.34, 0.62);
    drawShadow(c, Offset(x - u * 1.7, groundY + 2.5), u * 2.1, u * 0.24, 0.45);
  }

  void drawBoulder(Canvas c, Skin skin, {double dx = 0, double turn = 0, int slot = 20}) => drawStone(
    c,
    stoneAt + Offset(dx, 0),
    u * Pose.stoneR,
    skin,
    sky: sky,
    roll: 0.6,
    spin: math.pi / 2 + turn,
    light: (-0.62, -0.42, 0.50),
    slot: slot,
  );

  void drawMan(Canvas c, Pose pose, {double dx = 0, double lean = 0}) {
    if (!Gpu.ready) return;
    final v = pose.view;
    c
      ..save()
      ..translate(stoneAt.dx + dx, groundY + 1.5)
      ..skew(-0.012 * lean, 0);
    Gpu.sprite(
      c,
      Gpu.figure(pose, lightX: -1, sky: sky),
      Rect.fromLTWH(v.left * u, -v.top * u, v.width * u, v.height * u),
      tint: sky.tint,
    );
    c.restore();
  }

  /// Dust in the light by day, fireflies at night. They come in slowly.
  void drawAlive(Canvas c) {
    final come = smooth(t / 3);
    if (come <= 0) return;
    final wide = view.width / w;
    c.saveLayer(_band(groundY - h * 0.28, groundY + 40), Paint()..color = Color.fromRGBO(0, 0, 0, come));
    if (sky.night) {
      drawFireflies(
        c,
        _band(groundY - h * 0.10, groundY + h * 0.01),
        t,
        count: (10 * wide).round(),
        size: 0.85,
      );
    } else {
      drawMotes(
        c,
        _band(groundY - h * 0.22, groundY + 8),
        t,
        mix(sky.sun, const Color(0xFFFFFFFF), 0.35),
        count: (18 * wide).round(),
      );
    }
    c.restore();
  }
}

class HomePainter extends CustomPainter {
  HomePainter(
    this.clock, {
    required this.go,
    required this.arrive,
    required this.middle,
    required this.groundY,
    required this.width,
    required this.profile,
    required this.plan,
    required this.settled,
    required this.grow,
    required this.sky,
    required this.skin,
    this.range = const [],
  }) : super(repaint: Listenable.merge([clock, go, arrive]));

  final SceneClock clock;

  /// 0 .. 1 as the climb begins: he starts to push.
  final Animation<double> go;

  /// 0 .. 1 as what's yours (past mountains, your stone) joins the web
  /// page's first picture. 1 on the phones.
  final Animation<double> arrive;

  /// Where the scene stands on the canvas: its middle, the ground line, and
  /// how wide it is ([HomeLayout.scene]).
  final double middle, groundY, width;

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

  @override
  void paint(Canvas c, Size size) {
    final t = clock.t;
    final k = width / HomeScene.w;
    final origin = Offset(middle - width / 2, groundY - HomeScene.groundY * k);
    c
      ..clipRect(Offset.zero & size)
      ..translate(origin.dx, origin.dy)
      ..scale(k);
    final view = -origin / k & size / k;
    final scene = HomeScene(sky, t, view, scale: k);
    scene
      ..drawAir(c)
      ..drawLand(
        c,
        profile: profile,
        plan: plan,
        settled: settled,
        grow: grow,
        range: range,
        arrive: arrive.value,
      );

    // Sisyphus and his stone. Waiting, he leans in and eases off; on Begin
    // he puts his back into it.
    const u = HomeScene.u;
    final g = go.value;
    final lean = math.sin(t * 1.25);
    final went = g * g * 2.3; // strides
    final dx = lean * 0.5, turn = 0.02 * lean + went * 1.1;
    scene.drawShadows(c, dx);
    final mine = skin.id == skins.first.id ? 1.0 : arrive.value;
    if (mine < 1) scene.drawBoulder(c, skins.first, dx: dx, turn: turn, slot: 21);
    if (mine > 0) {
      if (mine < 1) c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, mine));
      scene.drawBoulder(c, skin, dx: dx, turn: turn);
      if (mine < 1) c.restore();
    }
    final step = g > 0 ? (went * Pose.strides).floor() % Pose.strides : 0;
    scene.drawMan(c, Pose.pushing(step), dx: dx, lean: lean);
    if (g > 0) {
      final dust = mix(litBy(sky, const Color(0xFFDCC4A0)), sky.haze, 0.3);
      final x = HomeScene.stoneAt.dx + dx;
      for (var k = 0; k < 12; k++) {
        final life = (g * 2.6 + hash(k * 3)) % 1.0;
        final at = Offset(
          x - u * (0.4 + 2.2 * hash(k * 5)) - u * 0.6 * life,
          HomeScene.groundY - u * 0.35 * life,
        );
        glow(c, at, u * (0.12 + 0.42 * life), fade(dust, 0.5 * (1 - life) * smooth(g * 4)));
      }
    }
    scene.drawAlive(c);
  }

  @override
  bool shouldRepaint(covariant HomePainter old) => true;
}
