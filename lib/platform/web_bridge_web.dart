// تنفيذ الويب: نفس السلوك القديم بالحرف (localStorage + iframe + onMessage).
import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

@JS('eval')
external JSAny? _eval(String code);

@JS('window')
external _ClinicWindow get _win;

extension type _ClinicWindow(JSObject _) implements JSObject {
  external set clinicCtx(JSAny? v);
}

@JS('eval')
external JSString? _evalStr(String code);

@JS('eval')
external JSNumber? _evalNum(String code);

Future<void> initPlatformStorage() async {}

bool isPhoneViewport() {
  try {
    final v = _evalNum('Math.min(screen.width, screen.height)')?.toDartDouble ?? 9999;
    return v > 0 && v < 700;
  } catch (_) {
    return false;
  }
}

void ensureViewport() {
  try {
    _eval("(function(){var m=document.querySelector('meta[name=viewport]');if(!m){m=document.createElement('meta');m.name='viewport';document.head.appendChild(m);}m.content='width=device-width, initial-scale=1.0';})()");
  } catch (_) {}
}

// ------------------------------ التخزين المحلي ------------------------------
String? storeGet(String k) {
  try {
    return _evalStr('localStorage.getItem(' + jsonEncode(k) + ')')?.toDart;
  } catch (_) {
    return null;
  }
}

void storeSet(String k, String v) {
  try {
    _eval('localStorage.setItem(' + jsonEncode(k) + ',' + jsonEncode(v) + ')');
  } catch (_) {}
}

void storeDel(String k) {
  try {
    _eval('localStorage.removeItem(' + jsonEncode(k) + ')');
  } catch (_) {}
}

// ------------------------------ الشارت ثلاثي الأبعاد ------------------------------
void setupChartViewFactory() {
  ui_web.platformViewRegistry.registerViewFactory('teeth-chart-3d', (int viewId) {
    final f = html.IFrameElement()
      ..src = 'teeth.html?v=6'
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%'
      // Keyboard stays with the app page: the chart never keeps focus.
      ..setAttribute('tabindex', '-1')
      ..setAttribute('allow', 'fullscreen');
    return f;
  });
}

Widget chartSurface() => const HtmlElementView(viewType: 'teeth-chart-3d');

void setClinicCtx(Map<String, String> ctx) {
  try {
    _win.clinicCtx = ctx.jsify();
  } catch (_) {}
}

Stream<Map<String, dynamic>>? _msgs;
Stream<Map<String, dynamic>> chartMessages() {
  if (_msgs != null) return _msgs!;
  final c = StreamController<Map<String, dynamic>>.broadcast();
  html.window.onMessage.listen((e) {
    final data = e.data;
    if (data is! String) return;
    try {
      final m = jsonDecode(data);
      if (m is Map) c.add(Map<String, dynamic>.from(m));
    } catch (_) {}
  });
  _msgs = c.stream;
  return _msgs!;
}

const _scrollKeys = ['ArrowDown', 'ArrowUp', 'PageDown', 'PageUp', ' ', 'Spacebar', 'Home', 'End'];

Stream<String>? _keys;
Stream<String> chartKeys() {
  if (_keys != null) return _keys!;
  final c = StreamController<String>.broadcast();
  html.window.onKeyDown.listen((e) {
    final k = e.key ?? '';
    if (!_scrollKeys.contains(k)) return;
    /* لو الكيرسر جوه خانة كتابة، الزرار ملك الخانة مش للتمرير.
       من غير السطر ده المسافة كانت بتتاكل في كل التطبيق بعد أول مرة يفتح
       فيها المجسّم (الهاندلر ده بيتسجل على النافذة مرة واحدة وبيفضل شغال). */
    bool editable(dynamic el) {
      if (el is! html.HtmlElement) return false;
      final tag = el.tagName.toLowerCase();
      return tag == 'input' || tag == 'textarea' || tag == 'select' || (el.isContentEditable ?? false);
    }

    final ae = html.document.activeElement;
    if (editable(e.target) || editable(ae)) return;
    // منع تمرير الصفحة نفسها مرتين: التمرير بيتحسب هنا وبيتبعت للتطبيق.
    e.preventDefault();
    c.add(k);
  });
  _keys = c.stream;
  return _keys!;
}

Future<bool> shareText({required String title, required String text, required String url}) async {
  try {
    await SharePlus.instance.share(ShareParams(title: title, text: text + ' ' + url, subject: title));
    return true;
  } catch (_) {
    return false;
  }
}

// ------------------------------ فتح لينكات / طباعة ------------------------------
void runJs(String code) {
  try {
    _eval(code);
  } catch (_) {}
}

Future<void> openExternalUrl(String url, {bool sameTab = false}) async {
  runJs("window.open(" + jsonEncode(url) + ",'" + (sameTab ? '_self' : '_blank') + "')");
}

// ------------------------------ إشعارات الويب ------------------------------
@JS('clinicPush.support')
external JSString _pushSupport();
@JS('clinicPush.enable')
external JSPromise<JSString> _pushEnable(JSString key);
@JS('clinicPush.current')
external JSPromise<JSString> _pushCurrent();
@JS('clinicPush.disable')
external JSPromise<JSString> _pushDisable();
@JS('clinicPush.test')
external JSPromise<JSString> _pushTest();
@JS('clinicPush.subscription')
external JSPromise<JSString> _pushSubscription();

Future<String> pushSupportJson() async => _pushSupport().toDart;
Future<String> pushEnableJson(String key) async => (await _pushEnable(key.toJS).toDart).toDart;
Future<String> pushCurrentJson() async => (await _pushCurrent().toDart).toDart;
Future<String> pushDisableJson() async => (await _pushDisable().toDart).toDart;
Future<String> pushTestJson() async => (await _pushTest().toDart).toDart;
Future<String> pushSubscriptionJson() async => (await _pushSubscription().toDart).toDart;


// إشعارات الجهاز مش موجودة على الويب — الويب بيستخدم Web Push.
Future<String> localNotifyStatusJson() async => '{"native":false}';
Future<String> localNotifyAsk() async => '{"granted":false}';
Future<String> localNotifySchedule(String payloadJson) async => '{"scheduled":0}';


// ---------- ملفات: تنزيل نص + اختيار ملف نصي ----------
Future<bool> saveTextFile(String name, String text) async {
  final js = '(function(){var s=' + jsonEncode(text) + ';var b=new Blob([s],{type:"application/json;charset=utf-8"});var a=document.createElement("a");a.href=URL.createObjectURL(b);a.download=' + jsonEncode(name) + ';document.body.appendChild(a);a.click();setTimeout(function(){a.remove();},500);})()';
  runJs(js);
  return true;
}

Future<String?> pickTextFile() async {
  final input = html.FileUploadInputElement()..accept = '.json,application/json';
  input.click();
  await input.onChange.first;
  final files = input.files;
  if (files == null || files.isEmpty) return null;
  final reader = html.FileReader();
  reader.readAsText(files.first);
  await reader.onLoad.first;
  final r = reader.result;
  return r is String ? r : null;
}


// الويب: تنبيه الاشتراك محتاج Web Push من سيرفر (مش موجود في الريبو) — بيرجع صفر.
Future<String> localNotifySubscription(String payloadJson) async => '{"scheduled":0}';
