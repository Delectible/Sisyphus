// Writes the web page's first picture (before Flutter has loaded) into
// web/index.html, between the FIRST-FRAME markers: the home screen's sky,
// sun or moon, mountain and Sisyphus with his stone, by day and by night,
// in the same colours and places as the app's own first frame, which comes
// up softly over it.
//   dart run tool/web/first_frame.dart
// Run it again whenever HomeLayout, Plan or the home colours change.
import 'dart:io';

import 'package:sisyphus/core/plan.dart';

// Sky.home (lib/scene/sky.dart), the rock and turf in that light (litBy),
// and homeGround (lib/scene/home.dart).
typedef Colours = ({
  String top,
  String mid,
  String low,
  String haze,
  String sun, //
  String rock,
  String shade,
  String grass,
  String soil,
  String snow,
  String ground,
});
const Colours day = (
  top: '#3A4A80', mid: '#C97863', low: '#FFB765', haze: '#ECA164', sun: '#FFF1CC', //
  rock: '#9A7052', shade: '#5B4038', grass: '#6F632D', soil: '#5B3A24', snow: '#E8C7A9', ground: '#231917',
);
const Colours night = (
  top: '#070A1B', mid: '#121B3D', low: '#313F68', haze: '#263259', sun: '#E9E6D8', //
  rock: '#42424F', shade: '#23263A', grass: '#303A2C', soil: '#272223', snow: '#6475A4', ground: '#0B0E18',
);

String n(double v) => v.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');

String pts(Iterable<(double, double)> p) => p.map((q) => '${n(q.$1)},${n(q.$2)}').join(' ');

void main() {
  // The mountain and ground, in a 1000 x 1000 box stretched over the
  // painting (x by its width, y by its height), as HomePainter places them.
  const s = 1000.0;
  const g = HomeLayout.ground * s;
  final prof = Plan.standard.profile(HomeLayout.samples);
  const foot = HomeLayout.footX * s, summit = HomeLayout.summitX * s, peak = HomeLayout.peakY * s;
  final outline = mountainOutline(
    prof,
    footX: foot,
    summitX: summit,
    baseY: g + 12,
    peakY: peak,
    backX: HomeLayout.backX * s,
  );
  final last = prof.length - 1;
  final trail = [
    for (var k = 0; k <= last; k++) (foot + (summit - foot) * k / last, g + 12 - (g + 12 - peak) * prof[k]),
  ];
  // The side turned from the light: from the summit down to the right.
  final top = trail.last;
  final shade = [
    top,
    (870.0, g - 210),
    (840.0, g - 100),
    (900.0, g + 12),
    (1060.0, g + 12),
    (930.0, g - 180),
  ];

  String stops(List<(double, String)> list) =>
      list.map((e) => '<stop offset="${n(e.$1)}" class="ff-s-${e.$2}"/>').join();
  final land =
      '<svg class="ff-land" viewBox="0 0 1000 1000" overflow="visible" preserveAspectRatio="none" aria-hidden="true"><defs>'
      '<linearGradient id="ff-rock" x2="0" y2="1">${stops([(0, 'snow'), (0.14, 'rock'), (0.55, 'rock'), (1, 'grass')])}</linearGradient>'
      '<linearGradient id="ff-soil" x2="0" y2="1">${stops([(0, 'grass'), (0.06, 'soil'), (0.22, 'ground')])}</linearGradient></defs>'
      '<polygon class="ff-far" points="-4000,${n(g)} -4000,640 0,640 60,612 130,630 230,592 330,628 440,600 540,640 540,${n(g)}"/>'
      '<polygon fill="url(#ff-rock)" points="${pts(outline)}"/>'
      '<polygon class="ff-shade" points="${pts(shade)}"/>'
      '<polyline class="ff-trail" points="${pts(trail)}" fill="none" stroke-width="3" vector-effect="non-scaling-stroke"/>'
      '<rect fill="url(#ff-soil)" x="-4000" y="${n(g)}" width="9000" height="${n(s - g)}"/>'
      '</svg>';

  // Sisyphus and the stone: a square box, 100 units across, the ground at
  // y 98 in it; sized and placed so the stone is the app's own.
  final shapes = pusher();
  final stone = shapes.first as Disc;
  const skin = '#A86C48', cloth = '#E4D2B4', hair = '#2A1A12';
  // What each shape in pusher() is, after the stone.
  const paint = [hair, hair, cloth, skin, skin, cloth, skin, skin, skin, skin, skin];
  final parts = StringBuffer();
  for (var i = 1; i < shapes.length; i++) {
    final col = paint[i - 1];
    switch (shapes[i]) {
      case Disc(:final x, :final y, :final r):
        parts.write('<circle cx="${n(x)}" cy="${n(y)}" r="${n(r)}" fill="$col"/>');
      case Poly(:final points):
        parts.write('<polygon points="${pts(points)}" fill="$col"/>');
    }
  }
  final figure =
      '<svg class="ff-figure" viewBox="0 0 100 100" overflow="visible" aria-hidden="true">'
      '<defs><radialGradient id="ff-ball" cx=".34" cy=".3" r=".8"><stop offset="0" stop-color="#C2B4A2"/>'
      '<stop offset=".5" stop-color="#857A6E"/><stop offset="1" stop-color="#3A302C"/></radialGradient>'
      '<clipPath id="ff-stone"><circle cx="${n(stone.x)}" cy="${n(stone.y)}" r="${n(stone.r)}"/></clipPath></defs>'
      '<g class="ff-fig">$parts</g>'
      '<g clip-path="url(#ff-stone)"><circle cx="${n(stone.x)}" cy="${n(stone.y)}" r="${n(stone.r)}" fill="url(#ff-ball)"/>'
      '<path d="M66 44l9 12-3 10 8 9M75 56l12 3 6-6M61 72l8 5" fill="none" stroke="#2E2622" stroke-width="1"/></g>'
      '</svg>';

  // The sun (by day) or moon (at night), in its glow.
  const sun = '<div class="ff-glow"></div><div class="ff-sun"></div>';

  String pc(double v) => '${n(v * 100)}%';
  String sky(Colours c) =>
      'linear-gradient(${c.top},${c.mid} ${pc(0.55 * HomeLayout.ground)},${c.low} ${pc(0.97 * HomeLayout.ground)},'
      '${c.ground} ${pc(HomeLayout.ground + 0.02)})';
  String colours(Colours c, String glow) =>
      // On html only: a body background would paint over #ff (z-index -1).
      'html{background:${sky(c)}}body{background:transparent}'
      '.ff-s-snow{stop-color:${c.snow}}.ff-s-rock{stop-color:${c.rock}}.ff-s-grass{stop-color:${c.grass}}'
      '.ff-s-soil{stop-color:${c.soil}}.ff-s-ground{stop-color:${c.ground}}'
      '.ff-far{fill:${c.haze}}.ff-shade{fill:${c.shade};opacity:.55}.ff-trail{stroke:${c.snow};stroke-opacity:.7}'
      '.ff-sun{background:${c.sun}}.ff-glow{background:radial-gradient(closest-side,$glow,transparent)}';

  const box = HomeLayout.stoneR / 30 * 100;
  final left = HomeLayout.stoneX - stone.x / 100 * box;
  const glowR = HomeLayout.sunR * 5;
  final css =
      '<style id="ff-style">'
      // --a: the app's width (PhoneWidth); --w: the painting's width (all
      // of it, or the left part on a phone on its side).
      // --vh: the visible height's hundredth (dvh, so a phone's address bar
      // doesn't push the figure below the ground line; vh where unknown).
      ':root{--vh:1vh;--a:min(100vw,520px);--w:var(--a);--h:calc(var(--vh)*100)}'
      '@supports (height:1dvh){:root{--vh:1dvh}}'
      '@media (max-height:599px) and (min-aspect-ratio:23/20){'
      ':root{--a:100vw;--w:min(calc(var(--a)*0.56),calc(var(--vh)*115))}}'
      '#ff{position:fixed;z-index:-1;top:0;bottom:0;left:50%;width:var(--a);transform:translateX(-50%);pointer-events:none}'
      '#ff svg,.ff-sun,.ff-glow{position:absolute;display:block}'
      '.ff-land{left:0;top:0;width:var(--w);height:100%}'
      '.ff-sun,.ff-glow{border-radius:50%}'
      '.ff-sun{width:calc(var(--w)*${n(HomeLayout.sunR * 2)});height:calc(var(--w)*${n(HomeLayout.sunR * 2)});'
      'left:calc(var(--w)*${(HomeLayout.sunX - HomeLayout.sunR).toStringAsFixed(3)});top:calc(var(--h)*${n(HomeLayout.sunY)} - var(--w)*${HomeLayout.sunR.toStringAsFixed(3)})}'
      '.ff-glow{width:calc(var(--w)*${n(glowR * 2)});height:calc(var(--w)*${n(glowR * 2)});'
      'left:calc(var(--w)*${(HomeLayout.sunX - glowR).toStringAsFixed(3)});top:calc(var(--h)*${n(HomeLayout.sunY)} - var(--w)*${glowR.toStringAsFixed(3)})}'
      '.ff-figure{width:calc(var(--w)*${box.toStringAsFixed(4)});height:calc(var(--w)*${box.toStringAsFixed(4)});'
      'left:calc(var(--w)*${left.toStringAsFixed(4)});top:calc(var(--h)*${n(HomeLayout.ground)} - var(--w)*${(box * 0.98).toStringAsFixed(4)})}'
      '${colours(day, 'rgba(255,214,140,.75)')}'
      '@media (prefers-color-scheme:dark){${colours(night, 'rgba(150,170,230,.35)')}'
      '.ff-figure{filter:brightness(.55) saturate(.7)}}'
      '</style>';

  final block =
      '<!-- FIRST-FRAME -->\n  $css\n  <div id="ff">$sun$land$figure</div>\n  <!-- /FIRST-FRAME -->';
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
