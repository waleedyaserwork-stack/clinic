// ============================================================================
// فولتكس — الربط مع لوحة الاشتراكات المركزية.
// مشروع سوبابيز منفصل تمامًا عن مشروع العيادة. مفيش Supabase.initialize هنا،
// كل النداءات HTTP عادية بالمفتاح الـpublishable.
// ============================================================================
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String voltixUrl = 'https://ucmhyqseepwneqvddqwq.supabase.co';
const String voltixKey = 'sb_publishable_LLFFW6gY3v7R83bx9OJvtQ_RyEhoRsi';
const String voltixBucket = 'subscription-proofs';

/// سعر الاشتراك الشهري ورقم المحفظة اللي الدكتور بيحوّل عليه.
const int voltixMonthlyPrice = 2300;
const String voltixWalletNumber = '01119595332';

const String _codeKey = 'voltix_clinic_code_v1';
const String _statusCacheKey = 'voltix_status_cache_v2';

Map<String, String> get _headers => {
      'apikey': voltixKey,
      'Authorization': 'Bearer $voltixKey',
      'Content-Type': 'application/json',
    };

// ============================== الحالة ==============================

/// الحالة اللي بترجّعها فولتكس.
/// trial | active | suspended | expired | unknown
class VoltixState {
  final String status;
  final DateTime? renewsOn;
  final int? daysLeft;
  final bool active;
  final bool found;
  final DateTime checkedAt;
  final bool fresh; // true = من فولتكس دلوقتي، false = من الكاش

  const VoltixState({
    required this.status,
    this.renewsOn,
    this.daysLeft,
    this.active = false,
    this.found = true,
    required this.checkedAt,
    this.fresh = false,
  });

  /// مقفول؟ unknown مقفول كمان، إلا لو معانا حالة قديمة (الشبكة قطعت).
  bool get locked => status == 'suspended' || status == 'expired' || status == 'unknown';

  Map<String, dynamic> toJson() => {
        'status': status,
        'renews_on': renewsOn?.toIso8601String(),
        'days_left': daysLeft,
        'active': active,
        'found': found,
        'at': checkedAt.toIso8601String(),
      };

  static VoltixState? fromJson(String? raw, {bool fresh = false}) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return null;
      return VoltixState(
        status: (m['status'] ?? 'unknown').toString(),
        renewsOn: DateTime.tryParse((m['renews_on'] ?? '').toString()),
        daysLeft: m['days_left'] is int ? m['days_left'] as int : int.tryParse('${m['days_left']}'),
        active: m['active'] == true,
        found: m['found'] != false,
        checkedAt: DateTime.tryParse((m['at'] ?? '').toString()) ?? DateTime.now(),
        fresh: fresh,
      );
    } catch (_) {
      return null;
    }
  }
}

// ============================== كود العيادة ==============================

const _codeChars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// كود العيادة الثابت: CLINIC-XXXXXX، بيتولّد مرة واحدة وبيفضل للأبد.
Future<String> voltixClinicCode() async {
  final sp = await SharedPreferences.getInstance();
  final saved = sp.getString(_codeKey);
  if (saved != null && saved.startsWith('CLINIC-') && saved.length == 13) return saved;
  final rnd = Random.secure();
  final body = List.generate(6, (_) => _codeChars[rnd.nextInt(_codeChars.length)]).join();
  final code = 'CLINIC-$body';
  await sp.setString(_codeKey, code);
  return code;
}

Future<void> voltixSetClinicCode(String code) async {
  final sp = await SharedPreferences.getInstance();
  await sp.setString(_codeKey, code);
}

// ============================== النداءات ==============================

Future<dynamic> _rpc(String name, Map<String, dynamic> body) async {
  final r = await http
      .post(Uri.parse('$voltixUrl/rest/v1/rpc/$name'), headers: _headers, body: jsonEncode(body))
      .timeout(const Duration(seconds: 15));
  final raw = r.body.isEmpty ? '{}' : r.body;
  dynamic decoded;
  try {
    decoded = jsonDecode(raw);
  } catch (_) {
    decoded = {'message': raw};
  }
  if (r.statusCode >= 400) {
    // شكل الخطأ: {"code":"P0001","message":"bad_code"}
    final msg = decoded is Map ? (decoded['message'] ?? 'http ${r.statusCode}').toString() : 'http ${r.statusCode}';
    throw VoltixError(msg);
  }
  return decoded;
}

class VoltixError implements Exception {
  final String message;
  const VoltixError(this.message);
  @override
  String toString() => message;
}

/// أول تشغيل: بيسجّل العيادة في فولتكس. كود جديد = تجربة ١٤ يوم.
Future<VoltixState> clinicRegister({
  required String code,
  String? doctorName,
  String? phone,
  String? appUrl,
}) async {
  final m = await _rpc('clinic_register', {
    'p_code': code,
    if (doctorName != null && doctorName.trim().isNotEmpty) 'p_doctor_name': doctorName.trim(),
    if (phone != null && phone.trim().isNotEmpty) 'p_phone': phone.trim(),
    if (appUrl != null && appUrl.trim().isNotEmpty) 'p_app_url': appUrl.trim(),
  });
  final map = m is List ? (m.isEmpty ? <String, dynamic>{} : m.first as Map) : (m as Map);
  final st = VoltixState(
    status: (map['state'] ?? map['status'] ?? 'unknown').toString(),
    renewsOn: DateTime.tryParse((map['renews_on'] ?? '').toString()),
    daysLeft: map['days_left'] is int ? map['days_left'] as int : int.tryParse('${map['days_left']}'),
    active: map['active'] == true,
    found: map['found'] != false,
    checkedAt: DateTime.now(),
    fresh: true,
  );
  await _cache(st);
  return st;
}

/// قراءة الحالة بس (بدون أي كتابة).
Future<VoltixState?> voltixClinicStatus(String code) async {
  try {
    final m = await _rpc('voltix_clinic_status', {'p_code': code});
    final map = m is List ? (m.isEmpty ? <String, dynamic>{} : m.first as Map) : (m as Map);
    final status = (map['status'] ?? 'unknown').toString();
    final paidUntil = DateTime.tryParse((map['paid_until'] ?? '').toString());
    final st = VoltixState(
      status: status,
      renewsOn: paidUntil,
      daysLeft: paidUntil == null ? null : paidUntil.difference(DateTime.now()).inDays,
      active: status == 'active' || status == 'trial',
      found: status != 'unknown',
      checkedAt: DateTime.now(),
      fresh: true,
    );
    await _cache(st);
    return st;
  } catch (_) {
    // الشبكة أو فولتكس وقع: بنرجع آخر حالة معروفة. مش بنقفل الدكتور بسببنا.
    return cachedVoltixState();
  }
}

Future<void> _cache(VoltixState st) async {
  final sp = await SharedPreferences.getInstance();
  await sp.setString(_statusCacheKey, jsonEncode(st.toJson()));
}

Future<VoltixState?> cachedVoltixState() async {
  final sp = await SharedPreferences.getInstance();
  return VoltixState.fromJson(sp.getString(_statusCacheKey));
}

// ============================== رفع إثبات الدفع ==============================

/// بيرفع الصورة على bucket الاشتراكات. بيرجّع المسار لو نجح.
/// upsert: false إلزامي — إعادة الرفع على نفس المسار بترجع 403.
Future<String> voltixUploadProof({
  required String code,
  required List<int> bytes,
  String contentType = 'image/jpeg',
}) async {
  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  final stamp = '${now.year}-${two(now.month)}-${two(now.day)}-${two(now.hour)}${two(now.minute)}${two(now.second)}';
  final rnd = Random.secure();
  final uuid = List.generate(32, (_) => '0123456789abcdef'[rnd.nextInt(16)]).join();
  final ext = contentType.contains('png') ? 'png' : 'jpg';
  final path = '$code/$stamp-$uuid.$ext';

  final r = await http
      .post(
        Uri.parse('$voltixUrl/storage/v1/object/$voltixBucket/$path'),
        headers: {
          'apikey': voltixKey,
          'Authorization': 'Bearer $voltixKey',
          'Content-Type': contentType,
          'x-upsert': 'false',
        },
        body: bytes,
      )
      .timeout(const Duration(seconds: 40));
  if (r.statusCode != 200 && r.statusCode != 201) {
    throw VoltixError('upload ${r.statusCode}: ${r.body}');
  }
  return path;
}

/// بعد رفع الصورة: تسجيل طلب التجديد.
Future<String?> voltixSubmitPaymentRequest({
  required String code,
  required String proofPath,
  String? note,
}) async {
  final m = await _rpc('voltix_submit_payment_request', {
    'p_code': code,
    'p_proof_path': proofPath,
    if (note != null && note.trim().isNotEmpty) 'p_note': note.trim(),
  });
  final map = m is List ? (m.isEmpty ? <String, dynamic>{} : m.first as Map) : (m as Map);
  return map['request_id']?.toString();
}
