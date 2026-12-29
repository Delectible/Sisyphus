{{flutter_js}}
{{flutter_build_config}}

// No Flutter service worker: it unregisters itself on start and would take
// web/sw.js (the notification worker, same scope) down with it.

// The page opens on a picture of the app's first scene (#ff). The app
// is drawn underneath it all along, so the browser has really shown it before the picture goes (a
// canvas kept unseen until then can come up blank for a moment: a flash).
// When the app says its scene is drawn ('scene-drawn', lib/core/opening.dart)
// and frames come evenly, the picture fades: quickly when they're the same,
// slower when the app opens on something else (a session under way, the
// other theme). Then 'opening-over' sets the scene moving.
const over = document.createElement('style');
// (Not quite solid, or the browser may skip what's under it.)
over.textContent = '#ff{z-index:9;opacity:.999}';
document.head.append(over);
let shown = false;
// A start that waits this long without drawing is written down, and the
// next visit starts without the shader programs (plain skies, but it works)
// for a week. lib/core/browser_web.dart reads it (stuckBefore).
const stuck = setTimeout(() => {
  try { localStorage.setItem('scene-stuck-2', Date.now()); } catch { /* private window */ }
}, 20000);
const show = (ms) => {
  if (shown) return;
  shown = true;
  const ff = document.getElementById('ff');
  const gone = () => {
    ff?.remove();
    window.dispatchEvent(new Event('opening-over'));
  };
  ff?.animate([{opacity: 0.999}, {opacity: 0}], {duration: ms, easing: 'ease-in-out', fill: 'forwards'});
  setTimeout(gone, ms + 30);
};
// Eight frames in a row on time (or 1.5 s): the graphics chip has caught up.
const even = (then) => {
  let last = performance.now(), n = 0, went = false;
  const go = () => { if (!went) { went = true; then(); } };
  const step = (now) => {
    n = now - last < 60 ? n + 1 : 0;
    last = now;
    if (n >= 8) go(); else if (!went) requestAnimationFrame(step);
  };
  requestAnimationFrame(step);
  setTimeout(go, 1500);
};
window.addEventListener('scene-drawn', () => {
  clearTimeout(stuck);
  try { if (!window.scenePlain) localStorage.removeItem('scene-stuck-2'); } catch { /* private window */ }
}, {once: true});
window.addEventListener('scene-drawn', (e) => even(() => show(e.detail ? 250 : 500)), {once: true});
// Whatever happens, the app is never kept hidden.
window.addEventListener('flutter-first-frame', () => setTimeout(() => show(500), 30000), {once: true});

_flutter.loader.load({
  onEntrypointLoaded: async (engineInitializer) => {
    const runner = await engineInitializer.initializeEngine();
    await runner.runApp();
  },
});
