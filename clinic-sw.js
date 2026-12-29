// Service worker بتاع تطبيق العيادة.
// الهدف: الفتحة التانية ماتنزّلش التطبيق تاني. GitHub Pages بتبعت
// cache-control: max-age=600 بس، فالملفات بتنسى بعد ١٠ دقايق — الووركر ده
// بيحتفظ بملفات التطبيق الثابتة في Cache API ويعرضها من عنده.
//
// قاعدة الأمان (الأهم): الووركر مابيلمسش أي طلب بيانات.
//  • أي طلب مش GET: بيعدي زي ما هو.
//  • أي طلب لـ Supabase أو أي API (rest/auth/storage/functions/realtime) أو أي
//    طلب عليه Authorization أو apikey: بيعدي على الشبكة بس — مفيش تخزين خالص،
//    فمستحيل بيانات مريض تتخزن أو تتقدّم لحساب تاني.
//  • أي طلب cross-origin: بيعدي زي ما هو (الشبكة والمتصفح بيتصرفوا).
//  • اللي بيتخزن بس: ملفات التطبيق الثابتة من نفس الموقع (main.dart.js،
//    canvaskit المحلي، الخطوط، الصور، الأيقونات، manifest، teeth.html).
//  • الصفحة و flutter_bootstrap.js: من الشبكة الأول، والكاش احتياطي لو النت وقع.
//  • flutter_bootstrap.js هو بصمة البناء: لو اتغير بنمسح الكاش القديم كله.

var PREFIX = 'clinic-cache-';
var current = null;

function hash(s) {
  var h = 5381;
  for (var i = 0; i < s.length; i++) h = ((h << 5) + h + s.charCodeAt(i)) | 0;
  return (h >>> 0).toString(36);
}

function isApiPath(path) {
  return /\/(rest|auth|storage|functions|realtime)\/v\d+\//.test(path);
}

function isStaticAsset(url) {
  return /\.(js|wasm|json|png|jpe?g|webp|gif|svg|ico|ttf|otf|woff2?|glb|gltf|bin|html|css|map|txt)$/i.test(url.pathname);
}

async function cacheName() {
  if (current) return current;
  var name = PREFIX + 'v0';
  try {
    var r = await fetch('flutter_bootstrap.js', { cache: 'no-store' });
    if (r && r.ok) {
      var t = await r.text();
      name = PREFIX + hash(t);
    }
  } catch (e) {}
  current = name;
  return name;
}

async function dropOthers(keep) {
  var keys = await caches.keys();
  await Promise.all(keys.map(function (k) {
    if (k !== keep && k.indexOf(PREFIX) === 0) return caches.delete(k);
    return Promise.resolve();
  }));
}

async function networkFirst(request, name) {
  try {
    var res = await fetch(request);
    if (res && res.ok) {
      var c = await caches.open(name);
      c.put(request, res.clone());
    }
    return res;
  } catch (e) {
    var c0 = await caches.open(name);
    var hit = await c0.match(request);
    if (hit) return hit;
    throw e;
  }
}

async function cacheFirst(request, name) {
  var c0 = await caches.open(name);
  var hit = await c0.match(request);
  if (hit) return hit;
  var res = await fetch(request);
  try {
    if (res && res.ok) {
      var c = await caches.open(name);
      c.put(request, res.clone());
    }
  } catch (e) {}
  return res;
}

self.addEventListener('install', function () { self.skipWaiting(); });

self.addEventListener('activate', function (e) {
  e.waitUntil((async function () {
    var name = await cacheName();
    await dropOthers(name);
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', function (e) {
  var req = e.request;
  if (req.method !== 'GET') return; // POST/PATCH بتاعة Supabase: مفيش تدخّل

  var url;
  try { url = new URL(req.url); } catch (_) { return; }

  // بيانات؟ لأ. أي طلب عليه توكن أو مفتاح أو رايح لـAPI: شبكة بس.
  var auth = req.headers && (req.headers.get('authorization') || req.headers.get('apikey'));
  if (auth) return;
  if (url.origin !== self.location.origin) return;
  if (isApiPath(url.pathname)) return;

  e.respondWith((async function () {
    var name = await cacheName();

    // بصمة البناء: أي نشر جديد = كاش جديد
    if (url.pathname.indexOf('flutter_bootstrap.js') >= 0) {
      try {
        var fresh = await fetch(req, { cache: 'no-store' });
        if (fresh && fresh.ok) {
          var text = await fresh.clone().text();
          var want = PREFIX + hash(text);
          if (want !== name) {
            current = want;
            await dropOthers(want);
            name = want;
          }
          var cb = await caches.open(name);
          cb.put(req, fresh.clone());
          return fresh;
        }
      } catch (_) {}
      var cOld = await caches.open(name);
      var old = await cOld.match(req);
      if (old) return old;
      return fetch(req);
    }

    if (req.mode === 'navigate') return networkFirst(req, name);
    if (isStaticAsset(url)) return cacheFirst(req, name);
    return fetch(req); // أي حاجة تانية: زي ما هي
  })());
});

// ---------------------------- إشعارات الويب ----------------------------
self.addEventListener('push', function (e) {
  var d = {};
  try { d = e.data.json(); } catch (_) { d = { body: e.data ? e.data.text() : '' }; }
  e.waitUntil(self.registration.showNotification(d.title || 'تذكير بالدواء 💊', {
    body: d.body || '',
    icon: 'icons/Icon-192.png',
    badge: 'icons/Icon-192.png',
    tag: d.tag || undefined,
    dir: 'rtl',
    lang: 'ar',
    data: { url: d.url || './' }
  }));
});

self.addEventListener('notificationclick', function (e) {
  e.notification.close();
  var url = (e.notification.data && e.notification.data.url) || './';
  e.waitUntil(self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then(function (list) {
    for (var i = 0; i < list.length; i++) { if ('focus' in list[i]) return list[i].focus(); }
    return self.clients.openWindow(url);
  }));
});
