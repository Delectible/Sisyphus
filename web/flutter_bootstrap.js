{{flutter_js}}
{{flutter_build_config}}

// No Flutter service worker: it unregisters itself on start and would take
// web/sw.js (the notification worker, same scope) down with it.
const dropFirstPicture = () => document.getElementById('ff')?.remove();
window.addEventListener('flutter-first-frame', () => {
  // The app comes up softly out of the first picture.
  document.querySelector('flutter-view')?.animate([{opacity: 0}, {opacity: 1}], {duration: 420, easing: 'ease-out'});
  // (Flutter says so when the frame is handed over; a slow device can take
  // seconds more to show it. Behind the app the picture costs nothing.)
  setTimeout(dropFirstPicture, 20000);
}, {once: true});

_flutter.loader.load({
  onEntrypointLoaded: async (engineInitializer) => {
    const runner = await engineInitializer.initializeEngine();
    await runner.runApp();
    // The painted first picture sits behind Flutter's view (z-index -1), so
    // the app simply paints over it; it's dropped a while after Flutter's
    // first frame (or after a few seconds whatever happens). Its style
    // stays: the page behind never turns cream.
    setTimeout(dropFirstPicture, 30000);
  },
});
