// تنفيذ الأندرويد: shared_preferences بدل localStorage، وبديل مؤقت للشارت.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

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
Future<String> pushSupportJson() async => '{"sw":false,"push":false,"ios":false,"standalone":true,"native":true}';
Future<String> pushEnableJson(String key) async => '{"ok":false,"reason":"android"}';
Future<String> pushCurrentJson() async => '{"ok":false,"reason":"android"}';
Future<String> pushDisableJson() async => '{"ok":true}';
Future<String> pushTestJson() async => '{"ok":false,"reason":"android"}';
Future<String> pushSubscriptionJson() async => '{}';


// ------------------------- إشعارات محلية (أندرويد) -------------------------
// الويب عنده Web Push، وأندرويد مش عنده Web Push خالص. هنا بنجدول التذكيرات
// على الموبايل نفسه بـflutter_local_notifications + timezone: من غير سيرفر،
// من غير Firebase، ومن غير أي فلوس. الجدولة بتتعاد كل ما التطبيق يتفتح.
final FlutterLocalNotificationsPlugin _localNotif = FlutterLocalNotificationsPlugin();
bool _localNotifReady = false;

Future<void> _localNotifInit() async {
  if (_localNotifReady) return;
  tzdata.initializeTimeZones();
  await _localNotif.initialize(
    settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
  );
  _localNotifReady = true;
}

AndroidFlutterLocalNotificationsPlugin? get _androidLocal =>
    _localNotif.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

Future<String> localNotifyStatusJson() async {
  try {
    await _localNotifInit();
    final on = await _androidLocal?.areNotificationsEnabled();
    return jsonEncode({'native': true, 'granted': on == true});
  } catch (e) {
    return jsonEncode({'native': true, 'granted': false, 'error': e.toString()});
  }
}

Future<String> localNotifyAsk() async {
  try {
    await _localNotifInit();
    final granted = await _androidLocal?.requestNotificationsPermission();
    return jsonEncode({'granted': granted == true});
  } catch (e) {
    return jsonEncode({'granted': false, 'error': e.toString()});
  }
}

/* الجدولة: بنمسح كل القديم وبنعيد بناء كل حاجة من البيانات اللي جاية من الشاشة،
   فمفيش تذكير مكرر ومفيش تذكير ملغي بيفضل شغال.
   المواعيد: يوم قبل / ساعتين قبل / في الميعاد. الدوا: كل وقت لحد end_date،
   ونافذة 14 يوم بحد أقصى 200 إشعار عشان ما نتقلش على أندرويد. */
Future<String> localNotifySchedule(String payloadJson) async {
  try {
    await _localNotifInit();
    await _localNotif.cancelAll();
    final p = jsonDecode(payloadJson) as Map;
    final clinic = (p['clinic'] ?? '').toString().trim();
    final now = DateTime.now();
    final items = <Map<String, dynamic>>[];

    for (final m in (p['meds'] as List? ?? const [])) {
      if (m is! Map) continue;
      final times = [for (final t in (m['times'] as List? ?? const [])) t.toString()];
      final end = DateTime.tryParse((m['end_date'] ?? '').toString());
      if (times.isEmpty || end == null) continue;
      for (var d = 0; d < 14; d++) {
        final day = DateTime(now.year, now.month, now.day + d);
        if (day.isAfter(DateTime(end.year, end.month, end.day))) break;
        for (final t in times) {
          final parts = t.split(':');
          if (parts.length < 2) continue;
          final h = int.tryParse(parts[0].trim());
          final mi = int.tryParse(parts[1].trim());
          if (h == null || mi == null || h < 0 || h > 23 || mi < 0 || mi > 59) continue;
          final when = DateTime(day.year, day.month, day.day, h, mi);
          if (!when.isAfter(now)) continue;
          items.add({'w': when, 't': 'موعد الدوا', 'b': 'تذكير بموعد الدواء'});
        }
      }
    }

    for (final a in (p['appts'] as List? ?? const [])) {
      if (a is! Map) continue;
      final at = DateTime.tryParse((a['starts_at'] ?? '').toString());
      if (at == null) continue;
      const body = 'ميعادك في العيادة';
      for (final off in const [Duration(hours: 24), Duration(hours: 2), Duration.zero]) {
        final when = at.subtract(off);
        if (!when.isAfter(now)) continue;
        final title = off.inHours == 24 ? 'ميعادك بكرة' : (off.inHours == 2 ? 'ميعادك بعد ساعتين' : 'ميعادك دلوقتي');
        items.add({'w': when, 't': title, 'b': body});
      }
    }

    items.sort((x, y) => (x['w'] as DateTime).compareTo(y['w'] as DateTime));
    final cap = items.length > 200 ? items.sublist(0, 200) : items;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'clinic_reminders',
        'تذكيرات العيادة',
        channelDescription: 'مواعيد الدوا والزيارات',
        importance: Importance.max,
        priority: Priority.high,
      ),
    );
    var n = 0;
    for (final it in cap) {
      final when = it['w'] as DateTime;
      await _localNotif.zonedSchedule(
        id: 1000 + n,
        scheduledDate: tz.TZDateTime.from(when.toUtc(), tz.UTC),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        // اسم العيادة في العنوان نفسه: الإشعار يبان من العيادة مش تذكير عام.
        title: clinic.isEmpty ? (it['t'] as String?) : clinic + ' — ' + (it['t'] as String),
        body: it['b'] as String,
      );
      n++;
    }
    return jsonEncode({'scheduled': n});
  } catch (e) {
    return jsonEncode({'scheduled': 0, 'error': e.toString()});
  }
}


// ---------- ملفات على الموبايل: حفظ في التنزيلات + اختيار ملف ----------
// file_picker بيستخدم شيت الحفظ بتاع أندرويد نفسه، فالدكتور بيختار «التنزيلات»
// ويبقى الملف في مكان يعرفه. البايتس بتتحفظ كاملة (مش نص ممكن يتقص).
Future<bool> saveTextFile(String name, String text) async {
  try {
    final bytes = Uint8List.fromList(utf8.encode(text));
    final uri = await FilePicker.saveFile(
      fileName: name,
      bytes: bytes,
      mimeType: 'application/json',
      dialogTitle: name,
    );
    return uri != null;
  } catch (_) {
    return false;
  }
}

Future<String?> pickTextFile() async {
  try {
    final f = await FilePicker.pickFile(
      dialogTitle: 'اختار ملف النسخة',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (f == null) return null;
    final bytes = await f.readAsBytes();
    return utf8.decode(bytes);
  } catch (_) {
    return null;
  }
}


// ---------- تنبيه الدكتور قبل انتهاء الاشتراك ----------
// إشعار محلي على الموبايل قبل الانتهاء بـ٥ أيام. الويب محتاج Web Push من سيرفر،
// فالويب بيرجع صفر (المسار ده للـAPK).
Future<String> localNotifySubscription(String payloadJson) async {
  try {
    await _localNotifInit();
    final p = jsonDecode(payloadJson) as Map;
    final clinic = (p['clinic'] ?? '').toString().trim();
    final title = clinic.isEmpty ? 'اشتراك العيادة' : clinic;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'clinic_subscription',
        'اشتراك العيادة',
        channelDescription: 'تنبيهات الاشتراك والتجربة',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    // بنمسح أي تنبيه اشتراك قديم قبل ما نجدول من جديد (مفيش تكرار)
    for (final id in [9000, 9001, 9002, 9003]) {
      await _localNotif.cancel(id: id);
    }

    Future<void> at(int id, DateTime when, String body) async {
      if (when.isBefore(DateTime.now())) return;
      await _localNotif.zonedSchedule(
        id: id,
        scheduledDate: tz.TZDateTime.from(when.toUtc(), tz.UTC),
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
      );
    }

    final paid = DateTime.tryParse((p['paid_until'] ?? '').toString());
    if (paid != null && paid.isAfter(DateTime.now())) {
      // مشترك: تنبيه واحد قبل الانتهاء بـ٥ أيام
      await at(9000, DateTime(paid.year, paid.month, paid.day - 5, 10, 0),
          'الاشتراك قرب يخلص — ' + paid.day.toString() + '/' + paid.month.toString() + '/' + paid.year.toString());
      return jsonEncode({'scheduled': 1});
    }

    final trialEnd = DateTime.tryParse((p['trial_end'] ?? '').toString());
    if (trialEnd != null) {
      // تجربة: تنبيه كل يوم في آخر ٣ أيام
      final e = DateTime(trialEnd.year, trialEnd.month, trialEnd.day);
      await at(9001, e.subtract(const Duration(days: 3)).add(const Duration(hours: 10)), 'فاضل ٣ أيام على نهاية التجربة');
      await at(9002, e.subtract(const Duration(days: 2)).add(const Duration(hours: 10)), 'فاضل يومين على نهاية التجربة');
      await at(9003, e.subtract(const Duration(days: 1)).add(const Duration(hours: 10)), 'فاضل يوم واحد على نهاية التجربة');
      return jsonEncode({'scheduled': 3});
    }
    return jsonEncode({'scheduled': 0});
  } catch (e) {
    return jsonEncode({'scheduled': 0, 'error': e.toString()});
  }
}
