// تنفيذ الأندرويد: shared_preferences بدل localStorage، وبديل مؤقت للشارت.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

final Map<String, String> _cache = {};
bool _ready = false;

Future<void> initPlatformStorage() async {
  if (_ready) return;
  final sp = await SharedPreferences.getInstance();
  for (final k in sp.getKeys()) {
    final v = sp.get(k);
    if (v is String) _cache[k] = v;
  }
  _ready = true;
}

bool isPhoneViewport() {
  try {
    final v = WidgetsBinding.instance.platformDispatcher.views.first;
    final short = v.physicalSize.shortestSide / v.devicePixelRatio;
    return short < 700;
  } catch (_) {
    return true; // الموبايل هو الافتراضي على أندرويد
  }
}

void ensureViewport() {}

// ------------------------------ التخزين المحلي ------------------------------
String? storeGet(String k) => _cache[k];

void storeSet(String k, String v) {
  _cache[k] = v;
  SharedPreferences.getInstance().then((sp) => sp.setString(k, v));
}

void storeDel(String k) {
  _cache.remove(k);
  SharedPreferences.getInstance().then((sp) => sp.remove(k));
}

// ------------------------------ الشارت ثلاثي الأبعاد ------------------------------
// صفحة الشارت بتتحمّل في WebView من نفس العنوان اللايف، والجسر بينها وبين
// التطبيق قناة JavaScriptChannel اسمها clinicHost.
const String _chartUrl = 'https://waleedyaserwork-stack.github.io/clinic/teeth.html?v=6';

final StreamController<Map<String, dynamic>> _msgCtrl = StreamController<Map<String, dynamic>>.broadcast();
Map<String, String> _ctx = {};
WebViewController? _ctl;
bool _ctxPushed = false;

void setupChartViewFactory() {}

Widget chartSurface() => const _ChartWebView();

Stream<Map<String, dynamic>> chartMessages() => _msgCtrl.stream;

void setClinicCtx(Map<String, String> ctx) {
  _ctx = ctx;
  final c = _ctl;
  if (c != null) _pushCtx(c, reloadIfNeeded: true);
}

Future<void> _pushCtx(WebViewController c, {bool reloadIfNeeded = false}) async {
  if (_ctx.isEmpty) return;
  try {
    await c.runJavaScript('window.clinicCtx=' + jsonEncode(_ctx) + ';');
    // الشارت بيقرا السياق أول ما الصفحة تفتح، فبنعيد التحميل مرة واحدة بس.
    if (reloadIfNeeded && !_ctxPushed) {
      _ctxPushed = true;
      await c.reload();
    }
  } catch (_) {}
}

class _ChartWebView extends StatefulWidget {
  const _ChartWebView();
  @override
  State<_ChartWebView> createState() => _ChartWebViewState();
}

class _ChartWebViewState extends State<_ChartWebView> {
  @override
  void initState() {
    super.initState();
    late final WebViewController c;
    c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFFFFFFF))
      ..addJavaScriptChannel('clinicHost', onMessageReceived: (m) {
        try {
          final d = jsonDecode(m.message);
          if (d is Map) _msgCtrl.add(Map<String, dynamic>.from(d));
        } catch (_) {}
      })
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) async {
          if (!_ctxPushed) {
            await _pushCtx(c, reloadIfNeeded: true);
          }
        },
      ))
      ..loadRequest(Uri.parse(_chartUrl));
    _ctl = c;
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _ctl!);
}





Stream<String> chartKeys() => const Stream.empty();

Future<bool> shareText({required String title, required String text, required String url}) async {
  try {
    await SharePlus.instance.share(ShareParams(title: title, text: text, subject: title));
    return true;
  } catch (_) {
    return false;
  }
}

// ------------------------------ فتح لينكات ------------------------------
void runJs(String code) {}

Future<void> openExternalUrl(String url, {bool sameTab = false}) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

// ------------------------------ إشعارات ------------------------------
// إشعارات الويب مش موجودة على أندرويد. الرد بشكل صالح عشان الشاشات متقعش.
Future<String> pushSupportJson() async => '{"sw":false,"push":false,"ios":false,"standalone":true}';
Future<String> pushEnableJson(String key) async => '{"ok":false,"reason":"android"}';
Future<String> pushCurrentJson() async => '{"ok":false,"reason":"android"}';
Future<String> pushDisableJson() async => '{"ok":true}';
Future<String> pushTestJson() async => '{"ok":false,"reason":"android"}';
Future<String> pushSubscriptionJson() async => '{}';
