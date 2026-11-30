(function () {
  var SW = 'flutter_service_worker.js';
  function key(s) {
    var p = '='.repeat((4 - s.length % 4) % 4);
    var b = (s + p).replace(/-/g, '+').replace(/_/g, '/');
    var raw = atob(b), out = new Uint8Array(raw.length);
    for (var i = 0; i < raw.length; i++) out[i] = raw.charCodeAt(i);
    return out;
  }
  async function reg() {
    var r = await navigator.serviceWorker.getRegistration();
    if (!r) r = await navigator.serviceWorker.register(SW);
    await navigator.serviceWorker.ready;
    return r;
  }
  window.clinicPush = {
    support: function () {
      var ua = navigator.userAgent || '';
      var ios = /iphone|ipad|ipod/i.test(ua) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
      var standalone = (window.matchMedia && window.matchMedia('(display-mode: standalone)').matches) || navigator.standalone === true;
      return JSON.stringify({
        sw: 'serviceWorker' in navigator,
        push: 'PushManager' in window && 'Notification' in window,
        ios: ios,
        standalone: standalone,
        perm: 'Notification' in window ? Notification.permission : 'unsupported'
      });
    },
    enable: async function (k) {
      var perm = await Notification.requestPermission(); // first, so the tap counts as a user action
      if (perm !== 'granted') throw new Error('denied');
      var r = await reg();
      var s = await r.pushManager.getSubscription();
      if (!s) s = await r.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: key(k) });
      return JSON.stringify(s);
    },
    current: async function () {
      if (!('serviceWorker' in navigator)) return '';
      var r = await navigator.serviceWorker.getRegistration();
      if (!r) return '';
      var s = await r.pushManager.getSubscription();
      return s ? s.endpoint : '';
    },
    subscription: async function () {
      if (!('serviceWorker' in navigator)) return '';
      var r = await navigator.serviceWorker.getRegistration();
      if (!r) return '';
      var s = await r.pushManager.getSubscription();
      return s ? JSON.stringify(s) : '';
    },
    pref: function (k) { try { return localStorage.getItem('cp_' + k) || ''; } catch (e) { return ''; } },
    setPref: function (k, v) { try { localStorage.setItem('cp_' + k, v); } catch (e) {} },
    disable: async function () {
      var r = await navigator.serviceWorker.getRegistration();
      if (!r) return '';
      var s = await r.pushManager.getSubscription();
      if (!s) return '';
      var ep = s.endpoint;
      await s.unsubscribe();
      return ep;
    },
    test: async function () {
      var r = await reg();
      await r.showNotification('تذكير بالدواء 💊', { body: 'ده إشعار تجريبي', icon: 'icons/Icon-192.png', dir: 'rtl', lang: 'ar' });
      return 'ok';
    }
  };
  if ('serviceWorker' in navigator) window.addEventListener('load', function () { reg().catch(function () {}); });
})();
