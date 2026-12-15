// الجسر بين التطبيق والشارت ثلاثي الأبعاد.
// ملف مشترك بين الويب والأندرويد: مفيش فيه أي حاجة خاصة بمنصة.
// التنفيذ الحقيقي في chart_host_web.dart (iframe) و chart_host_io.dart (WebView).

import 'package:flutter/widgets.dart';

/// رسائل الشارت → التطبيق.
class ChartMsg {
  static const data = 'teeth-data';     // الأسنان اللي اتلوّنت + الحالة
  static const height = 'teeth-height'; // ارتفاع المحتوى (للتمرير)
  static const key = 'teeth-key';       // ضغطة مفتاح جوّه الشارت
  static const scroll = 'teeth-scroll'; // تمرير
  static const sel = 'teeth-sel';       // السن اللي اتضغط عليه
}

/// المفاتيح اللي التطبيق بيبعت بيهم سياق الجلسة للشارت.
class ChartCtxKey {
  static const token = 'token';
  static const patientId = 'patientId';
  static const clinicId = 'clinicId';
  static const supabaseUrl = 'supabaseUrl';
  static const anonKey = 'anonKey';
}

/// العقد اللي كل منصة بتنفّذه.
///
/// [build] بترجّع الودجت اللي بيتحط في الشجرة (iframe على الويب، WebView على أندرويد).
/// [send] بتبعت رسالة للشارت.
/// [setContext] بتحدّث سياق الجلسة (التوكن والمريض والعيادة).
/// [reload] بتعيد تحميل الشارت من الأول.
abstract class ChartHost {
  Widget build(BuildContext context, {required ValueChanged<ChartMessage> onMessage});

  void send(String type, Map<String, dynamic> data);
  void setContext(Map<String, String> ctx);
  void reload();
  void dispose();
}

/// رسالة جاية من الشارت.
class ChartMessage {
  final String type;
  final Map<String, dynamic> data;
  const ChartMessage(this.type, this.data);

  static ChartMessage? parse(Object? raw) {
    if (raw is! Map) return null;
    final t = raw['type'];
    if (t is! String) return null;
    return ChartMessage(t, Map<String, dynamic>.from(raw));
  }
}
