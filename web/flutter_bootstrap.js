{{flutter_js}}
{{flutter_build_config}}

// No Flutter service worker: it unregisters itself on start and would take
// web/sw.js (the notification worker, same scope) down with it.

// The page opens on a picture of the app's first scene (#ff, behind
// Flutter's view). The app stays unseen until it says that scene is really
// on screen ('scene-drawn', lib/core/opening.dart). Then it's laid over the
// picture: quickly when they're the same, slower when the app opens on
// something else (a session under way, the other theme).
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
  const fade = view?.animate([{opacity: 0}, {opacity: 1}], {duration: ms, easing: 'ease-out'});
  setTimeout(() => document.getElementById('ff')?.remove(), fade ? ms + 300 : 0);
};
window.addEventListener('scene-drawn', () => {
  clearTimeout(stuck);
  try { if (!window.scenePlain) localStorage.removeItem('scene-stuck-2'); } catch { /* private window */ }
}, {once: true});
window.addEventListener('scene-drawn', (e) => requestAnimationFrame(() => show(e.detail ? 120 : 500)), {once: true});
// Whatever happens, the app is never kept hidden.
window.addEventListener('flutter-first-frame', () => setTimeout(() => show(500), 30000), {once: true});

_flutter.loader.load({
  onEntrypointLoaded: async (engineInitializer) => {
    const runner = await engineInitializer.initializeEngine();
    await runner.runApp();
  },
});
