// Writes the web page's first picture (before Flutter has loaded) into
// web/index.html, between the FIRST-FRAME markers: the home screen's sky,
// sun or moon, mountain and Sisyphus with his stone, by day and by night,
// in the same colours and places as the app's own first frame.
//   dart run tool/web/first_frame.dart
// Run it again whenever HomeLayout, Plan or the home colours change.
import 'dart:io';
import 'dart:math' as math;

import 'package:sisyphus/core/plan.dart';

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

void main() {
  // The sky, mountain and ground, in a 1000 x 1000 box stretched over the
  // screen (x by its width, y by its height), as HomePainter places them.
  const s = 1000.0;
  final g = HomeLayout.ground * s;
  final b = HomeLayout.bands;
  final prof = Plan.standard.profile(HomeLayout.samples);
  final foot = HomeLayout.footX * s, summit = HomeLayout.summitX * s, peak = HomeLayout.peakY * s;
  final pts = <String>['${n(foot - (summit - foot) * 0.04)},${n(g)}'];
  for (var k = 0; k < prof.length; k++) {
    pts.add('${n(foot + (summit - foot) * k / (prof.length - 1))},${n(g - (g - peak) * prof[k])}');
  }
  const back = [(0.18, 0.12), (0.34, 0.38), (0.5, 0.46), (0.72, 0.74), (1.0, 1.0)];
  for (final (fx, fy) in back) {
    pts.add('${n(summit + (HomeLayout.backX * s - summit) * fx)},${n(peak + (g - peak) * fy)}');
  }
  pts
    ..add('${n(HomeLayout.backX * s)},${n(g + 2)}')
    ..add('${n(foot - (summit - foot) * 0.04)},${n(g + 2)}');
  final land =
      '<svg class="ff-land" viewBox="0 0 1000 1000" preserveAspectRatio="none" aria-hidden="true">'
      '<rect class="ff-top" width="1000" height="${n(g * b[1] + 1)}"/>'
      '<rect class="ff-mid" y="${n(g * b[1])}" width="1000" height="${n(g * (b[2] - b[1]) + 1)}"/>'
      '<rect class="ff-low" y="${n(g * b[2])}" width="1000" height="${n(g * (1 - b[2]) + 1)}"/>'
      '<polygon class="ff-fig" points="${pts.join(' ')}"/>'
      '<rect class="ff-ground" y="${n(g)}" width="1000" height="${n(s - g)}"/>'
      '</svg>';

  // Sisyphus and the stone: a square box HomeLayout.figureW of the width.
  final shapes = pusher();
  final parts = StringBuffer();
  for (final sh in shapes.skip(1)) {
    switch (sh) {
      case Disc(:final x, :final y, :final r):
        parts.write('<circle cx="${n(x)}" cy="${n(y)}" r="${n(r)}"/>');
      case Poly(:final points):
        parts.write('<polygon points="${points.map((p) => '${n(p.$1)},${n(p.$2)}').join(' ')}"/>');
    }
  }
  final stone = shapes.first as Disc;
  // flatBoulder: the stone's shade, then its face (a disc moved toward the
  // light), clipped to the stone; then the outline.
  const light = (-0.5, -0.6);
  final len = math.sqrt(light.$1 * light.$1 + light.$2 * light.$2);
  final fx = stone.x + light.$1 / len * stone.r * 0.42, fy = stone.y + light.$2 / len * stone.r * 0.42;
  final figure =
      '<svg class="ff-figure" viewBox="0 0 100 100" aria-hidden="true">'
      '<defs><clipPath id="ff-stone"><circle cx="${n(stone.x)}" cy="${n(stone.y)}" r="${n(stone.r)}"/></clipPath></defs>'
      '<g class="ff-fig">$parts</g>'
      '<circle cx="${n(stone.x)}" cy="${n(stone.y)}" r="${n(stone.r)}" fill="${granite.shade}"/>'
      '<circle clip-path="url(#ff-stone)" cx="${n(fx)}" cy="${n(fy)}" r="${n(stone.r * 1.05)}" fill="${granite.base}"/>'
      '<circle cx="${n(stone.x)}" cy="${n(stone.y)}" r="${n(stone.r)}" fill="none" stroke="$ink" stroke-width="${n(math.max(1.2 * 100 / 70, stone.r * 0.025))}"/>'
      '</svg>';

  // The sun (by day) or moon (at night).
  final sun =
      '<svg class="ff-sun" viewBox="-1 -1 2 2" aria-hidden="true">'
      '<g class="ff-day"><circle r="1" fill="${day.body}"/><circle r="0.74" fill="none" stroke="${day.mid}" stroke-opacity="0.55" stroke-width="0.05"/></g>'
      '<g class="ff-night"><circle r="0.8" fill="${night.body}"/><circle cx="0.36" cy="-0.14" r="0.72" fill="${night.top}"/></g>'
      '</svg>';

  final w = HomeLayout.figureW;
  final css =
      '<style id="ff-style">'
      ':root{--w:min(100vw,520px);--h:100vh}'
      '#ff{position:fixed;top:0;bottom:0;left:50%;width:var(--w);transform:translateX(-50%);overflow:hidden;pointer-events:none}'
      '#ff svg{position:absolute;display:block}'
      '.ff-land{inset:0;width:100%;height:100%}'
      '.ff-top{fill:${day.top}}.ff-mid{fill:${day.mid}}.ff-low{fill:${day.low}}.ff-fig{fill:${day.figure}}.ff-ground{fill:${day.ground}}'
      '.ff-night{display:none}'
      '.ff-sun{width:calc(var(--w)*${n(HomeLayout.sunR * 2)});height:calc(var(--w)*${n(HomeLayout.sunR * 2)});'
      'left:calc(var(--w)*${n(HomeLayout.sunX - HomeLayout.sunR)});top:calc(var(--h)*${n(HomeLayout.sunY)} - var(--w)*${n(HomeLayout.sunR)})}'
      '.ff-figure{width:calc(var(--w)*${n(w)});height:calc(var(--w)*${n(w)});'
      'left:calc(var(--w)*${n(HomeLayout.footX - w * 1.04)});top:calc(var(--h)*${n(HomeLayout.ground)} - var(--w)*${n(w * 0.985)})}'
      '@media (prefers-color-scheme:dark){'
      '.ff-top{fill:${night.top}}.ff-mid{fill:${night.mid}}.ff-low{fill:${night.low}}.ff-fig{fill:${night.figure}}.ff-ground{fill:${night.ground}}'
      '.ff-day{display:none}.ff-night{display:inline}}'
      '</style>';

  final block =
      '<!-- FIRST-FRAME -->\n  $css\n  <div id="ff">$land$sun$figure</div>\n  <!-- /FIRST-FRAME -->';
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
