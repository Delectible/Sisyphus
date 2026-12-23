// Writes the web page's first picture (before Flutter has loaded) into
// web/index.html, between the FIRST-FRAME markers: the home screen's sky,
// sun or moon, mountain and Sisyphus with his stone, by day and by night,
// in the same colours and places as the app's own first frame.
//   dart run tool/web/first_frame.dart
// Run it again whenever HomeLayout, Plan or the home colours change.
import 'dart:io';
import 'dart:math' as math;

import 'package:sisyphus/core/plan.dart';
import 'package:sisyphus/core/stone.dart';

// The home sky (Sky.home in lib/scene/vase.dart) and the vase colours.
const day = (
  top: '#B65634',
  mid: '#C9683E',
  low: '#D98150',
  figure: '#1D1613',
  ground: '#1D1613',
  body: '#F0E3C9',
);
const night = (
  top: '#130E0E',
  mid: '#1B1414',
  low: '#281C19',
  figure: '#C9683E',
  ground: '#C9683E',
  body: '#F0E3C9',
);
const granite = (base: '#8C867B', shade: '#433F3A', lit: '#BDB6A8');
const gold = '#E2AE4A', ink = '#1D1613';

String n(double v) => v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');

String pts(Iterable<(double, double)> p) => p.map((q) => '${n(q.$1)},${n(q.$2)}').join(' ');

void main() {
  // The sky, mountain and ground, in a 1000 x 1000 box stretched over the
  // painting (x by its width, y by its height), as HomePainter places them.
  const s = 1000.0;
  final g = HomeLayout.ground * s;
  final b = HomeLayout.bands;
  final prof = Plan.standard.profile(HomeLayout.samples);
  final foot = HomeLayout.footX * s, summit = HomeLayout.summitX * s, peak = HomeLayout.peakY * s;
  final outline = mountainOutline(
    prof,
    footX: foot,
    summitX: summit,
    baseY: g,
    peakY: peak,
    backX: HomeLayout.backX * s,
  );
  // inciseMountain: the same line, a little inside the slope.
  final inset = (g - peak) * 0.06;
  final incise = <(double, double)>[];
  final last = prof.length - 1;
  for (var k = 2; k <= last - 1; k++) {
    final y = g - (g - peak) * prof[k] + inset;
    if (y > g - inset * 0.5) continue;
    incise.add((foot + (summit - foot) * k / last, y));
  }
  final land =
      '<svg class="ff-land" viewBox="0 0 1000 1000" preserveAspectRatio="none" aria-hidden="true">'
      '<rect class="ff-top" width="1000" height="${n(g * b[1] + 1)}"/>'
      '<rect class="ff-mid" y="${n(g * b[1])}" width="1000" height="${n(g * (b[2] - b[1]) + 1)}"/>'
      '<rect class="ff-low" y="${n(g * b[2])}" width="1000" height="${n(g * (1 - b[2]) + 1)}"/>'
      '<polygon class="ff-fig" points="${pts(outline)}"/>'
      '<polyline class="ff-incise" points="${pts(incise)}" fill="none" stroke-width="1.2" vector-effect="non-scaling-stroke"/>'
      '<rect class="ff-ground" y="${n(g)}" width="1000" height="${n(s - g)}"/>'
      '</svg>';
  // The gold point at the summit (a separate dot so it stays round).
  final summitY = HomeLayout.ground - (HomeLayout.ground - HomeLayout.peakY) * prof.last;

  // Sisyphus and the stone: a square box HomeLayout.figureW of the width,
  // 100 units across; the stone reaches past its right edge.
  final shapes = pusher();
  final parts = StringBuffer();
  for (final sh in shapes.skip(1)) {
    switch (sh) {
      case Disc(:final x, :final y, :final r):
        parts.write('<circle cx="${n(x)}" cy="${n(y)}" r="${n(r)}"/>');
      case Poly(:final points):
        parts.write('<polygon points="${pts(points)}"/>');
    }
  }
  final stone = shapes.first as Disc;
  // flatBoulder: shade, the face (a disc moved toward the light), the lit
  // facet, chips and cracks from stone.dart, clipped to the stone; then the
  // outline. About 1.4 units to a pixel on a phone.
  const light = (-0.5, -0.6);
  final len = math.sqrt(light.$1 * light.$1 + light.$2 * light.$2);
  final lx = light.$1 / len, ly = light.$2 / len;
  final fx = stone.x + lx * stone.r * 0.42, fy = stone.y + ly * stone.r * 0.42;
  final marks = stoneMarks(light: (lx, ly));
  Iterable<(double, double)> place(List<(double, double)> p) =>
      p.map((q) => (stone.x + q.$1 * stone.r, stone.y + q.$2 * stone.r));
  final face = StringBuffer()
    ..write('<circle cx="${n(fx)}" cy="${n(fy)}" r="${n(stone.r * 1.05)}" fill="${granite.base}"/>')
    ..write('<polygon points="${pts(place(marks.facet))}" fill="${granite.lit}"/>');
  for (final (chip, lit) in marks.chips) {
    face.write('<polygon points="${pts(place(chip))}" fill="${lit ? granite.lit : granite.shade}"/>');
  }
  for (final line in marks.cracks) {
    face.write(
      '<polyline points="${pts(place(line))}" fill="none" stroke="$ink" stroke-width="1.4" stroke-linejoin="miter"/>',
    );
  }
  final figure =
      '<svg class="ff-figure" viewBox="0 0 100 100" overflow="visible" aria-hidden="true">'
      '<defs><clipPath id="ff-stone"><circle cx="${n(stone.x)}" cy="${n(stone.y)}" r="${n(stone.r)}"/></clipPath></defs>'
      '<g class="ff-fig">$parts</g>'
      '<circle cx="${n(stone.x)}" cy="${n(stone.y)}" r="${n(stone.r)}" fill="${granite.shade}"/>'
      '<g clip-path="url(#ff-stone)">$face</g>'
      '<circle cx="${n(stone.x)}" cy="${n(stone.y)}" r="${n(stone.r)}" fill="none" stroke="$ink" stroke-width="1.7"/>'
      '</svg>';

  // The sun (by day) or moon (at night).
  final sun =
      '<svg class="ff-sun" viewBox="-1 -1 2 2" aria-hidden="true">'
      '<g class="ff-day"><circle r="1" fill="${day.body}"/><circle r="0.74" fill="none" stroke="${day.mid}" stroke-opacity="0.55" stroke-width="0.05"/></g>'
      '<g class="ff-night"><circle r="0.8" fill="${night.body}"/><circle cx="0.36" cy="-0.14" r="0.72" fill="${night.top}"/></g>'
      '</svg>';

  // Bands down the page beside the app (as _PhoneWidth paints them).
  String bands(({String top, String mid, String low, String figure, String ground, String body}) c) {
    String pc(double v) => '${n(v * 100)}%';
    final g1 = pc(b[1] * HomeLayout.ground), g2 = pc(b[2] * HomeLayout.ground), g3 = pc(HomeLayout.ground);
    // On html only: a body background would paint over #ff (z-index -1).
    return 'html{background:linear-gradient(${c.top} 0 $g1,${c.mid} $g1 $g2,${c.low} $g2 $g3,${c.ground} $g3)}'
        'body{background:transparent}';
  }

  final w = HomeLayout.figureW;
  final css =
      '<style id="ff-style">'
      // --a: the app's width (_PhoneWidth); --w: the painting's width (all
      // of it, or the left part on a phone on its side).
      // --vh: the visible height's hundredth (dvh, so a phone's address bar
      // doesn't push the figure below the ground line; vh where unknown).
      ':root{--vh:1vh;--a:min(100vw,520px);--w:var(--a);--h:calc(var(--vh)*100)}'
      '@supports (height:1dvh){:root{--vh:1dvh}}'
      '@media (max-height:599px) and (min-aspect-ratio:23/20){'
      ':root{--a:min(100vw,max(520px,calc(var(--vh)*220)));--w:min(calc(var(--a)*0.56),calc(var(--vh)*115))}}'
      '${bands(day)}'
      '#ff{position:fixed;z-index:-1;top:0;bottom:0;left:50%;width:var(--a);transform:translateX(-50%);overflow:hidden;pointer-events:none;background:${day.ground}}'
      '#ff svg{position:absolute;display:block}'
      '.ff-land{left:0;top:0;width:var(--w);height:100%}'
      '.ff-top{fill:${day.top}}.ff-mid{fill:${day.mid}}.ff-low{fill:${day.low}}.ff-fig{fill:${day.figure}}.ff-ground{fill:${day.ground}}'
      '.ff-incise{stroke:${day.low};stroke-opacity:.5}'
      '.ff-night{display:none}'
      '.ff-gold{position:absolute;width:7.2px;height:7.2px;border-radius:50%;background:$gold;'
      'left:calc(var(--w)*${n(HomeLayout.summitX)} - 3.6px);top:calc(var(--h)*${n(summitY)} - 9.6px)}'
      '.ff-sun{width:calc(var(--w)*${n(HomeLayout.sunR * 2)});height:calc(var(--w)*${n(HomeLayout.sunR * 2)});'
      'left:calc(var(--w)*${n(HomeLayout.sunX - HomeLayout.sunR)});top:calc(var(--h)*${n(HomeLayout.sunY)} - var(--w)*${n(HomeLayout.sunR)})}'
      '.ff-figure{width:calc(var(--w)*${n(w)});height:calc(var(--w)*${n(w)});'
      'left:calc(var(--w)*${n(HomeLayout.footX - w * 1.04)});top:calc(var(--h)*${n(HomeLayout.ground)} - var(--w)*${n(w * 0.985)})}'
      '@media (prefers-color-scheme:dark){'
      '${bands(night)}'
      '#ff{background:${night.ground}}'
      '.ff-top{fill:${night.top}}.ff-mid{fill:${night.mid}}.ff-low{fill:${night.low}}.ff-fig{fill:${night.figure}}.ff-ground{fill:${night.ground}}'
      '.ff-incise{stroke:${night.low}}'
      '.ff-day{display:none}.ff-night{display:inline}}'
      '</style>';

  final block =
      '<!-- FIRST-FRAME -->\n  $css\n  <div id="ff">$land<div class="ff-gold"></div>$sun$figure</div>\n  <!-- /FIRST-FRAME -->';
  final file = File('web/index.html');
  final html = file.readAsStringSync();
  final re = RegExp(r'<!-- FIRST-FRAME -->[\s\S]*?<!-- /FIRST-FRAME -->');
  if (!re.hasMatch(html)) {
    stderr.writeln('web/index.html has no FIRST-FRAME markers.');
    exit(1);
  }
  file.writeAsStringSync(html.replaceFirst(re, block));
  stdout.writeln('First frame written (${block.length} bytes).');
}
