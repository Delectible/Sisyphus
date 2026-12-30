// After a build: names in build/web/index.html everything the app fetches on the way up, so the browser gets it all
// at once instead of one after the other. Run by tool/deploy.mjs; running it again changes nothing.
import fs from 'node:fs';
import path from 'node:path';

const web = path.join(import.meta.dirname, '../../build/web'), read = f => fs.readFileSync(path.join(web, f), 'utf8');
const boot = read('flutter_bootstrap.js'), engine = boot.match(/"engineRevision":"(\w+)"/)[1];
const main = boot.match(/"mainWasmPath":"([\w.-]+)","jsSupportRuntimePath":"([\w.-]+)"/);
const fonts = JSON.parse(read('assets/FontManifest.json')).flatMap(f => f.fonts.map(x => 'assets/' + x.asset));
const inDir = d => fs.readdirSync(path.join(web, d)).map(f => d + '/' + f);
const art = inDir('art'), first = art.filter(f => /\/(tone|slope|fig-push0-.*|rock\d)\.webp$/.test(f));
const cdn = `https://www.gstatic.com/flutter-canvaskit/${engine}/`;
// [as module, file]: in the order they're wanted.
const list = [
  [1, main[2]], [1, cdn + 'skwasm.js'], [0, main[1]], [0, cdn + 'skwasm.wasm'], [0, 'assets/FontManifest.json'],
  ...[...fonts, ...inDir('assets/shaders').filter(f => f.endsWith('.frag') && !/stretch_effect|ink_sparkle/.test(f)), ...first].map(f => [0, f]),
];
// Chrome and its relations only: others may start Flutter another way.
const script = `<script>if (navigator.userAgentData) for (const [m, f] of ${JSON.stringify(list)}) {
    const l = document.createElement('link'); l.rel = m ? 'modulepreload' : 'preload'; if (!m) l.as = 'fetch'; l.crossOrigin = 'anonymous'; l.href = f; document.head.append(l);
  }</script>`;
const html = read('index.html'), mark = /<!-- START[^>]*-->[\s\S]*?<!-- \/START -->/;
if (!mark.test(html)) throw new Error('index.html has no START marks');
fs.writeFileSync(path.join(web, 'index.html'), html.replace(mark, () => `<!-- START -->${script}<!-- /START -->`));
