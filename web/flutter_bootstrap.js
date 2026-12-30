{{flutter_js}}
{{flutter_build_config}}

// No Flutter service worker: it unregisters itself on start and would take
// web/sw.js (the notification worker, same scope) down with it.

// The page opens on a picture of the app's first scene (#ff, behind
// Flutter's view). The app comes over it in two steps (lib/core/opening.dart):
// its words, on nothing ('words-drawn'), and then its scene, exactly over the
// picture ('scene-drawn'). The picture stays underneath all the while, so
// there's never a moment without it. When the app opens on something else
// (the other theme) it stays unseen until its scene is there, and fades in.
const hide = document.createElement('style');
hide.textContent = 'flutter-view{opacity:0}';
document.head.append(hide);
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
  const view = document.querySelector('flutter-view');
  hide.remove();
  view?.animate([{opacity: 0}, {opacity: 1}], {duration: ms, easing: 'ease-out'});
};
window.addEventListener('words-drawn', () => show(260), {once: true});
// The scene is drawn: it melts in over the picture, which goes later (
// when nothing else is happening).
const over = () => {
  window.dispatchEvent(new Event('opening-over'));
  setTimeout(() => document.getElementById('ff')?.remove(), 2500);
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
window.addEventListener('scene-drawn', () => even(() => {
  const wait = shown ? 0 : 500;
  show(500);
  setTimeout(over, wait);
}), {once: true});
// Whatever happens, the app is never kept hidden.
window.addEventListener('flutter-first-frame', () => setTimeout(() => show(500), 30000), {once: true});

_flutter.loader.load({
  onEntrypointLoaded: async (engineInitializer) => {
    const runner = await engineInitializer.initializeEngine();
    await runner.runApp();
  },
});
