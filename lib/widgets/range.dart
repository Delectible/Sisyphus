import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/plan.dart';
import '../core/stats.dart';
import '../core/theme.dart';
import '../scene/gpu.dart';
import '../scene/kit.dart';
import '../scene/mountain.dart';
import '../scene/props.dart';
import '../scene/sky.dart';
import '../screens/home_screen.dart' show planOf;

/// Your range: every finished session stands as its own mountain, shaped
/// by its real lengths, the newest in front. Tap one for its day and label.
class RangeView extends StatefulWidget {
  const RangeView({super.key, required this.records, this.height = 220});

  /// Newest first (as Stats keeps them).
  final List<SessionRecord> records;
  final double height;

  @override
  State<RangeView> createState() => _RangeViewState();
}

class _RangeViewState extends State<RangeView> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final night = Theme.of(context).brightness == Brightness.dark;
    final sky = Sky.home(night: night);
    final recs = widget.records;
    final picked = _picked != null && _picked! < recs.length ? recs[_picked!] : null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: widget.height,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = Size(box.maxWidth, widget.height);
            final peaks = layoutRange([for (final r in recs) planOf(r)], size);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) {
                // The frontmost mountain under the finger.
                for (var i = 0; i < peaks.length; i++) {
                  if (peaks[i].path.contains(d.localPosition)) {
                    HapticFeedback.selectionClick();
                    setState(() => _picked = _picked == i ? null : i);
                    return;
                  }
                }
                setState(() => _picked = null);
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  TweenAnimationBuilder(
                    // The mountains rise one after another as the page opens.
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 1300),
                    builder: (context, rise, _) =>
                        CustomPaint(painter: _RangePainter(peaks, sky, _picked, rise)),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    top: 12,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: picked == null
                          ? Text(
                              recs.isEmpty
                                  ? 'Your first mountain will stand here.'
                                  : 'YOUR RANGE  ·  tap a mountain',
                              key: const ValueKey('hint'),
                              style: recs.isEmpty
                                  ? Type.text(sky.text, size: 13.5, weight: FontWeight.w500)
                                  : Type.label(sky.text, size: 11),
                            )
                          : Column(
                              key: ValueKey(_picked),
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${date(picked.start)}, ${timeOfDay(picked.start)}',
                                  style: Type.text(sky.text, size: 14, weight: FontWeight.w600),
                                ),
                                Text(
                                  [
                                    ?picked.label,
                                    '${span(picked.focus)} focus',
                                    '${picked.climbsDone} of ${picked.climbsPlanned} climbs',
                                  ].join('  ·  '),
                                  style: Type.text(sky.text, size: 12.5),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// One mountain of the range, placed.
class Peak {
  Peak(this.path, this.site, this.profile, this.depth);
  final Path path;
  final Site site;
  final List<double> profile;
  Offset get summit => site.at(1, profile.last);

  /// 0 = the front row.
  final double depth;
}

/// Lays the range out in [size]: newest (index 0) in front and lowest,
/// older ones further back, higher on the page and smaller. Returned
/// front to back.
List<Peak> layoutRange(List<Plan> plans, Size size) {
  final w = size.width, h = size.height;
  final ground = h * 0.86;
  final out = <Peak>[];
  final n = plans.length;
  for (var i = 0; i < n; i++) {
    final p = plans[i];
    // Rows of five, each further back.
    final row = i ~/ 5, col = i % 5;
    final depth = row / math.max(1, (n - 1) ~/ 5 + 1);
    final scale = 1 - 0.13 * row.clamp(0, 5);
    final base = ground - row * h * 0.07;
    final mins = p.total.clamp(10.0, 300.0);
    final mw = w * (0.2 + 0.22 * math.sqrt(mins / 300)) * scale;
    final mh = h * (0.18 + 0.4 * math.sqrt(mins / 300)) * scale;
    final slot = (col + 0.5 + (row.isOdd ? 0.5 : 0) + (hash(i * 7) - 0.5) * 0.4) / 5.5;
    final foot = w * slot - mw * 0.45;
    final summitX = foot + mw * 0.72;
    final prof = p.profile(28, seed: i + 11);
    final site = Site(footX: foot, summitX: summitX, backX: foot + mw * 1.1, baseY: base, peakY: base - mh);
    out.add(Peak(mountainPath(prof, site, seed: i + 11), site, prof, depth));
  }
  return out;
}

class _RangePainter extends CustomPainter {
  _RangePainter(this.peaks, this.sky, this.picked, this.rise);
  final List<Peak> peaks;
  final Sky sky;
  final int? picked;
  final double rise;

  static final _still = Still();

  void _scene(Canvas c, Size size, double rise) {
    final w = size.width, h = size.height;
    drawSky(
      c,
      Rect.fromLTWH(0, 0, w, h * 0.88),
      sky,
      40,
      sunAt: Offset(w * 0.86, h * 0.42),
      sunR: w * 0.042,
      unit: w,
      cloud: 0.5,
      clear: [Rect.fromLTWH(0, 0, w * 0.8, h * 0.28)],
    );
    drawRanges(c, w, h * 0.87, h * 0.26, sky, seed: 6, lightX: 0.7);
    if (peaks.isEmpty) {
      drawMountain(
        c,
        Plan.standard.profile(40),
        Site(footX: w * 0.2, summitX: w * 0.62, backX: w * 0.88, baseY: h * 0.88, peakY: h * 0.35),
        sky,
        lightX: 0.7,
        haze: 0.72,
        slot: 30,
      );
    }
    // Back to front, each up out of the ground in turn.
    for (var i = peaks.length - 1; i >= 0; i--) {
      final pk = peaks[i];
      final n = peaks.length;
      final up = Curves.easeOutCubic.transform(((rise * 1.8 - 0.8 * i / n)).clamp(0.0, 1.0));
      if (up <= 0) continue;
      c
        ..save()
        ..translate(0, pk.site.baseY)
        ..scale(1, up)
        ..translate(0, -pk.site.baseY);
      drawMountain(
        c,
        pk.profile,
        pk.site,
        sky,
        lightX: 0.7,
        haze: (0.05 + pk.depth * 0.75).clamp(0.0, 0.7),
        seed: i + 11,
        slot: 40 + i,
        path: pk.path,
      );
      c.restore();
    }
    // The ground before them.
    final foot = Rect.fromLTRB(0, h * 0.85, w, h);
    final hill = Path()..moveTo(0, h);
    for (var i = 0; i <= 24; i++) {
      hill.lineTo(w * i / 24, foot.top + h * 0.012 * math.sin(i * 0.7));
    }
    hill
      ..lineTo(w, h)
      ..close();
    c.drawPath(
      hill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            litBy(sky, const Color(0xFF7C8348)),
            litBy(sky, const Color(0xFF4A4A2C)),
            litBy(sky, const Color(0xFF2A231C)),
          ],
        ).createShader(foot),
    );
    for (var i = 0; i < 34; i++) {
      drawTuft(
        c,
        Offset(w * (i + hash(i * 7)) / 34, foot.top + h * (0.02 + 0.06 * hash(i * 3))),
        h * 0.035,
        1.0 + i,
        i * 5,
        litBy(sky, const Color(0xFF454C28)),
        litBy(sky, const Color(0xFFA9A658)),
        blades: 5,
      );
    }
  }

  @override
  void paint(Canvas c, Size size) {
    if (rise < 1) {
      _scene(c, size, rise);
    } else {
      _still.draw(c, Offset.zero & size, (sky, peaks.length, peaks.isEmpty ? 0 : peaks.first.summit), (c) {
        _scene(c, size, 1);
      });
    }
    final i = picked;
    if (i != null && i < peaks.length) {
      final pk = peaks[i];
      c
        ..drawPath(
          pk.path,
          stroke(fade(Vase.gold, 0.35), 6)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        )
        ..drawPath(pk.path, stroke(const Color(0xFFFFD27A), 1.6));
      glow(c, pk.summit, 16, fade(Vase.gold, 0.8));
      c.drawCircle(pk.summit, 3, fill(const Color(0xFFFFF3CF)));
    }
  }

  @override
  bool shouldRepaint(covariant _RangePainter old) =>
      old.rise != rise || old.peaks.length != peaks.length || old.picked != picked || old.sky != sky;
}

/// The week as a frieze: seven small mountains in a band between two Greek
/// keys, each as tall as that day's focus; today's in gold.
class WeekFrieze extends StatelessWidget {
  const WeekFrieze({super.key, required this.week});

  /// Focus per day, oldest first, today last.
  final List<Duration> week;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final today = DateTime.now();
    final top = math.max(30, week.map((d) => d.inMinutes).fold(0, math.max));
    return Column(
      children: [
        SizedBox(
          height: 108,
          child: TweenAnimationBuilder(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 1100),
            builder: (context, rise, _) =>
                CustomPaint(painter: _FriezePainter(week, top, p, rise), size: Size.infinite),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Column(
                  children: [
                    Text(
                      names[today.subtract(Duration(days: 6 - i)).weekday - 1],
                      style: Type.label(i == 6 ? p.ink : p.muted, size: 10.5),
                    ),
                    Text(week[i].inMinutes > 0 ? span(week[i]) : '–', style: Type.text(p.muted, size: 11)),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _FriezePainter extends CustomPainter {
  _FriezePainter(this.week, this.top, this.p, this.rise);
  final List<Duration> week;
  final int top;
  final Palette p;
  final double rise;

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final night = p.brightness == Brightness.dark;
    final sky = Sky.at(night ? 0.3 : 0.12, night: night), gold = Sky.at(0.8, night: false);
    final band = Rect.fromLTRB(0, 14, w, h - 14);
    c
      ..save()
      ..clipRect(band)
      ..drawRect(
        band,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [mix(sky.top, sky.mid, 0.3), sky.mid, sky.low],
          ).createShader(band),
      );
    drawRanges(c, w, band.bottom, band.height * 0.34, sky, seed: 8);
    meander(c, Rect.fromLTWH(0, 0, w, 14), fade(p.ink, 0.45), unit: 2.4);
    final cw = w / 7;
    for (var i = 0; i < 7; i++) {
      final m = week[i].inMinutes;
      final cx = cw * (i + 0.5);
      if (m == 0) {
        for (var k = -1; k <= 1; k++) {
          drawTuft(
            c,
            Offset(cx + k * cw * 0.16, band.bottom + 1),
            7,
            1.0 + i + k,
            i * 3 + k,
            litBy(sky, const Color(0xFF454C28)),
            litBy(sky, const Color(0xFFA9A658)),
            blades: 5,
          );
        }
        continue;
      }
      final up = Curves.easeOutBack.transform((rise * 1.7 - i * 0.1).clamp(0.0, 1.0));
      final mh = (band.height - 10) * math.sqrt(m / top).clamp(0.16, 1.0) * up;
      final today = i == 6;
      if (today) glow(c, Offset(cx + cw * 0.06, band.bottom - mh), cw * 0.6, fade(Vase.gold, 0.55 * up));
      drawMountain(
        c,
        const [0, 0.16, 0.30, 0.42, 0.55, 0.57, 0.72, 0.87, 1],
        Site(
          footX: cx - cw * 0.50,
          summitX: cx + cw * 0.05,
          backX: cx + cw * 0.52,
          baseY: band.bottom + 2,
          peakY: band.bottom - mh,
        ),
        today ? gold : sky,
        haze: today ? 0 : 0.12,
        trail: false,
        seed: i + 2,
        slot: 60 + i,
      );
    }
    c.restore();
    meander(c, Rect.fromLTWH(0, h - 14, w, 14), fade(p.ink, 0.45), unit: 2.4);
  }

  @override
  bool shouldRepaint(covariant _FriezePainter old) => old.rise != rise || old.week != week || old.p != p;
}
