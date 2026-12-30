// Writes the web page's first picture (before Flutter has loaded) into
// web/index.html, between the FIRST-FRAME markers: the layers in web/first/
// (made by tool/web/first_art.dart from the app's own scene) laid where the
// app draws them, so the app takes over without a change. Style and HTML
// only: dingodigital.app copies this block for its way in.
//   sh tool/web/first.sh   (or, for the places alone, dart run this file)
import 'dart:io';

import 'package:sisyphus/core/plan.dart';

// Sky.home (lib/scene/sky.dart) and homeGround (lib/scene/home.dart): the
// plain gradient behind, for the moment before the pictures are in.
typedef Colours = ({String top, String mid, String low, String ground});
const Colours day = (top: '#3A4A80', mid: '#C97863', low: '#FFB765', ground: '#231917');
const Colours night = (top: '#070A1B', mid: '#121B3D', low: '#313F68', ground: '#0B0E18');

/// Frames in the figure's strip: waiting, catching, then the push. Home
/// stands on the first push frame.
const frames = 12, rest = 2;

// A window no wider than this many hundredths of its height needs only the
// narrow pictures (HomeLayout.skyBox, landBox). A phone on its side: as in
// home_screen.dart.
const narrow = '(max-aspect-ratio:59/100)';
const side = '(max-height:599px) and (min-aspect-ratio:23/20)';

String n(double v, [int d = 5]) => v.toStringAsFixed(d).replaceAll(RegExp(r'\.?0+$'), '');

/// Where a layer lies: --u is the scene's width, --x its middle, --g the
/// ground line.
String place((double, double, double, double) b) {
  const w = HomeLayout.refW;
  String u(double v) => 'calc(var(--u)*${n(v / w)})';
  return 'left:calc(var(--x) + var(--u)*${n((b.$1 - w / 2) / w)});'
      'top:calc(var(--g) + var(--u)*${n((b.$2 - HomeLayout.refGround) / w)});'
      'width:${u(b.$3)};height:${u(b.$4)}';
}

void main() {
  String pc(double v) => '${n(v * 100, 2)}%';
  const g = HomeLayout.ground;
  String ground(Colours c) =>
      'linear-gradient(${c.top},${c.mid} ${pc(0.55 * g)},${c.low} ${pc(0.97 * g)},${c.ground} ${pc(g + 0.02)})';
  // The background on html only: on body it would paint over #ff (z-index -1).
  String base(Colours c) =>
      'html{background:${ground(c)}}body{background:transparent}#ff{background:${ground(c)}}';
  String melt(Colours c) =>
      'background:linear-gradient(90deg,transparent calc(var(--w) - var(--h)*${n(HomeLayout.meltFrom)}),'
      '${c.ground} calc(var(--w) + var(--h)*${n(HomeLayout.meltTo)}))';
  String pictures(String m, String wide) =>
      '.ff-sky{background-image:url(first/$m-sky$wide.webp)}.ff-land{background-image:url(first/$m-land$wide.webp)}';
  String small(String m) => [
    for (final l in ['shadow', 'stone', 'figure']) '.ff-$l{background-image:url(first/$m-$l.webp)}',
  ].join();
  const dark = '(prefers-color-scheme:dark)', light = '(prefers-color-scheme:light)';

  final css =
      '<style id="ff-style">'
      // --vh: the visible height's hundredth (dvh, so a phone's address bar
      // doesn't push the figure below the ground line; vh where unknown).
      ':root{--vh:1vh;--h:calc(var(--vh)*100);--w:100vw;--u:min(100vw,calc(var(--h)*0.45));'
      '--x:calc(var(--w)/2);--g:calc(var(--h)*${n(g)})}'
      '@supports (height:1dvh){:root{--vh:1dvh}}'
      '@media $side{:root{--w:min(56vw,calc(var(--h)*1.15));--u:calc(var(--h)*0.6)}}'
      '${base(day)}'
      '#ff{position:fixed;z-index:-1;top:0;left:0;width:var(--w);height:100%;overflow:hidden;pointer-events:none}'
      '#ff div{position:absolute;background-size:100% 100%;background-repeat:no-repeat}'
      '.ff-sky{${place(HomeLayout.skyWide)}}.ff-land{${place(HomeLayout.landWide)}}'
      '@media $narrow{.ff-sky{${place(HomeLayout.skyBox)}}.ff-land{${place(HomeLayout.landBox)}}}'
      '.ff-shadow{${place(HomeLayout.shadowBox)}}.ff-stone{${place(HomeLayout.stoneBox)}}'
      '.ff-figure{${place(HomeLayout.figureBox)}}'
      '#ff .ff-figure{background-size:${frames}00% 100%;background-position:${n(100 * rest / (frames - 1), 4)}% 0}'
      '@media $light{${small('day')}}@media $dark{${base(night)}${small('night')}}'
      '@media $narrow and $light{${pictures('day', '')}}'
      '@media $narrow and $dark{${pictures('night', '')}}'
      '@media (min-aspect-ratio:591/1000) and $light{${pictures('day', '-wide')}}@media (min-aspect-ratio:591/1000) and $dark{${pictures('night', '-wide')}}'
      // A phone on its side: the picture melts into the plan's half.
      '@media $side{#ff{width:100vw}#ff::after{content:"";position:absolute;inset:0;${melt(day)}}}'
      '@media $side and $dark{#ff::after{${melt(night)}}}'
      '</style>';

  final preload = StringBuffer();
  for (final (m, scheme) in [('day', light), ('night', dark)]) {
    void link(String file, String media) => preload.write(
      '<link rel="preload" as="image" type="image/webp" fetchpriority="high" href="first/$m-$file.webp" media="$media">',
    );
    for (final l in ['sky', 'land']) {
      link(l, '$narrow and $scheme');
      link('$l-wide', '(min-aspect-ratio:591/1000) and $scheme');
    }
    for (final l in ['shadow', 'stone', 'figure']) {
      link(l, scheme);
    }
  }

  const layers = ['sky', 'land', 'shadow', 'stone', 'figure'];
  final block =
      '<!-- FIRST-FRAME -->\n  $preload\n  $css\n  <div id="ff" aria-hidden="true">'
      '${layers.map((l) => '<div class="ff-$l"></div>').join()}</div>\n  <!-- /FIRST-FRAME -->';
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
