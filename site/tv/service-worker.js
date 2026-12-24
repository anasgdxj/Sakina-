const CACHE_NAME = "sakina-tv-v1.3.0";
const APP_ASSETS = [
  "./",
  "./index.html",
  "./tv.css",
  "./tv.js",
  "./manifest.webmanifest",
  "./data/quran-uthmani.txt",
  "./data/quran-metadata.xml",
  "./data/TANZIL_NOTICE.txt",
  "../assets/mark.svg"
];
self.addEventListener("install", function(event) {
  event.waitUntil(caches.open(CACHE_NAME).then(function(cache){ return cache.addAll(APP_ASSETS); }).then(function(){ return self.skipWaiting(); }));
});
self.addEventListener("activate", function(event) {
  event.waitUntil(caches.keys().then(function(keys) {
    return Promise.all(keys.filter(function(key){ return key.indexOf("sakina-tv-") === 0 && key !== CACHE_NAME; }).map(function(key){ return caches.delete(key); }));
  }).then(function(){ return self.clients.claim(); }));
});
self.addEventListener("fetch", function(event) {
  const request = event.request;
  if (request.method !== "GET" || new URL(request.url).origin !== self.location.origin) return;
  event.respondWith(caches.match(request).then(function(cached) {
    return cached || fetch(request).then(function(response) {
      if (response.ok) {
        const copy = response.clone();
        caches.open(CACHE_NAME).then(function(cache){ cache.put(request, copy); });
      }
      return response;
    });
  }));
});
