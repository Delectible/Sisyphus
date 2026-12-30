import 'dart:math' as math;
import 'dart:ui';

export '../core/plan.dart' show hash;

/// Small drawing helpers shared by the scenes.

double smooth(double x) {
  final c = x.clamp(0.0, 1.0);
  return c * c * (3 - 2 * c);
}

Color mix(Color a, Color b, double t) => Color.lerp(a, b, t.clamp(0.0, 1.0))!;

Color fade(Color c, double alpha) => c.withValues(alpha: (c.a * alpha).clamp(0.0, 1.0));

Paint fill(Color c) => Paint()
  ..color = c
  ..isAntiAlias = true;

Paint stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..isAntiAlias = true;

/// A rounded line between two points, thicker at [a] than at [b].
Path taper(Offset a, Offset b, double wa, double wb) {
  final d = b - a;
  final len = d.distance;
  if (len == 0) return Path()..addOval(Rect.fromCircle(center: a, radius: wa / 2));
  final n = Offset(-d.dy / len, d.dx / len);
  return Path()
    ..moveTo(a.dx + n.dx * wa / 2, a.dy + n.dy * wa / 2)
    ..lineTo(b.dx + n.dx * wb / 2, b.dy + n.dy * wb / 2)
    ..arcToPoint(b - n * (wb / 2), radius: Radius.circular(wb / 2), clockwise: false)
    ..lineTo(a.dx - n.dx * wa / 2, a.dy - n.dy * wa / 2)
    ..arcToPoint(a + n * (wa / 2), radius: Radius.circular(wa / 2), clockwise: false)
    ..close();
}

/// A Greek key (meander) band along [r]'s width, centred vertically.
void meander(Canvas c, Rect r, Color color, {double unit = 6}) {
  final paint = stroke(color, unit * 0.32)..strokeCap = StrokeCap.square;
  final cell = unit * 4;
  final n = (r.width / cell).floor();
  if (n <= 0) return;
  final x0 = r.left + (r.width - n * cell) / 2;
  final top = r.center.dy - unit * 1.5;
  final path = Path()..moveTo(x0, top + unit * 3);
  for (var i = 0; i < n; i++) {
    final x = x0 + i * cell;
    path
      ..lineTo(x, top + unit * 3)
      ..lineTo(x, top)
      ..lineTo(x + unit * 3, top)
      ..lineTo(x + unit * 3, top + unit * 2)
      ..lineTo(x + unit, top + unit * 2)
      ..lineTo(x + unit, top + unit)
      ..lineTo(x + unit * 2, top + unit)
      ..moveTo(x + unit * 3, top + unit * 3)
      ..lineTo(x + cell, top + unit * 3);
  }
  c.drawPath(path, paint);
  c.drawLine(Offset(x0, top - unit), Offset(x0 + n * cell, top - unit), paint);
  c.drawLine(Offset(x0, top + unit * 4), Offset(x0 + n * cell, top + unit * 4), paint);
}

/// The sky the timer stands in: no stars through it.
Rect timerSky(Size s) {
  final w = math.min(s.width * 0.76, s.height * 0.55);
  return Rect.fromLTWH((s.width - w) / 2, 0, w, s.height * 0.235);
}
