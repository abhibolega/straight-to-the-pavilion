// Straight to the Pavilion: network-first service worker.
// Always asks the live site first (revalidating, never trusting the phone's
// HTTP cache), so new uploads reach every device straight away.
// When there is no internet it serves the offline copy the player chose to
// download ("pavilion-offline"), then anything saved from earlier visits.
const C = "pavilion-v3", OFF = "pavilion-offline";
const FONTS = /^https:\/\/fonts\.(googleapis|gstatic)\.com\//;
self.addEventListener("install", () => self.skipWaiting());
self.addEventListener("activate", e => e.waitUntil(
  caches.keys().then(k => Promise.all(k.filter(x => x !== C && x !== OFF).map(x => caches.delete(x)))).then(() => self.clients.claim())
));
async function saved(url, nav) {
  const off = await caches.open(OFF);
  const m = await off.match(url, { ignoreSearch: true }) || await caches.match(url, { ignoreSearch: true });
  if (m) return m;
  if (nav) return await off.match("./") || await off.match("index.html") || await caches.match("./") || Response.error();
  return Response.error();
}
self.addEventListener("fetch", e => {
  const r = e.request, u = new URL(r.url);
  if (r.method !== "GET" || r.headers.has("range")) return;
  if (FONTS.test(r.url)) { e.respondWith(fetch(r).catch(() => saved(r.url, false))); return; }
  if (u.origin !== location.origin) return;
  // Files fetched for the offline copy go straight to "pavilion-offline", so don't store them twice.
  if (u.searchParams.has("off")) { e.respondWith(fetch(r.url, { cache: "no-cache", credentials: "same-origin" })); return; }
  e.respondWith(
    fetch(r.url, { cache: "no-cache", credentials: "same-origin" }).then(res => {
      if (res.ok && res.status === 200) { const cp = res.clone(); caches.open(C).then(c => c.put(r.url, cp)).catch(() => {}); }
      return res;
    }).catch(() => saved(r.url, r.mode === "navigate"))
  );
});
