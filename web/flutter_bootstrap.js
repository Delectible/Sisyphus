{{flutter_js}}
{{flutter_build_config}}

// No Flutter service worker: it unregisters itself on start and would take
// web/sw.js (the notification worker, same scope) down with it.
_flutter.loader.load({
  onEntrypointLoaded: async (engineInitializer) => {
    const runner = await engineInitializer.initializeEngine();
    await runner.runApp();
    // The painted first frame stays until Flutter has drawn over it.
    requestAnimationFrame(() => requestAnimationFrame(() => {
      document.getElementById('ff')?.remove();
      document.getElementById('ff-style')?.remove();
    }));
  },
});
