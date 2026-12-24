import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/laurels.dart';
import '../core/theme.dart';
import '../scene/gpu.dart';
import '../scene/kit.dart';
import '../scene/sky.dart';

/// A laurel wreath: two curved branches of leaves, open at the top.
class WreathPainter extends CustomPainter {
  WreathPainter({required this.color, this.leafColor});
  final Color color;
  final Color? leafColor;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 * 0.86;
    final ctr = size.center(Offset.zero);
    final leaf = leafColor ?? color;
    final lit = mix(leaf, const Color(0xFFFFFFFF), 0.38), dark = mix(leaf, const Color(0xFF1A0E08), 0.45);
    for (final side in [-1.0, 1.0]) {
      // Each branch runs from the bottom up the side, stopping short of the top.
      final path = Path();
      const a0 = math.pi / 2 + 0.18, a1 = math.pi * 1.5 - 0.42;
      Offset on(double a, [double k = 1]) => ctr + Offset(side * math.cos(a) * r * k, math.sin(a) * r * k);
      for (var i = 0; i <= 20; i++) {
        final pt = on(a0 + (a1 - a0) * i / 20);
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(path, stroke(mix(color, dark, 0.4), r * 0.045));
      for (var k = 0; k < 10; k++) {
        final f = k / 9;
        final a = a0 + (a1 - a0) * (0.04 + 0.96 * f);
        final way = on(a + 0.02) - on(a - 0.02);
        final dir = math.atan2(way.dy, way.dx);
        final len = r * (0.40 - 0.10 * f);
        for (final out in [1.0, -1.0]) {
          // A leaf: two curves meeting in a point, lit on one side of its rib.
          canvas
            ..save()
            ..translate(on(a).dx, on(a).dy)
            ..rotate(dir + out * side * (0.58 - 0.12 * f));
          final wide = len * 0.24;
          Path half(double d) => Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(len * 0.42, d * wide * 2, len, 0)
            ..close();
          final up = out * side > 0;
          canvas
            ..drawPath(half(-1), fill(up ? leaf : lit))
            ..drawPath(half(1), fill(up ? dark : leaf))
            ..restore();
        }
        if (k.isOdd && r > 18) {
          canvas.drawCircle(on(a, 0.86), r * 0.045, fill(dark));
          canvas.drawCircle(on(a, 0.86) + Offset(-r * 0.012, -r * 0.014), r * 0.02, fill(lit));
        }
      }
    }
    // The ribbon that ties them.
    final tie = ctr + Offset(0, r * 0.98);
    for (final d in [-1.0, 1.0]) {
      canvas.drawPath(taper(tie, tie + Offset(d * r * 0.20, r * 0.13), r * 0.10, r * 0.05), fill(dark));
    }
    canvas.drawCircle(tie, r * 0.08, fill(lit));
  }

  @override
  bool shouldRepaint(covariant WreathPainter old) => old.color != color || old.leafColor != leafColor;
}

/// A laurel as a struck coin: dull iron with the wreath barely showing
/// until it's earned; then bronze, the wreath in gold.
class Wreath extends StatelessWidget {
  const Wreath({super.key, required this.earned, this.size = 56, this.child});
  final bool earned;
  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _DiscPainter(earned),
        child: Center(child: child),
      ),
    );
  }
}

class _DiscPainter extends CustomPainter {
  _DiscPainter(this.earned);
  final bool earned;

  @override
  void paint(Canvas canvas, Size size) {
    final ctr = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final disc = Rect.fromCircle(center: ctr, radius: r);
    final (hi, mid, lo) = earned
        ? (const Color(0xFFF3BE83), const Color(0xFFB4663A), const Color(0xFF5A2A18))
        : (const Color(0xFF6C6764), const Color(0xFF423D3D), const Color(0xFF242022));
    canvas.drawCircle(
      ctr + Offset(0, r * 0.05),
      r,
      fill(const Color(0x55000000))..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.06),
    );
    // A raised rim that turns the light, a dished face inside it.
    canvas.drawCircle(
      ctr,
      r * 0.99,
      Paint()
        ..shader = SweepGradient(
          transform: const GradientRotation(-2.3),
          colors: [hi, mid, lo, mid, mix(hi, mid, 0.5), lo, mid, hi],
        ).createShader(disc),
    );
    canvas.drawCircle(
      ctr,
      r * 0.87,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [lo, mid, mix(mid, hi, 0.55)],
        ).createShader(disc),
    );
    canvas.drawCircle(ctr, r * 0.87, stroke(fade(lo, 0.8), math.max(0.8, r * 0.025)));
    final inner = Size.square(r * 1.62);
    canvas.save();
    canvas.translate(ctr.dx - inner.width / 2, ctr.dy - inner.height / 2);
    if (earned) {
      WreathPainter(color: const Color(0xFF8A5A1E), leafColor: const Color(0xFFE8B650)).paint(canvas, inner);
    } else {
      WreathPainter(color: const Color(0xFF37322F), leafColor: const Color(0xFF55504C)).paint(canvas, inner);
    }
    canvas.restore();
    // The shine across it.
    if (earned) {
      canvas
        ..save()
        ..clipPath(Path()..addOval(disc.deflate(r * 0.02)))
        ..drawRect(
          disc,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment(-1, -0.7),
              end: Alignment(1, 0.7),
              colors: [Color(0x00FFFFFF), Color(0x38FFF3D8), Color(0x00FFFFFF), Color(0x00FFFFFF)],
              stops: [0.12, 0.28, 0.44, 1],
            ).createShader(disc),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(covariant _DiscPainter old) => old.earned != earned;
}

/// A small boulder in a skin (laurels screen, previews).
class SkinStone extends StatelessWidget {
  const SkinStone({super.key, required this.skin, this.size = 54});
  final Skin skin;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    // It rolls into place when it comes into view.
    child: TweenAnimationBuilder(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => CustomPaint(painter: _StonePainter(skin, v)),
    ),
  );
}

class _StonePainter extends CustomPainter {
  _StonePainter(this.skin, this.rolled);
  final Skin skin;
  final double rolled;
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 * 0.9;
    final ctr = size.center(Offset.zero);
    drawShadow(canvas, ctr + Offset(r * 0.12, r * 0.95), r * 2.1, r * 0.34, 0.5);
    drawStone(
      canvas,
      ctr,
      r,
      skin,
      sky: Sky.at(0.4, night: false),
      roll: 0.7,
      spin: math.pi / 2 - (1 - rolled) * 2.4,
      slot: 100 + skins.indexOf(skin),
    );
  }

  @override
  bool shouldRepaint(covariant _StonePainter old) => old.skin.id != skin.id || old.rolled != rolled;
}

/// Slides a "Laurel earned" banner in from the top whenever [watch] has one.
class LaurelBanner extends StatefulWidget {
  const LaurelBanner({super.key, required this.watch});
  final LaurelWatch watch;

  @override
  State<LaurelBanner> createState() => _LaurelBannerState();
}

class _LaurelBannerState extends State<LaurelBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );
  Laurel? _showing;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    widget.watch.addListener(_next);
    WidgetsBinding.instance.addPostFrameCallback((_) => _next());
  }

  @override
  void dispose() {
    widget.watch.removeListener(_next);
    _hide?.cancel();
    _hide = null;
    _c.dispose();
    super.dispose();
  }

  void _next() {
    if (_showing != null || !mounted) return;
    final l = widget.watch.take();
    if (l == null) return;
    HapticFeedback.mediumImpact();
    setState(() => _showing = l);
    _c.forward(from: 0);
    _hide = Timer(const Duration(milliseconds: 3400), () async {
      if (!mounted) return;
      await _c.reverse();
      if (!mounted) return;
      setState(() => _showing = null);
      _next();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = _showing;
    if (l == null) return const SizedBox.shrink();
    final p = Palette.of(context);
    final skin = l.skin == null ? null : skinById(l.skin!);
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, -1.4),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack)),
          child: Container(
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 488),
              child: Material(
                color: p.ink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Vase.gold, width: 1.2),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 18, 10),
                  child: Row(
                    children: [
                      const Wreath(
                        earned: true,
                        size: 44,
                        child: Icon(Icons.star_rounded, size: 14, color: Vase.ink),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('LAUREL EARNED', style: Type.label(p.gold, size: 10.5)),
                            const SizedBox(height: 2),
                            Text(l.name, style: Type.title(p.background, size: 16, weight: FontWeight.w700)),
                            if (skin != null)
                              Text(
                                'Unlocks the ${skin.name} stone',
                                style: Type.text(p.background.withValues(alpha: 0.7), size: 12),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
