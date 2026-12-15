// تنفيذ الأندرويد: shared_preferences بدل localStorage، وبديل مؤقت للشارت.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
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
// لسه: الشارت على أندرويد هيتعمل بـWebView في الخطوة الجاية.
void setupChartViewFactory() {}

Widget chartSurface() => Container(
      color: const Color(0xFFF1EFFA),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(20),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.view_in_ar_rounded, size: 44, color: Color(0xFF6C5CE7)),
          SizedBox(height: 10),
          Text('الشارت ثلاثي الأبعاد هيتفعّل في تحديث جاي',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF6B6785))),
        ],
      ),
    );

void setClinicCtx(Map<String, String> ctx) {}

Stream<Map<String, dynamic>> chartMessages() => const Stream.empty();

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
