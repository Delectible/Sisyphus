// The page's first picture against the app's own first scene, by pixels.
//   flutter build web --release --wasm
//   NODE_PATH=$(npm root -g) node tool/web/check_first.cjs OUT 412x915 day [scale] [frame]
// frame: inside another site's full-window frame, as dingodigital.app shows it.
//        It also names any of the heavy programs the page builds itself: there
//        must be none (Gpu.firstArt; up to 20 s each in Chrome on Windows).
// Writes OUT/<size>-<mode>-{page,app}.png; compare them with any tool.
const http = require('http'), fs = require('fs'), path = require('path'), {chromium} = require('playwright');
const dir = path.join(__dirname, '../../build/web'), [out, size, mode, scale = '1', framed] = process.argv.slice(2);
const [width, height] = size.split('x').map(Number), name = `${out}/${size}-${mode}${framed ? '-frame' : ''}`;
const T = {'.html': 'text/html', '.js': 'text/javascript', '.mjs': 'text/javascript', '.wasm': 'application/wasm', '.json': 'application/json', '.png': 'image/png', '.webp': 'image/webp'};
const send = f => ({contentType: T[path.extname(f)] || 'application/octet-stream', body: fs.readFileSync(f)});
let hold = true, asked = [];
const srv = http.createServer(async (q, r) => {
  if (q.url === '/outer') {
    r.writeHead(200, {'content-type': 'text/html'});
    r.end(`<!doctype html><meta name=viewport content="width=device-width"><body style="margin:0;background:#0f0"><iframe style="position:fixed;inset:0;width:100%;height:100%;border:0" src="http://localhost:${srv.address().port}/"></iframe>`);
    return;
  }
  let p = path.join(dir, decodeURIComponent(q.url.split('?')[0]));
  if (!fs.existsSync(p) || fs.statSync(p).isDirectory()) p = path.join(dir, 'index.html');
  if (p.includes('/first/')) asked.push(path.basename(p));
  // The app waits until the picture has been taken.
  while (hold && p.endsWith('flutter_bootstrap.js')) await new Promise(s => setTimeout(s, 50));
  const {contentType, body} = send(p);
  r.writeHead(200, {'content-type': contentType, 'cross-origin-opener-policy': 'same-origin', 'cross-origin-embedder-policy': 'credentialless'});
  r.end(body);
}).listen(0, async () => {
  const b = await chromium.launch({args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader']});
  try {
    const c = await b.newContext({viewport: {width, height}, colorScheme: mode === 'night' ? 'dark' : 'light', deviceScaleFactor: +scale});
    const p = await c.newPage();
    p.on('pageerror', e => console.log(name, e.message.slice(0, 300)));
    // Flutter's engine, from the build instead of Google's servers.
    await p.route(u => !['localhost', '127.0.0.1'].includes(u.hostname), r => {
      const parts = new URL(r.request().url()).pathname.split('/').slice(3), f = path.join(dir, 'canvaskit', ...parts);
      return fs.existsSync(f) && fs.statSync(f).isFile() ? r.fulfill(send(f)) : r.abort();
    });
    await p.addInitScript(() => {
      window.heavy = [];
      const gl = WebGL2RenderingContext.prototype, was = gl.shaderSource;
      gl.shaderSource = function (s, t) {
        const m = t.match(/< (34|64|84);/);
        if (m) window.heavy.push({34: 'stone_map', 64: 'figure', 84: 'hand'}[m[1]]);
        return was.call(this, s, t);
      };
    });
    // Once the scene is drawn, no more frames: it stays the first one.
    await p.addInitScript(() => addEventListener('scene-drawn', e => {
      e.stopImmediatePropagation();
      window.drawn = {ms: Math.round(performance.now()), same: e.detail};
      window.requestAnimationFrame = () => 0;
    }));
    const port = srv.address().port;
    await p.goto(framed ? `http://127.0.0.1:${port}/outer` : `http://localhost:${port}`, {waitUntil: 'commit'});
    if (framed) await p.waitForSelector('iframe');
    const f = framed ? await (await p.$('iframe')).contentFrame() : p.mainFrame();
    await f.waitForSelector('#ff', {state: 'attached'});
    await p.waitForTimeout(1200);
    await p.screenshot({path: `${name}-page.png`});
    hold = false;
    const from = await f.evaluate(() => performance.now());
    await f.waitForFunction(() => window.drawn, null, {timeout: 60000, polling: 100});
    const d = await f.evaluate(() => window.drawn);
    await f.evaluate(() => {
      document.getElementById('ff').remove();
      for (const s of document.querySelectorAll('style')) if (s.textContent.startsWith('flutter-view')) s.remove();
    });
    await p.screenshot({path: `${name}-app.png`, timeout: 30000});
    if (framed) console.log(name.split('/').pop(), 'heavy programs:', (await f.evaluate(() => window.heavy)).join(' ') || 'none');
    console.log(name.split('/').pop(), 'app after', Math.round(d.ms - from), 'ms, same', d.same, '| loaded', [...new Set(asked)].join(' '));
  } catch (e) { console.log(name, 'FAILED', e.message.slice(0, 200)); }
  await b.close(); srv.close();
});
