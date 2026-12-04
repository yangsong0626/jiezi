/* 接字斩妖 service worker
   同源：network-first —— 在线永远拿最新的，断网才回落到缓存。
   反过来（cache-first）会让玩家卡在旧版本上，73 KB 不值得为那点速度冒这个险。
   字体：随仓库发，文件名带版本号，cache-first —— 换字表就换文件名。 */
const C = "jiezi-v10";
const CORE = ["./", "./index.html", "./pin/", "./pin/index.html", "./manifest.webmanifest",
              "./icon-192.png", "./icon-512.png", "./apple-touch-icon.png",
              "./fonts/noto-serif-sc.v1.woff2", "./fonts/ma-shan-zheng.v1.woff2"];

self.addEventListener("install", e => {
  self.skipWaiting();
  e.waitUntil(caches.open(C).then(c => c.addAll(CORE)).catch(() => {}));
});

self.addEventListener("activate", e => {
  e.waitUntil(
    caches.keys()
      .then(ks => Promise.all(ks.filter(k => k !== C).map(k => caches.delete(k))))
      .then(() => self.clients.claim())
      .catch(() => {})
  );
});

self.addEventListener("fetch", e => {
  const req = e.request;
  if (req.method !== "GET") return;
  let u;
  try { u = new URL(req.url); } catch (_) { return; }
  if (u.protocol !== "http:" && u.protocol !== "https:") return;

  if (u.origin === self.location.origin && u.pathname.indexOf("/fonts/") >= 0) {
    e.respondWith(
      caches.match(req).then(hit => hit || fetch(req).then(r => {
        const cp = r.clone();
        caches.open(C).then(c => c.put(req, cp)).catch(() => {});
        return r;
      }).catch(() => hit))
    );
    return;
  }
  if (u.origin !== self.location.origin) return;

  e.respondWith(
    fetch(req).then(r => {
      const cp = r.clone();
      caches.open(C).then(c => c.put(req, cp)).catch(() => {});
      return r;
    }).catch(() => caches.match(req).then(m => m || caches.match("./index.html")))
  );
});
