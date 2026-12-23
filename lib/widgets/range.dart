import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/format.dart';
import '../core/plan.dart';
import '../core/stats.dart';
import '../core/theme.dart';
import '../scene/kit.dart';
import '../scene/vase.dart';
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
                  CustomPaint(painter: _RangePainter(peaks, sky, night, _picked)),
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
  Peak(this.path, this.summit, this.depth);
  final Path path;
  final Offset summit;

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
    final path = planMountain(
      prof,
      footX: foot,
      summitX: summitX,
      baseY: base,
      peakY: base - mh,
      backX: foot + mw,
    );
    out.add(Peak(path, Offset(summitX, base - mh), depth));
  }
  return out;
}

class _RangePainter extends CustomPainter {
  _RangePainter(this.peaks, this.sky, this.night, this.picked);
  final List<Peak> peaks;
  final Sky sky;
  final bool night;
  final int? picked;

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    paintSky(c, Offset.zero & size, sky, 0, bodyAt: const Offset(0.86, 0.3), bodyR: w * 0.045, still: true);
    if (peaks.isEmpty) {
      final p = Plan.standard.profile(40);
      c.drawPath(
        planMountain(p, footX: w * 0.2, summitX: w * 0.62, baseY: h * 0.86, peakY: h * 0.35, backX: w * 0.8),
        fill(fade(sky.figure, 0.18)),
      );
    }
    // Back to front.
    for (var i = peaks.length - 1; i >= 0; i--) {
      final pk = peaks[i];
      final col = mix(sky.figure, sky.mid, (pk.depth * 0.75).clamp(0.0, 0.7));
      c.drawPath(pk.path, fill(col));
      c.drawPath(pk.path, stroke(fade(sky.low, 0.35), 1));
      if (i == picked) {
        c.drawPath(pk.path, stroke(Vase.gold, 2.2));
        c.drawCircle(pk.summit - const Offset(0, 6), 3.4, fill(Vase.gold));
      }
    }
    c.drawRect(Rect.fromLTRB(0, h * 0.86, w, h), fill(night ? Vase.clay : Vase.ink));
    keyBand(
      c,
      Rect.fromLTWH(0, h * 0.86 + 4, w, h * 0.14 - 8),
      fade(night ? Vase.ink : Vase.bone, 0.35),
      unit: 2.4,
    );
  }

  @override
  bool shouldRepaint(covariant _RangePainter old) =>
      old.peaks != peaks || old.picked != picked || old.night != night;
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
          child: CustomPaint(painter: _FriezePainter(week, top, p), size: Size.infinite),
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
  _FriezePainter(this.week, this.top, this.p);
  final List<Duration> week;
  final int top;
  final Palette p;

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height;
    final night = p.brightness == Brightness.dark;
    final band = Rect.fromLTRB(0, 14, w, h - 14);
    final ground = night ? Vase.nightSoft : Vase.clay;
    final fig = night ? Vase.clay : Vase.ink;
    c.drawRect(band, fill(ground));
    keyBand(c, Rect.fromLTWH(0, 0, w, 14), fade(p.ink, 0.45), unit: 2.4);
    keyBand(c, Rect.fromLTWH(0, h - 14, w, 14), fade(p.ink, 0.45), unit: 2.4);
    final cw = w / 7;
    for (var i = 0; i < 7; i++) {
      final m = week[i].inMinutes;
      final cx = cw * (i + 0.5);
      if (m == 0) {
        c.drawLine(
          Offset(cx - cw * 0.25, band.bottom - 6),
          Offset(cx + cw * 0.25, band.bottom - 6),
          stroke(fade(fig, 0.45), 1.4),
        );
        continue;
      }
      final mh = (band.height - 12) * math.sqrt(m / top).clamp(0.12, 1.0);
      final mw = cw * 0.78;
      final path = Path()
        ..moveTo(cx - mw / 2, band.bottom)
        ..lineTo(cx - mw * 0.12, band.bottom - mh * 0.55)
        ..lineTo(cx - mw * 0.02, band.bottom - mh * 0.55)
        ..lineTo(cx + mw * 0.06, band.bottom - mh)
        ..lineTo(cx + mw / 2, band.bottom)
        ..close();
      c.drawPath(path, fill(i == 6 ? Vase.gold : fig));
      c.drawLine(
        Offset(cx - mw * 0.3, band.bottom - mh * 0.2),
        Offset(cx + mw * 0.02, band.bottom - mh * 0.78),
        stroke(fade(ground, 0.55), 1.1),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FriezePainter old) => old.week != week || old.p != p;
}
