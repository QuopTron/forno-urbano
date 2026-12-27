// Limpia la copia vieja que guardo el navegador y quita este service worker.
// La app ya no usa cache offline: siempre carga la version nueva del servidor.
self.addEventListener('install', function () { self.skipWaiting(); });
self.addEventListener('activate', function (event) {
  event.waitUntil((async function () {
    try {
      var keys = await caches.keys();
      await Promise.all(keys.map(function (k) { return caches.delete(k); }));
      await self.registration.unregister();
      var clientes = await self.clients.matchAll({ type: 'window' });
      clientes.forEach(function (c) { c.navigate(c.url); });
    } catch (e) {}
  })());
});
