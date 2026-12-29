// كلينك: بنسجل service worker بتاعنا بدل بتاع Flutter.
// ليه؟ بتاع Flutter (اللي بيتحط من deploy.yml) بيمسح كل الكاش عند التفعيل،
// فكل فتحة بعد ١٠ دقايق بتنزّل التطبيق كله من الأول (٣.٦ ميجا).
// الملف ده عادي في الريبو، مش محتاج أي تعديل على الـworkflow.
{{flutter_js}}
{{flutter_build_config}}

(function () {
  try {
    if ('serviceWorker' in navigator) {
      navigator.serviceWorker.register('clinic-sw.js', { scope: './' }).catch(function () {});
    }
  } catch (e) {}
})();

_flutter.loader.load();
