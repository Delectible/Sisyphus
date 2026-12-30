import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding;

import '../core/browser.dart' as browser;
import '../core/laurels.dart';
import 'kit.dart';
import 'props.dart';
import 'sky.dart';

/// The scenes' light and texture come from small programs on the graphics
/// chip (`shaders/`). Detail that doesn't change (the stone's surface, the
/// hands, the figures, loose rocks, trees) is drawn once into an image and
/// reused, so a frame stays cheap however rich the art.
abstract final class Gpu {
  static final _programs = <String, FragmentProgram>{};
  static final _shaders = <String, FragmentShader>{};
  static final _baked = <String, ui.Image>{};

  static const _names = [
    'noise', 'sky', 'stone_map', 'stone', 'mountain', 'ground', 'meadow', 'rock', 'hand', 'figure', //
    'cloudsea',
  ];

  /// How finely the reusable art is drawn (tests use less).
  static double detail = 1;

  static bool get ready => _programs.length == _names.length;

  /// Loads the programs. A device that can't run them gets plain gradients.
  static Future<void> load() async {
    if (ready) return;
    await Future.wait([
      for (final n in _names)
        FragmentProgram.fromAsset('shaders/$n.frag').then<void>((p) => _programs[n] = p).catchError((
          Object e,
        ) {
          debugPrint('Shader $n: $e');
        }),
    ]);
  }

  /// The browser gets the hardest pieces ready drawn (web/art/, made by
  /// tool/web/art.dart): some laptops need minutes to build the programs
  /// that draw them. A key here with no picture yet is on its way.
  static final _shipped = <String, ui.Image?>{};

  /// What the first scene shows (it waits for these), and all the rest.
  static final firstArt = [
    'tone',
    'slope',
    'fig-push0--1-d',
    'fig-push0--1-n',
    for (var i = 0; i < rocks; i++) 'rock$i',
  ];
  static final laterArt = [
    for (final s in [-1, 1]) ...['hand$s', 'handshade$s'],
    for (final m in ['d', 'n']) ...[
      for (var i = 1; i < Pose.strides; i++) 'fig-push$i--1-$m',
      'fig-sit-1-$m',
    ],
  ];

  /// Fetches ready-drawn pieces (browser only). One that can't be had is
  /// drawn here after all.
  static Future<void> fetch(Iterable<String> keys) async {
    if (!kIsWeb) return;
    final wanted = [
      for (final k in keys)
        if (!_shipped.containsKey(k)) k,
    ];
    for (final k in wanted) {
      _shipped[k] = null;
    }
    await Future.wait([
      for (final k in wanted)
        () async {
          try {
            final codec = await ui.instantiateImageCodec(
              (await browser.fetchArt('$k.webp') ?? await browser.fetchArt('$k.webp'))!,
            );
            _shipped[k] = (await codec.getNextFrame()).image;
          } catch (_) {
            _shipped.remove(k);
          }
        }(),
    ]);
  }

  static Future<void>? _later;

  /// Everything the browser gets ready drawn: done when the first scene's
  /// pieces are here. The rest is asked for at once too, so nothing ever
  /// draws them itself meanwhile (20 s of a frozen browser on Windows).
  static Future<void> fetchAll() {
    final first = fetch(firstArt);
    _later = fetch(laterArt);
    return first;
  }

  /// A program's shader. Each [slot] is its own, for things drawn several
  /// times in a frame with different numbers.
  static FragmentShader shader(String name, [int slot = 0]) =>
      _shaders.putIfAbsent('$name/$slot', () => _programs[name]!.fragmentShader());

  /// Draws [size] once with [paint] and keeps the picture under [key].
  static ui.Image bake(String key, Size size, void Function(Canvas c, Size s) paint) {
    if (_shipped.containsKey(key)) return _shipped[key] ?? blank;
    return _baked.putIfAbsent(key, () {
      final rec = PictureRecorder();
      final s = Size(math.max(1, size.width.roundToDouble()), math.max(1, size.height.roundToDouble()));
      paint(Canvas(rec), s);
      final pic = rec.endRecording();
      final img = pic.toImageSync(s.width.toInt(), s.height.toInt());
      pic.dispose();
      return img;
    });
  }

  /// Images live on the graphics chip and may be lost while the app is
  /// away: they're drawn again on the way back.
  static void refresh() {
    for (final i in _baked.values) {
      i.dispose();
    }
    _baked.clear();
    age++;
  }

  /// Goes up each time everything has to be drawn again.
  static int age = 0;

  /// The screen's pixels to a point: how finely [Still]s are drawn.
  static double dpr = 2;

  /// How finely an area of [pixels] is drawn (1: every pixel). A laptop's
  /// window has many times a phone's pixels and often a weaker chip.
  static double share(Size pixels, [double most = 1.5e6]) {
    final n = pixels.width * pixels.height;
    return kIsWeb && n > most ? math.sqrt(most / n) : 1;
  }

  static ui.Image get noise => bake('noise', const Size(258, 258), (c, s) {
    c.drawRect(Offset.zero & s, Paint()..shader = shader('noise'));
  });

  static void _stoneMap(Canvas c, Size s, double mode) {
    final sh = shader('stone_map', mode.toInt());
    Uniforms(sh)
      ..size(s)
      ..f(mode);
    c.drawRect(Offset.zero & s, Paint()..shader = sh);
  }

  static Size get _mapSize => const Size(1536, 768) * math.sqrt(detail);
  static ui.Image get stoneTone => bake('tone', _mapSize, (c, s) => _stoneMap(c, s, 0));
  static ui.Image get stoneSlope => bake('slope', _mapSize, (c, s) => _stoneMap(c, s, 1));

  /// Nothing: stands in where a picture can't be made.
  static ui.Image get blank => bake('blank', const Size(2, 2), (c, s) {});

  static const rocks = 6;
  static ui.Image rock(int i) => bake('rock$i', Size.square(200 * math.sqrt(detail)), (c, s) {
    final sh = shader('rock', i);
    Uniforms(sh)
      ..size(s)
      ..f(i + 1.0)
      ..v3(-0.45, -0.75, 0.5);
    c.drawRect(Offset.zero & s, Paint()..shader = sh);
  });

  /// The hand's box, in its own units (a hand is 1 from wrist to tip):
  /// 1.44 x 4.42 with the arm below it, the wrist at (0.72, 1.12).
  static const handBox = Size(1.44, 4.42);
  static ui.Image hand(int side) => bake('hand$side', handBox * (430 * detail), (c, s) {
    final sh = shader('hand', side + 1);
    Uniforms(sh)
      ..size(s)
      ..f(side < 0 ? -1 : 1)
      ..v3(-0.42, -0.62, 0.66);
    c.drawRect(Offset.zero & s, Paint()..shader = sh);
  });

  /// Draws a baked [img] into [to], in the light [tint].
  static void sprite(
    Canvas c,
    ui.Image img,
    Rect to, {
    Color tint = const Color(0xFFFFFFFF),
    double alpha = 1,
    bool flip = false,
  }) {
    final p = Paint()
      ..filterQuality = FilterQuality.medium
      ..isAntiAlias = true
      ..color = Color.fromRGBO(0, 0, 0, alpha)
      ..colorFilter = ColorFilter.mode(tint, BlendMode.modulate);
    final src = Offset.zero & Size(img.width.toDouble(), img.height.toDouble());
    if (!flip) {
      c.drawImageRect(img, src, to, p);
      return;
    }
    c
      ..save()
      ..translate(to.center.dx * 2, 0)
      ..scale(-1, 1)
      ..drawImageRect(img, src, to, p)
      ..restore();
  }

  static bool _warmed = false;

  /// Everything a session will show, asked for ahead, a piece a frame,
  /// while home is on screen: a graphics chip builds each program the first
  /// time it's used, and that would otherwise be a stutter on "Begin".
  static Future<void> warmUp({bool night = false}) async {
    if (_warmed || !ready || detail < 1) return;
    _warmed = true;
    await _later;
    final sky = Sky.at(0, night: night), home = Sky.home(night: night);
    const box = Size(8, 8);
    final jobs = <void Function()>[
      () => hand(-1),
      () => hand(1),
      for (var i = 0; i < rocks; i++) () => rock(i),
      () => bake('warm-ground', box, (c, s) {
        final sh = shader('ground', 9)..setImageSampler(0, noise, filterQuality: FilterQuality.low);
        c.drawRect(Offset.zero & s, Paint()..shader = sh);
      }),
      () => bake('warm-meadow', box, (c, s) {
        final sh = shader('meadow', 9)..setImageSampler(0, noise, filterQuality: FilterQuality.low);
        c.drawRect(Offset.zero & s, Paint()..shader = sh);
      }),
      () => Props.handShadow(-1),
      () => Props.handShadow(1),
      () => Props.cypress,
      () => Props.olive,
      () => Props.temple,
      () => Props.column,
      () => bake('warm-sea', box, (c, s) {
        final sh = shader('cloudsea', 9)..setImageSampler(0, noise, filterQuality: FilterQuality.low);
        c.drawRect(Offset.zero & s, Paint()..shader = sh);
      }),
      () => figure(Pose.sitting, lightX: 1, sky: sky),
      for (var i = 1; i < Pose.strides; i++) () => figure(Pose.pushing(i), lightX: -1, sky: home),
    ];
    var i = 0;
    void next(Duration _) {
      if (i >= jobs.length) return;
      jobs[i++]();
      // A breath between pieces, so home itself never misses a frame.
      Future<void>.delayed(const Duration(milliseconds: 60), () {
        SchedulerBinding.instance.addPostFrameCallback(next);
        WidgetsBinding.instance.ensureVisualUpdate();
      });
    }

    SchedulerBinding.instance.addPostFrameCallback(next);
  }

  /// Sisyphus in [pose], lit from the left (-1) or the right (1).
  static ui.Image figure(Pose pose, {required double lightX, required Sky sky}) {
    final warm = sky.night ? 'n' : 'd';
    return bake(
      'fig-${pose.name}-${lightX.sign.toInt()}-$warm',
      Size(pose.view.width, pose.view.height) * (300 * detail),
      (c, s) {
        final sh = shader('figure', pose.name.hashCode ^ lightX.sign.toInt());
        final u = Uniforms(sh)
          ..size(s)
          ..v4(pose.view.left, pose.view.top, pose.view.width, pose.view.height)
          ..v3(0.72 * lightX.sign, -0.55, 0.42);
        for (final (x, y, z) in pose.joints) {
          u.v3(x, y, z);
        }
        u
          ..v2(pose.face.$1, pose.face.$2)
          ..v2(pose.toeN.$1, pose.toeN.$2)
          ..v2(pose.toeF.$1, pose.toeF.$2)
          ..v3(1.45, 1.30, 1.08)
          ..v3(0.36, 0.40, 0.50)
          ..v3(sky.night ? 0.5 : 1.0, sky.night ? 0.6 : 0.72, sky.night ? 0.9 : 0.42);
        c.drawRect(Offset.zero & s, Paint()..shader = sh);
      },
    );
  }
}

/// A part of a scene that keeps still: drawn once into an image and shown
/// from there until its [key] changes.
class Still {
  ui.Image? _img;
  Object? _key;

  void draw(
    Canvas c,
    Rect r,
    Object key,
    void Function(Canvas c) paint, {
    double scale = 1,
    double alpha = 1,
  }) {
    // [scale]: how much larger the canvas shows it.
    final px = Gpu.dpr * scale;
    final k = (r, key, Gpu.age, px);
    if (_key != k) {
      final rec = PictureRecorder();
      final pc = Canvas(rec)
        ..scale(px)
        ..translate(-r.left, -r.top);
      paint(pc);
      final pic = rec.endRecording();
      _img?.dispose();
      _img = pic.toImageSync((r.width * px).ceil(), (r.height * px).ceil());
      pic.dispose();
      _key = k;
    }
    final img = _img!;
    c.drawImageRect(
      img,
      Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
      r.topLeft & Size(img.width / px, img.height / px),
      Paint()
        ..filterQuality = FilterQuality.low
        ..color = Color.fromRGBO(255, 255, 255, alpha),
    );
  }
}

/// A big area filled by a program that changes slowly (the sky): kept as an
/// image and drawn afresh [Moving.rate] times a second, or at once when its
/// [key] changes. Clouds drift a few points a second, so nothing shows; each
/// frame in between costs next to nothing.
class Moving {
  /// [phase] (seconds): layers of one scene take turns, not the same frame.
  Moving([this.phase = 0]);
  final double phase;

  /// Pictures a second. A browser's sky makes do with fewer: half a pixel of
  /// drift in between.
  static const rate = kIsWeb ? 8 : 15;
  ui.Image? _img;
  Object? _key;
  double _t = 0;

  /// A layer of small things that sway or drift, in [paint] on nothing: all
  /// of them one image, painted again [rate] times a second.
  void layer(
    Canvas c,
    Rect r,
    Object key,
    double t,
    void Function(Canvas c) paint, {
    double scale = 1,
    int rate = 15,
  }) {
    // (Phones: straight on. Tests as well.)
    if (!kIsWeb) return paint(c);
    final px = Gpu.dpr * scale * Gpu.share(r.size * (Gpu.dpr * scale));
    final k = (r, key, Gpu.age, px);
    if (_key != k || t < _t || t - _t > 1 / rate - 0.004) {
      final rec = PictureRecorder();
      paint(
        Canvas(rec)
          ..scale(px)
          ..translate(-r.left, -r.top),
      );
      final pic = rec.endRecording();
      _img?.dispose();
      _img = pic.toImageSync((r.width * px).ceil(), (r.height * px).ceil());
      pic.dispose();
      _t = _key == k ? t : t - phase;
      _key = k;
    }
    _show(c, _img!, r, px);
  }

  void draw(
    Canvas c,
    Rect r,
    Object key,
    double t,
    Shader sh,
    Offset origin, {
    double scale = 1,
    bool now = false,
    double fine = 1,
  }) {
    final px = Gpu.dpr * scale * fine * Gpu.share(r.size * (Gpu.dpr * scale * fine));
    final k = (r.size, key, Gpu.age, px);
    // (Half a frame of slack: a step of the clock is never quite even.)
    if (now || _key != k || t < _t || t - _t > 1 / rate - 0.004) {
      _img?.dispose();
      _img = _render(r, px, sh, origin);
      _t = _key == k ? t : t - phase;
      _key = k;
    }
    _show(c, _img!, r, px);
  }
}

ui.Image _render(Rect r, double px, Shader sh, Offset origin) {
  final rec = PictureRecorder();
  Canvas(rec)
    ..scale(px)
    ..translate(origin.dx - r.left, origin.dy - r.top)
    ..drawRect(r.shift(-origin), Paint()..shader = sh);
  final pic = rec.endRecording();
  final img = pic.toImageSync((r.width * px).ceil(), (r.height * px).ceil());
  pic.dispose();
  return img;
}

void _show(Canvas c, ui.Image img, Rect r, double px) => c.drawImageRect(
  img,
  Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
  r.topLeft & Size(img.width / px, img.height / px),
  Paint()..filterQuality = FilterQuality.low,
);

/// Fills [r] with a program that changes every frame (the ground). In a big
/// browser window it's drawn a little coarser.
void fillArea(Canvas c, Rect r, Shader sh) {
  final share = Gpu.share(r.size * Gpu.dpr, 1.1e6);
  if (share == 1) {
    c.drawRect(r, Paint()..shader = sh);
    return;
  }
  final px = Gpu.dpr * share;
  final img = _render(r, px, sh, Offset.zero);
  _show(c, img, r, px);
  img.dispose();
}

/// Fills a shader's numbers in order.
class Uniforms {
  Uniforms(this.sh);
  final FragmentShader sh;
  int _i = 0;

  void f(double v) => sh.setFloat(_i++, v);
  void v2(double a, double b) {
    f(a);
    f(b);
  }

  void v3(double a, double b, double c) {
    v2(a, b);
    f(c);
  }

  void v4(double a, double b, double c, double d) {
    v2(a, b);
    v2(c, d);
  }

  void size(Size s) => v2(s.width, s.height);
  void at(Offset o) => v2(o.dx, o.dy);
  void rect(Rect? r) => r == null ? v4(0, 0, 0, 0) : v4(r.left, r.top, r.width, r.height);
  void colour(Color c) => v3(c.r, c.g, c.b);
  void light(Light l) => v3(l.r, l.g, l.b);
  void noise([int slot = 0]) => sh.setImageSampler(slot, Gpu.noise, filterQuality: FilterQuality.low);
}

/// Sisyphus's joints: pelvis, chest, head, near elbow and hand, far elbow
/// and hand, near knee and ankle, far knee and ankle.
class Pose {
  const Pose(
    this.name,
    this.view,
    this.joints, {
    this.face = const (1, 0),
    this.toeN = const (1, 0),
    this.toeF = const (1, 0),
  });

  final String name;

  /// What's in the picture: left, top (y up), width, height.
  final ({double left, double top, double width, double height}) view;
  final List<(double, double, double)> joints;
  final (double, double) face, toeN, toeF;

  /// Leaning into the stone. The stone's foot is at (0, 0), its radius
  /// [stoneR]. [step] is how far through a stride (0..1).
  factory Pose.pushing(int step) {
    final f = step / strides;
    const pelvis = (-1.60, 0.79);
    (double, double) foot(double at) {
      final a = at * 2 * math.pi;
      return (pelvis.$1 - 0.22 + 0.46 * math.cos(a), 0.085 + 0.16 * math.max(0, -math.sin(a)));
    }

    final n = foot(f + 0.13), b = foot(f + 0.60);
    final kn = _knee(pelvis, n, 1), kb = _knee(pelvis, b, 1);
    (double, double) toe((double, double) a) => a.$2 > 0.10 ? const (0.86, -0.5) : const (1.0, 0.0);
    final bob = 0.012 * math.cos(f * 4 * math.pi);
    return Pose(
      'push$step',
      (left: -2.62, top: 1.68, width: 2.05, height: 1.74),
      [
        (pelvis.$1, pelvis.$2 + bob, 0),
        (-1.235, 1.085 + bob, 0),
        (-1.045, 1.275 + bob, 0),
        (-1.075, 0.855, 0.20),
        (-0.835, 0.935, 0.15),
        (-0.975, 1.02, -0.20),
        (-0.800, 1.140, -0.15),
        (kn.$1, kn.$2, 0.10),
        (n.$1, n.$2, 0.10),
        (kb.$1, kb.$2, -0.10),
        (b.$1, b.$2, -0.10),
      ],
      face: (0.94, -0.34),
      toeN: toe(n),
      toeF: toe(b),
    );
  }

  /// Standing at the foot of the mountain with his arms out for the stone
  /// (it isn't there yet), and taking its weight. For the way in from
  /// dingodigital.app; same place and scale as [Pose.pushing].
  static final waiting = _standing(
    'wait',
    (-1.66, 0.835),
    (-1.575, 1.297),
    (-1.515, 1.560),
    (-1.40, 0.085),
    (-1.90, 0.085),
    const [(-1.310, 1.255, 0.20), (-1.070, 1.330, 0.15), (-1.330, 1.350, -0.20), (-1.095, 1.455, -0.15)],
    (0.985, -0.17),
  );
  static final catching = _standing(
    'catch',
    (-1.68, 0.775),
    (-1.380, 1.140),
    (-1.215, 1.350),
    (-1.46, 0.085),
    (-2.08, 0.085),
    const [(-1.110, 1.000, 0.20), (-0.845, 1.000, 0.15), (-1.080, 1.100, -0.20), (-0.810, 1.130, -0.15)],
    (0.96, -0.28),
  );

  static Pose _standing(
    String name,
    (double, double) pelvis,
    (double, double) chest,
    (double, double) head,
    (double, double) near,
    (double, double) far,
    List<(double, double, double)> arms,
    (double, double) face,
  ) {
    final kn = _knee(pelvis, near, 1), kf = _knee(pelvis, far, 1);
    return Pose(
      name,
      (left: -2.62, top: 1.80, width: 2.05, height: 1.86),
      [
        (pelvis.$1, pelvis.$2, 0),
        (chest.$1, chest.$2, 0),
        (head.$1, head.$2, 0),
        ...arms,
        (kn.$1, kn.$2, 0.10),
        (near.$1, near.$2, 0.10),
        (kf.$1, kf.$2, -0.10),
        (far.$1, far.$2, -0.10),
      ],
      face: face,
    );
  }

  static const strides = 10;
  static const stoneR = 0.83;

  /// The knee of a leg from hip [h] to ankle [a], bending toward [way].
  static (double, double) _knee((double, double) h, (double, double) a, double way) {
    const l = 0.435;
    final dx = a.$1 - h.$1, dy = a.$2 - h.$2;
    final d = math.min(math.sqrt(dx * dx + dy * dy), l * 1.98);
    final off = math.sqrt(math.max(0, l * l - d * d / 4));
    final n = math.sqrt(dx * dx + dy * dy);
    return (h.$1 + dx / 2 - dy / n * off * way, h.$2 + dy / 2 + dx / n * off * way);
  }

  /// Sitting back against the stone (behind him, to the left), looking
  /// right. The ground is y = 0, his hips at x = 0.
  static const sitting = Pose(
    'sit',
    (left: -0.48, top: 1.16, width: 1.56, height: 1.22),
    [
      (0.0, 0.135, 0),
      (-0.105, 0.590, 0),
      (-0.045, 0.875, 0),
      (0.120, 0.445, 0.21),
      (0.375, 0.560, 0.16),
      (-0.255, 0.390, -0.21),
      (-0.330, 0.100, -0.20),
      (0.400, 0.455, 0.12),
      (0.500, 0.085, 0.12),
      (0.455, 0.300, -0.12),
      (0.800, 0.080, -0.12),
    ],
    face: (0.985, 0.17),
  );
}

/// The boulder: a ball of [skin] at [center], turned by [roll], lit by the
/// sky's sun from [light] (x, y down, z toward us).
void drawStone(
  Canvas c,
  Offset center,
  double r,
  Skin skin, {
  required Sky sky,
  double roll = 0,
  double spin = 0,
  (double, double, double) light = (-0.55, -0.62, 0.56),
  double flash = 0,
  int slot = 0,
}) {
  if (!Gpu.ready) {
    c.drawCircle(
      center,
      r,
      Paint()
        ..shader = Gradient.radial(
          center + Offset(light.$1, light.$2) * (r * 0.6),
          r * 1.6,
          [skin.lit, skin.base, skin.shade],
          [0, 0.4, 1],
        ),
    );
    return;
  }
  final sh = Gpu.shader('stone', slot);
  final n = math.sqrt(light.$1 * light.$1 + light.$2 * light.$2 + light.$3 * light.$3);
  final sun = sky.sunLight, air = sky.airLight;
  Uniforms(sh)
    ..at(center)
    ..f(r / 0.97)
    ..f(roll)
    ..f(spin)
    ..v3(light.$1 / n, light.$2 / n, light.$3 / n)
    ..v3(sun.r * 1.25 + flash, sun.g * 1.25 + flash, sun.b * 1.25 + flash * 1.1)
    ..v3(air.r + flash * 0.3, air.g + flash * 0.3, air.b + flash * 0.4)
    ..light(sky.earthLight)
    ..colour(skin.base)
    ..colour(skin.lit)
    ..colour(skin.shade)
    ..f(skin.metal ? 1 : 0)
    ..f(skin.veined ? 1 : 0)
    ..f(skin.metal || skin.veined ? 0 : (skin.id == 'moss' ? 0.95 : 0.42))
    ..f(((r - 24) / 90).clamp(0.0, 1.0));
  sh
    ..setImageSampler(0, Gpu.stoneTone, filterQuality: FilterQuality.medium)
    ..setImageSampler(1, Gpu.stoneSlope, filterQuality: FilterQuality.medium)
    ..setImageSampler(2, Gpu.noise, filterQuality: FilterQuality.low);
  c.drawRect(Rect.fromCircle(center: center, radius: r * 1.08), Paint()..shader = sh);
}

/// A soft shadow lying on level ground.
void drawShadow(Canvas c, Offset at, double w, double h, double alpha) {
  c
    ..save()
    ..translate(at.dx, at.dy)
    ..scale(1, h / w);
  c.drawCircle(
    Offset.zero,
    w / 2,
    Paint()
      ..shader = Gradient.radial(
        Offset.zero,
        w / 2,
        [Color.fromRGBO(8, 6, 14, alpha), Color.fromRGBO(8, 6, 14, alpha * 0.45), const Color(0x0008060E)],
        [0, 0.5, 1],
      ),
  );
  c.restore();
}

/// A soft glow.
void glow(Canvas c, Offset at, double radius, Color color) {
  if (radius <= 0) return;
  c.drawCircle(
    at,
    radius,
    Paint()..shader = Gradient.radial(at, radius, [color, fade(color, 0.35), fade(color, 0)], [0, 0.35, 1]),
  );
}
