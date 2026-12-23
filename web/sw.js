// Sisyphus: only here so phase alerts can show as notifications (phones
// need a service worker for that). It caches nothing.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (e) => e.waitUntil(self.clients.claim()));
self.addEventListener('notificationclick', (e) => {
  e.notification.close();
  e.waitUntil(
    self.clients.matchAll({type: 'window', includeUncontrolled: true}).then((all) =>
      all.length ? all[0].focus() : self.clients.openWindow('./')),
  );
});
