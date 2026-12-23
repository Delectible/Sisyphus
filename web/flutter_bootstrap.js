{{flutter_js}}
{{flutter_build_config}}

// No Flutter service worker: it unregisters itself on start and would take
// web/sw.js (the notification worker, same scope) down with it.
const dropFirstPicture = () => document.getElementById('ff')?.remove();
window.addEventListener('flutter-first-frame', () => setTimeout(dropFirstPicture, 2500), {once: true});

_flutter.loader.load({
  onEntrypointLoaded: async (engineInitializer) => {
    const runner = await engineInitializer.initializeEngine();
    await runner.runApp();
    // The painted first picture sits behind Flutter's view (z-index -1), so
    // the app simply paints over it; it's dropped a while after Flutter's
    // first frame (or after a few seconds whatever happens). Its style
    // stays: the page behind never turns cream.
    setTimeout(dropFirstPicture, 8000);
  },
});
