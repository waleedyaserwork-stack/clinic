import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as mat;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:supabase_flutter/supabase_flutter.dart';

// Supabase project values (the publishable key is meant to be public).
const supabaseUrl = 'https://jlskqdygbzigqomwctwl.supabase.co';
const supabaseAnonKey = 'sb_publishable_Uop1Pwr-pUIrbIzDQEDI1g_fkgPvoVQ';

const kPrimary = Color(0xFF1E40AF);
const kPrimaryDark = Color(0xFF172A73);
const kCoral = Color(0xFFFF6B57);
const kBg = Color(0xFFF2F5FB);
const kInk = Color(0xFF0F172A);
const kMuted = Color(0xFF64748B);
const kLine = Color(0xFFE2E8F0);
const kAmber = Color(0xFFB45309);

final sb = Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // If any screen crashes, show the error text instead of a blank page.
  ErrorWidget.builder = (details) => Material(
        color: Colors.white,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Text(details.exceptionAsString(), style: const TextStyle(color: Colors.red, fontSize: 12)),
          ),
        ),
      );
  try {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  } catch (e) {
    runApp(MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Directionality(textDirection: TextDirection.ltr, child: Text('Startup error: ' + e.toString())),
          ),
        ),
      ),
    ));
    return;
  }
  runApp(const ClinicApp());
}

// ---------------- language (Arabic / English) ----------------
final ValueNotifier<String> gLang = ValueNotifier<String>('ar');
bool get isAr => gLang.value == 'ar';
String get loc => isAr ? 'ar' : 'en';
String L(String ar, String en) => isAr ? ar : en;

void setLang(String c) {
  if (gLang.value == c) return;
  gLang.value = c;
  runJs("try{localStorage.setItem('lang','" + c + "')}catch(e){}");
}

const Map<String, String> kEn = {
  'تذكيراتي': 'Reminders',
  ' ج': ' EGP',
  'مع كل مواعيده وزياراته وروشتاته نهائيا، ومينفعش ترجعهم.': 'along with all his appointments, visits and prescriptions, permanently. This cannot be undone.',
  'يوم': 'day',
  '1. اختار اليوم': '1. Choose the day',
  '2. اختار الساعة': '2. Choose the time',
  '3. سبب الزيارة (اختياري)': '3. Reason for the visit (optional)',
  'آخر زيارة': 'Last visit',
  'أمراض مزمنة': 'Chronic conditions',
  'أمراض مزمنة: ': 'Chronic conditions: ',
  'أهلاً ': 'Hello ',
  'أهلاً يا دكتور 👋': 'Hello Doctor 👋',
  'أيوه، إلغاء': 'Yes, cancel',
  'إضافة دواء': 'Add medicine',
  'إلغاء': 'Cancel',
  'إلغاء الحجز': 'Cancel booking',
  'إلغاء الحجز؟': 'Cancel this booking?',
  'إنشاء الحساب': 'Create account',
  'ابحث بالاسم أو الرقم': 'Search by name or phone',
  'ابدأ الكشف': 'Start visit',
  'اتصال': 'Call',
  'احجز': 'Book',
  'احجز كشفك وتابع سجلك الطبي': 'Book your visit and follow your medical record',
  'احجز ميعاد': 'Book appointment',
  'احذف نهائيا': 'Delete permanently',
  'اسم الدواء': 'Medicine name',
  'اكتب اسمك بالكامل': 'Write your full name',
  'الإجمالي: ': 'Total: ',
  'الاسم': 'Name',
  'الاسم بالكامل': 'Full name',
  'الباسورد': 'Password',
  'الباسورد 6 حروف أو أرقام على الأقل': 'Password must be at least 6 characters',
  'التشخيص': 'Diagnosis',
  'التفاصيل': 'Details',
  'التكرار': 'Frequency',
  'الجاي: ': 'Next: ',
  'الجرعة': 'Dose',
  'الحساب': 'Billing',
  'الحساب اتعمل، سجل دخول': 'Account created, please sign in',
  'الحساسية': 'Allergies',
  'الحساسية: ': 'Allergies: ',
  'الرئيسية': 'Home',
  'الرقم أو الباسورد غلط': 'Wrong phone number or password',
  'الرقم ده مسجل قبل كده، سجل دخول': 'This number is already registered, please sign in',
  'الروشتة': 'Prescription',
  'السابقة': 'Past',
  'السبب: ': 'Reason: ',
  'الشكوى': 'Complaint',
  'الشهر ده': 'This month',
  'العيادة': 'Clinic',
  'القادمة': 'Upcoming',
  'الكشف: ': 'Fee: ',
  'المتابعات': 'Follow-ups',
  'المتابعة: ': 'Follow-up: ',
  'المحصّل': 'Collected',
  'المدة': 'Duration',
  'المرضى': 'Patients',
  'المواعيد': 'Appointments',
  'الموقع': 'Location',
  'الميعاد ده اتحجز، اختار غيره': 'This slot was just booked, choose another',
  'الميعاد هيتلغي وهيفضى لمريض تاني.': 'The appointment will be cancelled and the slot freed for another patient.',
  'النهاردة': 'Today',
  'بعد ': 'In ',
  'تأكيد الحجز': 'Confirm booking',
  'تأكيد الميعاد الجديد': 'Confirm new time',
  'تحديث': 'Refresh',
  'تسجيل الخروج؟': 'Sign out?',
  'تسجيل الدخول': 'Sign in',
  'تعديل المعلومات الطبية': 'Edit medical info',
  'تغيير الميعاد': 'Reschedule',
  'تم الحجز ✅': 'Booked ✅',
  'تم الدفع': 'Paid',
  'تم الكشف': 'Done',
  'تم تغيير الميعاد ✅': 'Rescheduled ✅',
  'تم حفظ الكشف ✅': 'Visit saved ✅',
  'جاري الحجز...': 'Booking...',
  'حجوزات النهاردة': "Today's bookings",
  'حذف المريض': 'Delete patient',
  'حذف المريض؟': 'Delete this patient?',
  'حساب جديد': 'New account',
  'حصل خطأ: ': 'Error: ',
  'حفظ': 'Save',
  'حفظ الكشف': 'Save visit',
  'خروج': 'Sign out',
  'د/ محمد العزب': 'Dr. Mohamed El-Azab',
  'دخول': 'Sign in',
  'رقم الموبايل': 'Phone number',
  'رقم الموبايل (11 رقم)': 'Phone number (11 digits)',
  'رقم الموبايل لازم 11 رقم ويبدأ بـ 01': 'Phone must be 11 digits and start with 01',
  'زيارات': 'Visits',
  'زيارات الشهر': 'Visits this month',
  'سجل الزيارات': 'Visit history',
  'سجلي': 'My record',
  'سجلي الطبي': 'My medical record',
  'سعر الكشف (جنيه)': 'Visit fee (EGP)',
  'طباعة الروشتة': 'Print prescription',
  'عرض': 'View',
  'عندي حساب، تسجيل دخول': 'I have an account, sign in',
  'فات ': 'Overdue ',
  'كشف جديد': 'New visit',
  'كشف: ': 'Visit: ',
  'كل المرضى': 'All patients',
  'لا': 'No',
  'لا يوجد': 'None',
  'لسه مفيش زيارات متسجلة.': 'No visits recorded yet.',
  'لم يحضر': 'No show',
  'لم يُحصّل': 'Uncollected',
  'لم يُدفع': 'Unpaid',
  'لم يُدفع، اضغط للتحصيل': 'Unpaid, tap to mark paid',
  'متابعات': 'Follow-ups',
  'مثلا: كشف جديد، متابعة': 'e.g. new visit, follow-up',
  'محجوز': 'Booked',
  'محصّل': 'Collected',
  'مدفوع': 'Paid',
  'مدفوع ✓': 'Paid ✓',
  'مريض جديد': 'New patient',
  'مريض جديد؟ سجل هنا': 'New patient? Sign up here',
  'مستني': 'Waiting',
  'مستني الكشف': 'Waiting',
  'معلومات طبية': 'Medical info',
  'مفيش حاجة هنا': 'Nothing here',
  'مفيش حجوزات النهاردة': 'No bookings today',
  'مفيش دكتور متسجل لسه': 'No doctor registered yet',
  'مفيش زيارات متسجلة': 'No visits recorded',
  'مفيش زيارات متسجلة لسه. بعد أول كشف هتلاقي هنا التشخيص والروشتة.': 'No visits yet. After your first visit you will see the diagnosis and prescription here.',
  'مفيش زيارات هنا': 'No visits here',
  'مفيش عيادة متسجلة. شغل ملف setup الخاص بالعيادة في Supabase.': 'No clinic is set up. Run the clinic setup file in Supabase.',
  'مفيش متابعات جاية. بتظهر هنا لما تحدد ميعاد متابعة في الكشف.': 'No upcoming follow-ups. They appear here when you set a follow-up date in a visit.',
  'مفيش مرضى لسه': 'No patients yet',
  'مفيش مواعيد': 'No appointments',
  'مفيش مواعيد فاضية في اليوم ده، جرب يوم تاني': 'No free slots on this day, try another day',
  'مفيش مواعيد لسه': 'No appointments yet',
  'مفيش مواعيد متاحة حاليا': 'No available appointments right now',
  'مفيش ميعاد محجوز. اضغط احجز ميعاد.': 'No booked appointment. Tap Book appointment.',
  'مقدرتش أحذف المريض': "Couldn't delete the patient",
  'مقدرتش أفتح ملف المريض': "Couldn't open the patient file",
  'مقدرتش ألغي الحجز': "Couldn't cancel the booking",
  'ملاحظات (المريض يشوفها)': 'Notes (the patient can see them)',
  'ملاحظات الدكتور': "Doctor's notes",
  'ملاحظة خاصة (مش بتظهر للمريض): ': 'Private note (hidden from the patient): ',
  'ملاحظة خاصة بيك (المريض مش بيشوفها)': 'Private note for you (hidden from the patient)',
  'ملغي': 'Cancelled',
  'مواعيد النهاردة': "Today's appointments",
  'مواعيدي': 'My appointments',
  'ميعاد المتابعة (اختياري)': 'Follow-up date (optional)',
  'ميعادك الجاي': 'Your next appointment',
  'ميعادك: ': 'Your time: ',
  'هيتحذف ': 'Will delete ',
  'دكتورك': 'Your doctor',
  'زياراتي': 'My visits',
  'الإعدادات': 'Settings',

};

String tr(String s) {
  if (isAr) return s;
  final e = kEn[s];
  if (e != null) return e;
  for (final k in kEn.keys) {
    if ((k.endsWith(' ') || k.endsWith(': ')) && s.startsWith(k)) return kEn[k]! + s.substring(k.length);
  }
  return s;
}

// Replaces the built-in Text: Arabic strings are translated when the app is in English.
class Text extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  const Text(this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow});
  @override
  Widget build(BuildContext context) => mat.Text(tr(data), style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow);
}

class LangToggle extends StatelessWidget {
  const LangToggle({super.key});
  Widget seg(String code, String label) {
    final on = gLang.value == code;
    return GestureDetector(
      onTap: () => setLang(code),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: on ? kPrimary : Colors.transparent, borderRadius: BorderRadius.circular(18)),
        child: mat.Text(label, style: TextStyle(color: on ? Colors.white : kMuted, fontWeight: FontWeight.w700, fontSize: 12.5)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Color(0x1A1E40AF), blurRadius: 12, offset: Offset(0, 4))],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [seg('ar', 'ع'), seg('en', 'EN')]),
      );
}

class RoundBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  const RoundBtn(this.icon, {super.key, this.onTap, this.tooltip});
  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip ?? '',
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x1A1E40AF), blurRadius: 12, offset: Offset(0, 4))]),
            child: Icon(icon, color: kInk, size: 22),
          ),
        ),
      );
}

// Top bar of the home screens: logo, language switch, one round button.
class HomeTopBar extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  const HomeTopBar({super.key, required this.icon, required this.onTap, required this.tooltip});
  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Row(children: [
            Container(
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
              child: const ClipOval(child: LogoMark(size: 42)),
            ),
            const SizedBox(width: 10),
            const LangToggle(),
            const Spacer(),
            RoundBtn(icon, onTap: onTap, tooltip: tooltip),
          ]),
        ),
      );
}

// Curved-notch bottom bar. The selected icon sits in a raised circle that slides between tabs.
class NavItem {
  final IconData icon;
  final String label;
  const NavItem(this.icon, this.label);
}

class NotchNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final List<NavItem> items;
  const NotchNav({super.key, required this.index, required this.onTap, required this.items});
  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final bottom = MediaQuery.of(context).padding.bottom;
    return SizedBox(
      height: 80 + bottom,
      child: LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final n = items.length;
        double xOf(int i) {
          final p = (i + 0.5) / n;
          return rtl ? w * (1 - p) : w * p;
        }

        return TweenAnimationBuilder<double>(
          tween: Tween<double>(end: xOf(index)),
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          builder: (context, x, _) => Stack(clipBehavior: Clip.none, children: [
            Positioned(left: 0, right: 0, top: 0, height: 80 + bottom, child: CustomPaint(painter: _NotchPainter(x))),
            Positioned(
              left: x - 31,
              top: -26,
              child: Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [Color(0xFF2F5BD8), kPrimary], begin: Alignment.topRight, end: Alignment.bottomLeft),
                  border: Border.all(color: Colors.white, width: 5),
                  boxShadow: const [BoxShadow(color: Color(0x661E40AF), blurRadius: 18, offset: Offset(0, 8))],
                ),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (ch, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: ch)),
                  child: Icon(items[index].icon, key: ValueKey(index), color: Colors.white, size: 26),
                ),
              ),
            ),
            for (int i = 0; i < n; i++)
              Positioned(
                left: xOf(i) - w / n / 2,
                width: w / n,
                top: 0,
                height: 80,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: Column(children: [
                    const SizedBox(height: 26),
                    Opacity(opacity: i == index ? 0 : 1, child: Icon(items[i].icon, color: const Color(0xFF8792AD), size: 23)),
                    const SizedBox(height: 4),
                    mat.Text(tr(items[i].label),
                        maxLines: 1,
                        style: TextStyle(fontSize: 11, fontWeight: i == index ? FontWeight.w800 : FontWeight.w600, color: i == index ? kPrimary : const Color(0xFF8792AD))),
                  ]),
                ),
              ),
          ]),
        );
      }),
    );
  }
}

class _NotchPainter extends CustomPainter {
  final double x;
  _NotchPainter(this.x);
  @override
  void paint(Canvas canvas, Size size) {
    final bar = Path()..addRRect(RRect.fromRectAndCorners(Rect.fromLTWH(0, 0, size.width, size.height), topLeft: const Radius.circular(26), topRight: const Radius.circular(26)));
    final notch = Path()
      ..moveTo(x - 54, -4)
      ..cubicTo(x - 32, -4, x - 38, 44, x, 44)
      ..cubicTo(x + 38, 44, x + 32, -4, x + 54, -4)
      ..close();
    final p = Path.combine(PathOperation.difference, bar, notch);
    canvas.drawShadow(p, const Color(0x661E40AF), 14, false);
    canvas.drawPath(p, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_NotchPainter o) => o.x != x;
}

// Doctor photo with a neutral placeholder until he uploads his own.
class DoctorPhoto extends StatelessWidget {
  final String url;
  final double? width, height;
  const DoctorPhoto(this.url, {super.key, this.width, this.height});
  Widget placeholder() => Container(
        width: width,
        height: height,
        decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFDCE6FB), Color(0xFFB9C9F2)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
        alignment: Alignment.bottomCenter,
        child: const Icon(Icons.person_rounded, color: Colors.white, size: 120),
      );
  @override
  Widget build(BuildContext context) => url.isEmpty
      ? placeholder()
      : Image.network(url, width: width, height: height, fit: BoxFit.cover, alignment: Alignment.topCenter, errorBuilder: (_, __, ___) => placeholder());
}

// Clinic / doctor profile fields (Arabic and English versions, with fallbacks).
String clinicField(Map c, String ar, String en) {
  final a = txt(c[ar]);
  final e = txt(c[en]);
  if (isAr) return a.isNotEmpty ? a : e;
  return e.isNotEmpty ? e : a;
}

String doctorName(Map c) => clinicField(c, 'doctor_name', 'doctor_name_en').isNotEmpty ? clinicField(c, 'doctor_name', 'doctor_name_en') : clinicField(c, 'name', 'name_en');
String clinicName(Map c) => clinicField(c, 'name', 'name_en');
String clinicAddress(Map c) => clinicField(c, 'address', 'address_en');
String doctorSpecialty(Map c) {
  final s = clinicField(c, 'specialty', 'specialty_en');
  return s.isNotEmpty ? s : L('طبيب أسنان', 'Dentist');
}

const kDayAr = ['الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'];
const kDayEn = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
String dayName(int wd) => isAr ? kDayAr[wd] : kDayEn[wd];

String hm(String t) {
  final p = t.split(':');
  final h = int.tryParse(p[0]) ?? 0;
  final mi = p.length > 1 ? p[1] : '00';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return h12.toString() + ':' + mi + ' ' + (h >= 12 ? L('م', 'PM') : L('ص', 'AM'));
}


// ---------------- helpers ----------------
void toast(BuildContext c, String m) => ScaffoldMessenger.of(c)
    .showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

DateTime dt(dynamic v) => DateTime.parse(v.toString()).toLocal();
String fmtTime(dynamic v) => DateFormat('h:mm a', loc).format(dt(v));
String fmtDay(dynamic v) => DateFormat('EEEE d MMMM', loc).format(dt(v));
String fmtFull(dynamic v) => fmtDay(v) + '  •  ' + fmtTime(v);
String isoDate(DateTime d) => DateFormat('yyyy-MM-dd', 'en').format(d);
String txt(dynamic v) => (v ?? '').toString().trim();

// ---- browser helpers (no extra packages): open links, call, print ----
@JS('eval')
external JSAny? _jsEval(JSString code);

void runJs(String code) {
  _jsEval(code.toJS);
}

void openUrl(String url, {bool sameTab = false}) =>
    runJs("window.open(" + jsonEncode(url) + ",'" + (sameTab ? '_self' : '_blank') + "')");
void callPhone(String p) => openUrl('tel:' + p.replaceAll(' ', ''), sameTab: true);
void openMap(String address) =>
    openUrl('https://www.google.com/maps/search/?api=1&query=' + Uri.encodeComponent(address));
String esc(String x) => x.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
String money(dynamic v) {
  final n = (v is num) ? v : (num.tryParse(txt(v)) ?? 0);
  return NumberFormat('#,##0.##', 'en').format(n) + (isAr ? ' ج' : ' EGP');
}

String gClinicName = '', gClinicAddress = '', gClinicPhone = '', gLastFee = '';

void printPrescription(Map v, String patientName) {
  final items = (v['prescription_items'] is List) ? v['prescription_items'] as List : [];
  final rows = StringBuffer();
  var n = 1;
  for (final m in items) {
    final parts = [txt(m['dose']), txt(m['frequency']), txt(m['duration'])].where((e) => e.isNotEmpty).join(' - ');
    rows.write('<div class="m"><b>' + n.toString() + '. ' + esc(txt(m['medicine'])) + '</b><div>' + esc(parts) + '</div></div>');
    n++;
  }
  final follow = v['follow_up_date'] == null ? '' : '<p>موعد المتابعة: ' + esc(txt(v['follow_up_date'])) + '</p>';
  final diag = txt(v['diagnosis']).isEmpty ? '' : '<p>التشخيص: ' + esc(txt(v['diagnosis'])) + '</p>';
  final html = '<html dir="rtl" lang="ar"><head><meta charset="utf-8"><title>روشتة</title>' +
      '<style>body{font-family:Tahoma,Arial,sans-serif;margin:32px;color:#111}h1{margin:0;color:#0f766e}' +
      '.hd{border-bottom:3px solid #0f766e;padding-bottom:10px;margin-bottom:18px}.m{margin:12px 0;font-size:18px}' +
      '.m div{color:#444;font-size:15px;margin-top:2px}.meta{display:flex;justify-content:space-between;margin:10px 0 18px;font-size:15px}' +
      '.sig{margin-top:60px}</style></head><body>' +
      '<div class="hd"><h1>' + esc(gClinicName) + '</h1><div>' + esc(gClinicAddress) + '  |  ' + esc(gClinicPhone) + '</div></div>' +
      '<div class="meta"><span>المريض: <b>' + esc(patientName) + '</b></span><span>' + esc(fmtDay(v['visit_date'])) + '</span></div>' +
      diag + '<h2>Rx</h2>' + rows.toString() + follow + '<div class="sig">التوقيع: ______________</div></body></html>';
  runJs("var w=window.open('','_blank'); if(w){w.document.write(" + jsonEncode(html) + "); w.document.close(); w.focus(); setTimeout(function(){w.print();},400);}");
}

// Patients sign in with phone + password. Supabase needs an email, so the phone
// becomes a hidden login email. The doctor can still use his real email.
const kEmailDomain = 'gmail.com';

String normPhone(String x) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  var out = '';
  for (final ch in x.trim().split('')) {
    final i = ar.indexOf(ch);
    out += i >= 0 ? i.toString() : ch;
  }
  return out.replaceAll(' ', '');
}

bool isValidPhone(String x) => RegExp(r'^01[0125][0-9]{8}$').hasMatch(normPhone(x));
String phoneToEmail(String x) => 'p' + normPhone(x) + '@' + kEmailDomain;

InputDecoration deco(String label, IconData icon) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: kMuted),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kPrimary, width: 1.6)),
    );

class ClinicApp extends StatelessWidget {
  const ClinicApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(valueListenable: gLang, builder: (context, lang, _) => MaterialApp(
        title: 'العيادة',
        debugShowCheckedModeBanner: false,
        locale: Locale(lang),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
          scaffoldBackgroundColor: Colors.transparent,
          fontFamily: lang == 'ar' ? 'IBMPlexArabic' : 'Jakarta',
          fontFamilyFallback: const ['IBMPlexArabic', 'Jakarta'],
        ),
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final inner = Container(
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFFF7FAFF), Color(0xFFE9F0FD), Color(0xFFF4F7FD)], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
            child: KeyedSubtree(key: ValueKey(lang), child: child ?? const SizedBox.shrink()),
          );
          if (mq.size.width < 700) return inner;
          // Wide screen (computer): show the app inside a phone-sized frame.
          final h = (mq.size.height - 32).clamp(500.0, 900.0).toDouble();
          const w = 420.0;
          return Container(
            color: const Color(0xFFCBD5E1),
            alignment: Alignment.center,
            child: Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 40, offset: Offset(0, 16))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: MediaQuery(data: mq.copyWith(size: Size(w, h)), child: inner),
              ),
            ),
          );
        },
        home: const AuthGate(),
      ));
}

// ---------------- shared widgets ----------------
// Doctor logo: a file named logo.png in the GitHub repo root. Placeholder until it exists.
class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 40});
  @override
  Widget build(BuildContext context) {
    final holder = Container(
      width: size,
      height: size,
      color: kPrimary,
      child: Icon(Icons.medical_services_rounded, color: Colors.white, size: size * 0.55),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.26),
      child: Container(
        width: size,
        height: size,
        color: Colors.white,
        child: Image.network(
          Uri.base.resolve('logo.png').toString(),
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => holder,
        ),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color});
  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(22);
    return Container(
      decoration: BoxDecoration(borderRadius: r, boxShadow: const [BoxShadow(color: Color(0x141E40AF), blurRadius: 16, offset: Offset(0, 6))]),
      child: Material(
        color: color ?? Colors.white,
        shape: RoundedRectangleBorder(borderRadius: r),
        child: InkWell(onTap: onTap, borderRadius: r, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
        child: Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kInk)),
      );
}

class Empty extends StatelessWidget {
  final IconData icon;
  final String text;
  const Empty(this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 48, color: kMuted.withAlpha(120)),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 15)),
          ]),
        ),
      );
}

class Avatar extends StatelessWidget {
  final String name;
  final double size;
  const Avatar(this.name, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) {
    final n = name.trim();
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: kPrimary.withAlpha(30),
      child: Text(n.isEmpty ? '?' : n.substring(0, 1),
          style: TextStyle(color: kPrimary, fontWeight: FontWeight.w800, fontSize: size * 0.4)),
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final names = {'booked': 'محجوز', 'completed': 'تم الكشف', 'cancelled': 'ملغي', 'no_show': 'لم يحضر'};
    final colors = {
      'booked': const Color(0xFF2563EB),
      'completed': const Color(0xFF16A34A),
      'cancelled': const Color(0xFFDC2626),
      'no_show': const Color(0xFFEA580C),
    };
    final c = colors[status] ?? kMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: c.withAlpha(30), borderRadius: BorderRadius.circular(20)),
      child: Text(names[status] ?? status,
          style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

Widget logoutButton(BuildContext context) => IconButton(
      tooltip: 'خروج',
      icon: const Icon(Icons.logout_rounded),
      onPressed: () async {
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('تسجيل الخروج؟'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لا')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('خروج')),
            ],
          ),
        );
        if (ok == true) await sb.auth.signOut();
      },
    );

AppBar pageBar(BuildContext context, String title, {List<Widget> extra = const []}) => AppBar(
      title: Row(mainAxisSize: MainAxisSize.min, children: [
        const LogoMark(size: 32),
        const SizedBox(width: 10),
        Flexible(child: Text(title, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800))),
      ]),
      centerTitle: false,
      backgroundColor: Colors.transparent,
      foregroundColor: kInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      actions: [...extra, const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Center(child: LangToggle())), logoutButton(context), const SizedBox(width: 4)],
    );

// An appointment as a card. Used by both doctor and patient screens.
class ApptTile extends StatelessWidget {
  final Map a;
  final bool showPatient;
  final Widget? actions;
  const ApptTile({super.key, required this.a, this.showPatient = false, this.actions});
  @override
  Widget build(BuildContext context) {
    final p = a['patients'];
    final name = p is Map ? txt(p['full_name']) : '';
    final phone = p is Map ? txt(p['phone']) : '';
    final reason = txt(a['reason']);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: kPrimary.withAlpha(25), borderRadius: BorderRadius.circular(12)),
            child: Text(fmtTime(a['starts_at']),
                style: const TextStyle(color: kPrimaryDark, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (showPatient && name.isNotEmpty)
                Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
              if (showPatient && phone.isNotEmpty)
                Text(phone, style: const TextStyle(color: kMuted)),
              if (!showPatient)
                Text(fmtDay(a['starts_at']),
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
              if (reason.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('السبب: ' + reason, style: const TextStyle(color: kMuted)),
                ),
            ]),
          ),
          if (showPatient && phone.isNotEmpty)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'اتصال',
              icon: const Icon(Icons.call_rounded, color: kPrimary),
              onPressed: () => callPhone(phone),
            ),
          StatusBadge(txt(a['status'])),
        ]),
        if (actions != null) Padding(padding: const EdgeInsets.only(top: 12), child: actions!),
      ]),
    );
  }
}

// One visit with its prescription. showPrivate is true only on the doctor side.
class VisitCard extends StatelessWidget {
  final Map v;
  final bool showPrivate;
  final String patientName;
  final Future<void> Function(bool)? onPaid;
  const VisitCard({super.key, required this.v, this.showPrivate = false, this.patientName = '', this.onPaid});

  Widget row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(color: kInk, fontSize: 15, height: 1.4)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final items = (v['prescription_items'] is List) ? v['prescription_items'] as List : [];
    String priv = '';
    final pn = v['visit_private_notes'];
    if (showPrivate) {
      if (pn is Map) priv = txt(pn['note']);
      if (pn is List && pn.isNotEmpty) priv = txt(pn[0]['note']);
    }
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.event_note_rounded, color: kPrimary, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(fmtFull(v['visit_date']),
                style: const TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 15)),
          ),
        ]),
        const Divider(height: 24, color: kLine),
        if (txt(v['complaint']).isNotEmpty) row('الشكوى', txt(v['complaint'])),
        if (txt(v['diagnosis']).isNotEmpty) row('التشخيص', txt(v['diagnosis'])),
        if (txt(v['notes']).isNotEmpty) row('ملاحظات الدكتور', txt(v['notes'])),
        if (items.isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFEFF4FF), borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.medication_rounded, color: kPrimary, size: 20),
                SizedBox(width: 6),
                Text('الروشتة', style: TextStyle(fontWeight: FontWeight.w800, color: kPrimaryDark)),
              ]),
              const SizedBox(height: 8),
              for (final m in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(txt(m['medicine']), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                    Builder(builder: (_) {
                      final parts = [txt(m['dose']), txt(m['frequency']), txt(m['duration'])]
                          .where((e) => e.isNotEmpty)
                          .toList();
                      if (parts.isEmpty) return const SizedBox.shrink();
                      return Text(parts.join('  •  '), style: const TextStyle(color: kMuted));
                    }),
                  ]),
                ),
            ]),
          ),
          const SizedBox(height: 8),
        ],
        Builder(builder: (_) {
          final fee = (v['fee'] is num) ? (v['fee'] as num).toDouble() : 0.0;
          final paid = v['paid'] == true;
          if (fee <= 0) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Icon(Icons.payments_outlined, size: 18, color: kMuted),
              const SizedBox(width: 6),
              Text('الكشف: ' + money(fee), style: const TextStyle(color: kInk, fontWeight: FontWeight.w700)),
              const SizedBox(width: 10),
              if (onPaid != null)
                ActionChip(
                  label: Text(paid ? 'مدفوع ✓' : 'لم يُدفع، اضغط للتحصيل'),
                  onPressed: () => onPaid!(!paid),
                )
              else
                Text(paid ? 'مدفوع' : 'لم يُدفع', style: TextStyle(color: paid ? const Color(0xFF16A34A) : const Color(0xFFDC2626))),
            ]),
          );
        }),
        if (v['follow_up_date'] != null)
          Row(children: [
            const Icon(Icons.update_rounded, size: 18, color: kMuted),
            const SizedBox(width: 6),
            Text('المتابعة: ' + txt(v['follow_up_date']), style: const TextStyle(color: kInk)),
          ]),
        if (items.isNotEmpty)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => printPrescription(v, patientName),
              icon: const Icon(Icons.print_rounded),
              label: const Text('طباعة الروشتة'),
            ),
          ),
        if (priv.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 10),
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFFFFBEB), borderRadius: BorderRadius.circular(10)),
            child: Text('ملاحظة خاصة (مش بتظهر للمريض): ' + priv,
                style: const TextStyle(color: kAmber, fontSize: 13)),
          ),
      ]),
    );
  }
}

// ---------------- auth ----------------
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
        stream: sb.auth.onAuthStateChange,
        builder: (_, __) =>
            sb.auth.currentSession == null ? const AuthPage() : const RoleRouter(),
      );
}

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool signup = false, busy = false, hide = true;
  final idCtl = TextEditingController(),
      pass = TextEditingController(),
      name = TextEditingController(),
      phone = TextEditingController();

  Future<void> submit() async {
    if (pass.text.length < 6) {
      toast(context, 'الباسورد 6 حروف أو أرقام على الأقل');
      return;
    }
    setState(() => busy = true);
    try {
      if (signup) {
        if (name.text.trim().length < 3) {
          toast(context, 'اكتب اسمك بالكامل');
          return;
        }
        if (!isValidPhone(phone.text)) {
          toast(context, 'رقم الموبايل لازم 11 رقم ويبدأ بـ 01');
          return;
        }
        final ph = normPhone(phone.text);
        await sb.auth.signUp(
          email: phoneToEmail(ph),
          password: pass.text,
          data: {'full_name': name.text.trim(), 'phone': ph},
        );
        if (sb.auth.currentSession == null && mounted) {
          toast(context, 'الحساب اتعمل، سجل دخول');
        }
      } else {
        final id = idCtl.text.trim();
        String email;
        if (id.contains('@')) {
          email = id; // doctor / admin account
        } else if (isValidPhone(id)) {
          email = phoneToEmail(id);
        } else {
          toast(context, 'رقم الموبايل لازم 11 رقم ويبدأ بـ 01');
          return;
        }
        await sb.auth.signInWithPassword(email: email, password: pass.text);
      }
    } on AuthException catch (err) {
      final m = err.message.toLowerCase();
      if (mounted) {
        if (m.contains('already')) {
          toast(context, 'الرقم ده مسجل قبل كده، سجل دخول');
        } else if (m.contains('invalid login')) {
          toast(context, 'الرقم أو الباسورد غلط');
        } else {
          toast(context, err.message);
        }
      }
    } catch (err) {
      if (mounted) toast(context, 'حصل خطأ: ' + err.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(children: [
                const LogoMark(size: 96),
                const SizedBox(height: 16),
                const Text('د/ محمد العزب',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: kInk)),
                const SizedBox(height: 4),
                const Text('احجز كشفك وتابع سجلك الطبي', style: TextStyle(color: kMuted)),
                const SizedBox(height: 24),
                Panel(
                  padding: const EdgeInsets.all(20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(signup ? 'حساب جديد' : 'تسجيل الدخول',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    if (signup) ...[
                      TextField(controller: name, textInputAction: TextInputAction.next, decoration: deco('الاسم بالكامل', Icons.person_outline)),
                      const SizedBox(height: 12),
                      TextField(
                        controller: phone,
                        keyboardType: TextInputType.phone,
                        maxLength: 11,
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]'))],
                        decoration: deco('رقم الموبايل (11 رقم)', Icons.phone_outlined).copyWith(counterText: ''),
                      ),
                    ] else
                      TextField(
                        controller: idCtl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: deco('رقم الموبايل', Icons.phone_outlined),
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: pass,
                      obscureText: hide,
                      onSubmitted: (_) => submit(),
                      decoration: deco('الباسورد', Icons.lock_outline).copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(hide ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                          onPressed: () => setState(() => hide = !hide),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          backgroundColor: kPrimary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      onPressed: busy ? null : submit,
                      child: busy
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                          : Text(signup ? 'إنشاء الحساب' : 'دخول', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() => signup = !signup),
                  child: Text(signup ? 'عندي حساب، تسجيل دخول' : 'مريض جديد؟ سجل هنا'),
                ),
              ]),
            ),
          ),
        ),
      );
}

// ---------------- doctor or patient ----------------
class RoleRouter extends StatelessWidget {
  const RoleRouter({super.key});

  Future<Map<String, dynamic>> load() async {
    final clinic = await sb.from('clinics').select().limit(1).maybeSingle();
    if (clinic == null) throw 'مفيش عيادة متسجلة. شغل ملف setup الخاص بالعيادة في Supabase.';
    gClinicName = txt(clinic['name']);
    gClinicAddress = txt(clinic['address']);
    gClinicPhone = txt(clinic['phone']);
    final me = sb.auth.currentUser!.id;
    final member = await sb.from('clinic_members').select().eq('clinic_id', clinic['id']).eq('user_id', me).maybeSingle();
    final doc = await sb.from('clinic_members').select().eq('clinic_id', clinic['id']).eq('role', 'doctor').limit(1).maybeSingle();
    return {'clinic': clinic, 'member': member, 'doctor': doc};
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: load(),
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (s.hasError) {
            return Scaffold(
              appBar: pageBar(context, 'العيادة'),
              body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(s.error.toString(), textAlign: TextAlign.center))),
            );
          }
          final d = s.data!;
          if (d['member'] != null) return DoctorShell(clinic: d['clinic']);
          return PatientShell(clinic: d['clinic'], doctor: d['doctor']);
        },
      );
}

// =================== DOCTOR ===================
class DoctorShell extends StatefulWidget {
  final Map clinic;
  const DoctorShell({super.key, required this.clinic});
  @override
  State<DoctorShell> createState() => _DoctorShellState();
}

class _DoctorShellState extends State<DoctorShell> {
  int i = 0;
  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      DoctorToday(clinic: widget.clinic),
      const DoctorAppointments(),
      PatientsTab(clinicId: widget.clinic['id'].toString()),
      const FollowUps(),
    ];
    return Scaffold(
      body: pages[i],
      bottomNavigationBar: NotchNav(
        index: i,
        onTap: (v) => setState(() => i = v),
        items: const [
          NavItem(Icons.dashboard_rounded, 'النهاردة'),
          NavItem(Icons.calendar_month_rounded, 'المواعيد'),
          NavItem(Icons.groups_rounded, 'المرضى'),
          NavItem(Icons.update_rounded, 'متابعات'),
        ],
      ),
    );
  }
}

List<Widget> doctorApptButtons(BuildContext context, Map a, VoidCallback refresh) => [
      OutlinedButton.icon(
        icon: const Icon(Icons.edit_calendar_rounded),
        label: const Text('تغيير الميعاد'),
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (ctx) => BookPage(
                clinicId: a['clinic_id'].toString(),
                doctorId: a['doctor_id'].toString(),
                rescheduleId: a['id'].toString(),
                asDoctor: true,
                onBooked: () => Navigator.pop(ctx),
              )));
          refresh();
        },
      ),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFDC2626)),
        icon: const Icon(Icons.event_busy_rounded),
        label: const Text('إلغاء الحجز'),
        onPressed: () async {
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('إلغاء الحجز؟'),
              content: const Text('الميعاد هيتلغي وهيفضى لمريض تاني.'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لا')),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('أيوه، إلغاء')),
              ],
            ),
          );
          if (ok == true) {
            try {
              await sb.from('appointments').update({'status': 'cancelled'}).eq('id', a['id']);
            } catch (e) {
              if (context.mounted) toast(context, 'مقدرتش ألغي الحجز');
            }
            refresh();
          }
        },
      ),
    ];

Future<void> openPatient(BuildContext context, String clinicId, dynamic patientId) async {
  try {
    final p = await sb.from('patients').select().eq('id', patientId).single();
    if (!context.mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => PatientDetail(p: p, clinicId: clinicId)));
  } catch (e) {
    if (context.mounted) toast(context, 'مقدرتش أفتح ملف المريض');
  }
}

Widget todayActions(BuildContext context, Map clinic, Map a, VoidCallback reload) =>
    Wrap(spacing: 8, runSpacing: 8, children: [
      FilledButton.icon(
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text('ابدأ الكشف'),
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => AddVisit(
                clinicId: clinic['id'].toString(),
                patientId: a['patients']['id'].toString(),
                patientName: txt(a['patients']['full_name']),
                appointmentId: a['id'].toString(),
              )));
          reload();
        },
      ),
      OutlinedButton.icon(
        icon: const Icon(Icons.person_off_outlined),
        label: const Text('لم يحضر'),
        onPressed: () async {
          await sb.from('appointments').update({'status': 'no_show'}).eq('id', a['id']);
          reload();
        },
      ),
      ...doctorApptButtons(context, a, reload),
    ]);

Future<List<dynamic>> loadTodayAppts() async {
  final n = DateTime.now();
  final start = DateTime(n.year, n.month, n.day);
  final end = DateTime(n.year, n.month, n.day + 1);
  final r = await sb
      .from('appointments')
      .select('*, patients(id, full_name, phone)')
      .gte('starts_at', start.toUtc().toIso8601String())
      .lt('starts_at', end.toUtc().toIso8601String())
      .order('starts_at');
  return List<dynamic>.from(r);
}

// Details page for a dashboard card: today's appointments, optionally filtered by status.
class TodayApptsPage extends StatefulWidget {
  final Map clinic;
  final String title;
  final String? status;
  const TodayApptsPage({super.key, required this.clinic, required this.title, this.status});
  @override
  State<TodayApptsPage> createState() => _TodayApptsPageState();
}

class _TodayApptsPageState extends State<TodayApptsPage> {
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = loadTodayAppts();
  }

  void reload() => setState(() => f = loadTodayAppts());

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w800)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
        body: FutureBuilder<List<dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            var list = s.data!.where((a) => a['status'] != 'cancelled').toList();
            if (widget.status != null) list = list.where((a) => a['status'] == widget.status).toList();
            if (list.isEmpty) return const Empty(Icons.event_busy_outlined, 'مفيش حاجة هنا');
            return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
              for (final a in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => openPatient(context, widget.clinic['id'].toString(), a['patients']['id']),
                    child: ApptTile(a: a, showPatient: true, actions: a['status'] == 'booked' ? todayActions(context, widget.clinic, a, reload) : null),
                  ),
                ),
            ]);
          },
        ),
      );
}

// Details page for the month cards: the visits of this month (all / paid / unpaid).
class MonthVisitsPage extends StatefulWidget {
  final Map clinic;
  final String title;
  final String mode; // all, paid, unpaid
  const MonthVisitsPage({super.key, required this.clinic, required this.title, required this.mode});
  @override
  State<MonthVisitsPage> createState() => _MonthVisitsPageState();
}

class _MonthVisitsPageState extends State<MonthVisitsPage> {
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async {
    final n = DateTime.now();
    final monthStart = DateTime(n.year, n.month, 1);
    final r = await sb
        .from('visits')
        .select('*, prescription_items(*), visit_private_notes(note), patients(id, full_name, phone)')
        .gte('visit_date', monthStart.toUtc().toIso8601String())
        .order('visit_date', ascending: false);
    return List<dynamic>.from(r);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w800)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
        body: FutureBuilder<List<dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            var list = s.data!;
            if (widget.mode == 'paid') list = list.where((v) => v['paid'] == true).toList();
            if (widget.mode == 'unpaid') list = list.where((v) => v['paid'] != true).toList();
            if (list.isEmpty) return const Empty(Icons.receipt_long_outlined, 'مفيش زيارات هنا');
            double total = 0;
            for (final v in list) {
              total += (v['fee'] is num) ? (v['fee'] as num).toDouble() : 0.0;
            }
            return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
              Panel(
                color: kPrimary.withAlpha(20),
                child: Row(children: [
                  Text(L('${list.length} زيارة', '${list.length} visits'), style: const TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                  const Spacer(),
                  Text('الإجمالي: ' + money(total), style: const TextStyle(fontWeight: FontWeight.w900, color: kPrimaryDark)),
                ]),
              ),
              const SizedBox(height: 10),
              for (final v in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (v['patients'] is Map)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
                        child: InkWell(
                          onTap: () => openPatient(context, widget.clinic['id'].toString(), v['patients']['id']),
                          child: Row(children: [
                            Avatar(txt(v['patients']['full_name']), size: 30),
                            const SizedBox(width: 8),
                            Text(txt(v['patients']['full_name']), style: const TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                            const Icon(Icons.chevron_left_rounded, color: kMuted),
                          ]),
                        ),
                      ),
                    VisitCard(
                      v: v,
                      showPrivate: true,
                      patientName: v['patients'] is Map ? txt(v['patients']['full_name']) : '',
                      onPaid: (val) async {
                        await sb.from('visits').update({'paid': val}).eq('id', v['id']);
                        setState(() => f = load());
                      },
                    ),
                  ]),
                ),
            ]);
          },
        ),
      );
}

class DoctorToday extends StatefulWidget {
  final Map clinic;
  const DoctorToday({super.key, required this.clinic});
  @override
  State<DoctorToday> createState() => _DoctorTodayState();
}

class _DoctorTodayState extends State<DoctorToday> {
  late Future<Map<String, dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<Map<String, dynamic>> load() async {
    final n = DateTime.now();
    final appts = await loadTodayAppts();
    final pats = await sb.from('patients').select('id');
    final monthStart = DateTime(n.year, n.month, 1);
    final vis = await sb.from('visits').select('fee, paid').gte('visit_date', monthStart.toUtc().toIso8601String());
    double collected = 0, unpaid = 0;
    for (final x in vis) {
      final fee = (x['fee'] is num) ? (x['fee'] as num).toDouble() : 0.0;
      if (x['paid'] == true) {
        collected += fee;
      } else {
        unpaid += fee;
      }
    }
    return {
      'appts': appts,
      'patients': (pats as List).length,
      'monthVisits': (vis as List).length,
      'collected': collected,
      'unpaid': unpaid,
    };
  }

  void reload() => setState(() => f = load());

  Future<void> go(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    reload();
  }

  Widget tile(String label, String value, IconData icon, Color color, VoidCallback onTap) => Expanded(
        child: Panel(
          onTap: onTap,
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withAlpha(28), borderRadius: BorderRadius.circular(12)),
                child: Icon(icon, color: color, size: 22),
              ),
              const Spacer(),
              const Icon(Icons.chevron_left_rounded, color: kMuted, size: 22),
            ]),
            const SizedBox(height: 12),
            FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: color))),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: kMuted, fontSize: 13, fontWeight: FontWeight.w600)),
          ]),
        ),
      );

  Widget pair(Widget a, Widget b) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(width: 10), b])),
      );

  Widget headerCard(List<dynamic> live, int waiting, int done) {
    Map? next;
    for (final a in live) {
      if (a['status'] == 'booked') {
        next = a;
        break;
      }
    }
    final clinicId = widget.clinic['id'].toString();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.topRight, end: Alignment.bottomLeft),
        boxShadow: const [BoxShadow(color: Color(0x331E40AF), blurRadius: 18, offset: Offset(0, 8))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(DateFormat('EEEE d MMMM', loc).format(DateTime.now()), style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 14)),
        const SizedBox(height: 6),
        Text(live.isEmpty ? 'مفيش حجوزات النهاردة' : L('عندك ${live.length} حجز النهاردة', 'You have ${live.length} appointments today'), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        Text(L('مستني $waiting  •  تم $done', 'Waiting $waiting  •  Done $done'), style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 14)),
        if (next != null) ...[
          const SizedBox(height: 14),
          Material(
            color: Colors.white.withAlpha(36),
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => openPatient(context, clinicId, next!['patients']['id']),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  const Icon(Icons.schedule_rounded, color: kCoral),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('الجاي: ' + fmtTime(next['starts_at']) + '  •  ' + txt(next['patients']['full_name']),
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  ),
                  const Icon(Icons.chevron_left_rounded, color: Colors.white),
                ]),
              ),
            ),
          ),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
         HomeTopBar(icon: Icons.settings_rounded, tooltip: 'الإعدادات', onTap: () => go(DoctorSettingsPage(clinic: widget.clinic))),
         Expanded(child: FutureBuilder<Map<String, dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            final all = s.data!['appts'] as List<dynamic>;
            final live = all.where((a) => a['status'] != 'cancelled').toList();
            final waiting = live.where((a) => a['status'] == 'booked').length;
            final done = live.where((a) => a['status'] == 'completed').length;
            final clinicId = widget.clinic['id'].toString();
            return RefreshIndicator(
              onRefresh: () async => reload(),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
                mat.Text(L('أهلاً يا دكتور 👋', 'Hello, Doctor 👋'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(height: 12),
                headerCard(live, waiting, done),
                const SectionTitle('النهاردة'),
                pair(
                  tile('حجوزات النهاردة', live.length.toString(), Icons.event_available_rounded, kPrimary,
                      () => go(TodayApptsPage(clinic: widget.clinic, title: 'حجوزات النهاردة'))),
                  tile('مستني', waiting.toString(), Icons.hourglass_bottom_rounded, const Color(0xFF2563EB),
                      () => go(TodayApptsPage(clinic: widget.clinic, title: 'مستني الكشف', status: 'booked'))),
                ),
                pair(
                  tile('تم الكشف', done.toString(), Icons.check_circle_rounded, const Color(0xFF16A34A),
                      () => go(TodayApptsPage(clinic: widget.clinic, title: 'تم الكشف', status: 'completed'))),
                  tile('كل المرضى', s.data!['patients'].toString(), Icons.groups_rounded, kAmber,
                      () => go(Scaffold(body: PatientsTab(clinicId: clinicId)))),
                ),
                const SectionTitle('الشهر ده'),
                pair(
                  tile('زيارات', s.data!['monthVisits'].toString(), Icons.medical_services_outlined, kPrimary,
                      () => go(MonthVisitsPage(clinic: widget.clinic, title: 'زيارات الشهر', mode: 'all'))),
                  tile('متابعات', 'عرض', Icons.update_rounded, kCoral, () => go(const FollowUps())),
                ),
                pair(
                  tile('محصّل', money(s.data!['collected']), Icons.payments_rounded, const Color(0xFF16A34A),
                      () => go(MonthVisitsPage(clinic: widget.clinic, title: 'المحصّل', mode: 'paid'))),
                  tile('لم يُحصّل', money(s.data!['unpaid']), Icons.pending_actions_rounded, const Color(0xFFDC2626),
                      () => go(MonthVisitsPage(clinic: widget.clinic, title: 'لم يُحصّل', mode: 'unpaid'))),
                ),
                const SectionTitle('مواعيد النهاردة'),
                if (live.isEmpty) const Empty(Icons.free_breakfast_outlined, 'مفيش حجوزات النهاردة'),
                for (final a in live)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => openPatient(context, clinicId, a['patients']['id']),
                      child: ApptTile(a: a, showPatient: true, actions: a['status'] == 'booked' ? todayActions(context, widget.clinic, a, reload) : null),
                    ),
                  ),
              ]),
            );
          },
        )),
        ]),
      );
}


class DoctorAppointments extends StatefulWidget {
  const DoctorAppointments({super.key});
  @override
  State<DoctorAppointments> createState() => _DoctorAppointmentsState();
}

class _DoctorAppointmentsState extends State<DoctorAppointments> {
  bool upcoming = true;
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async {
    final now = DateTime.now().toUtc().toIso8601String();
    if (upcoming) {
      final r = await sb.from('appointments').select('*, patients(id, full_name, phone)')
          .gte('starts_at', now).neq('status', 'cancelled').order('starts_at').limit(100);
      return List<dynamic>.from(r);
    }
    final r = await sb.from('appointments').select('*, patients(id, full_name, phone)')
        .lt('starts_at', now).order('starts_at', ascending: false).limit(100);
    return List<dynamic>.from(r);
  }

  void setMode(bool up) => setState(() {
        upcoming = up;
        f = load();
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'المواعيد'),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(children: [
              ChoiceChip(label: const Text('القادمة'), selected: upcoming, onSelected: (_) => setMode(true)),
              const SizedBox(width: 8),
              ChoiceChip(label: const Text('السابقة'), selected: !upcoming, onSelected: (_) => setMode(false)),
            ]),
          ),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: f,
              builder: (c, s) {
                if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
                final list = s.data!;
                if (list.isEmpty) return const Empty(Icons.event_busy_outlined, 'مفيش مواعيد');
                final kids = <Widget>[];
                String lastDay = '';
                for (final a in list) {
                  final d = fmtDay(a['starts_at']);
                  if (d != lastDay) {
                    kids.add(SectionTitle(d));
                    lastDay = d;
                  }
                  kids.add(Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ApptTile(
                      a: a,
                      showPatient: true,
                      actions: a['status'] == 'booked'
                          ? Wrap(spacing: 8, runSpacing: 8, children: doctorApptButtons(context, a, () => setState(() => f = load())))
                          : null,
                    ),
                  ));
                }
                return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: kids);
              },
            ),
          ),
        ]),
      );
}

class PatientsTab extends StatefulWidget {
  final String clinicId;
  const PatientsTab({super.key, required this.clinicId});
  @override
  State<PatientsTab> createState() => _PatientsTabState();
}

class _PatientsTabState extends State<PatientsTab> {
  String q = '';
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async {
    final b = sb.from('patients').select();
    if (q.isNotEmpty) {
      final r = await b.or('full_name.ilike.%' + q + '%,phone.ilike.%' + q + '%').order('full_name');
      return List<dynamic>.from(r);
    }
    final r = await b.order('full_name');
    return List<dynamic>.from(r);
  }

  Future<void> addPatient() async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مريض جديد'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: deco('الاسم', Icons.person_outline)),
          const SizedBox(height: 12),
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            maxLength: 11,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]'))],
            decoration: deco('رقم الموبايل (11 رقم)', Icons.phone_outlined).copyWith(counterText: ''),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      if (!isValidPhone(phone.text)) {
        if (mounted) toast(context, 'رقم الموبايل لازم 11 رقم ويبدأ بـ 01');
        return;
      }
      await sb.from('patients').insert({
        'clinic_id': widget.clinicId,
        'full_name': name.text.trim(),
        'phone': normPhone(phone.text),
      });
      setState(() => f = load());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'المرضى'),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: addPatient,
          icon: const Icon(Icons.person_add_alt_1_rounded),
          label: const Text('مريض جديد'),
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: deco('ابحث بالاسم أو الرقم', Icons.search_rounded),
              onChanged: (v) {
                q = v.trim().replaceAll(',', ' ');
                setState(() => f = load());
              },
            ),
          ),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: f,
              builder: (c, s) {
                if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
                if (s.data!.isEmpty) return const Empty(Icons.groups_outlined, 'مفيش مرضى لسه');
                return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 90), children: [
                  for (final p in s.data!)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Panel(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PatientDetail(p: p, clinicId: widget.clinicId))),
                        child: Row(children: [
                          Avatar(txt(p['full_name'])),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(txt(p['full_name']), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
                              Text(txt(p['phone']), style: const TextStyle(color: kMuted)),
                            ]),
                          ),
                          const Icon(Icons.chevron_left_rounded, color: kMuted),
                        ]),
                      ),
                    ),
                ]);
              },
            ),
          ),
        ]),
      );
}

class PatientDetail extends StatefulWidget {
  final Map p;
  final String clinicId;
  const PatientDetail({super.key, required this.p, required this.clinicId});
  @override
  State<PatientDetail> createState() => _PatientDetailState();
}

class _PatientDetailState extends State<PatientDetail> {
  late Future<List<dynamic>> f;
  late Map p;
  @override
  void initState() {
    super.initState();
    p = widget.p;
    f = load();
  }

  Future<List<dynamic>> load() async {
    final r = await sb
        .from('visits')
        .select('*, prescription_items(*), visit_private_notes(note)')
        .eq('patient_id', p['id'])
        .order('visit_date', ascending: false);
    return List<dynamic>.from(r);
  }

  Future<void> deletePatient() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف المريض؟'),
        content: Text('هيتحذف ' + txt(p['full_name']) + ' مع كل مواعيده وزياراته وروشتاته نهائيا، ومينفعش ترجعهم.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لا')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('احذف نهائيا'),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await sb.from('patients').delete().eq('id', p['id']);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) toast(context, 'مقدرتش أحذف المريض');
      }
    }
  }

  Future<void> editMedical() async {
    final al = TextEditingController(text: txt(p['allergies']));
    final ch = TextEditingController(text: txt(p['chronic_conditions']));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('معلومات طبية'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: al, decoration: deco('الحساسية', Icons.warning_amber_rounded)),
          const SizedBox(height: 12),
          TextField(controller: ch, decoration: deco('أمراض مزمنة', Icons.monitor_heart_outlined)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
        ],
      ),
    );
    if (ok == true) {
      await sb.from('patients').update({'allergies': al.text.trim(), 'chronic_conditions': ch.text.trim()}).eq('id', p['id']);
      setState(() {
        p = {...p, 'allergies': al.text.trim(), 'chronic_conditions': ch.text.trim()};
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(txt(p['full_name']), style: const TextStyle(fontWeight: FontWeight.w800)),
          backgroundColor: Colors.transparent,
          foregroundColor: kInk,
          elevation: 0,
          scrolledUnderElevation: 0,
          actions: [
            IconButton(
              tooltip: 'حذف المريض',
              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFDC2626)),
              onPressed: deletePatient,
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.add_rounded),
          label: const Text('كشف جديد'),
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => AddVisit(
                  clinicId: widget.clinicId,
                  patientId: p['id'].toString(),
                  patientName: txt(p['full_name']),
                )));
            setState(() => f = load());
          },
        ),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 100), children: [
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Avatar(txt(p['full_name']), size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(txt(p['full_name']), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: kInk)),
                    Text(txt(p['phone']), style: const TextStyle(color: kMuted)),
                  ]),
                ),
                if (txt(p['phone']).isNotEmpty)
                  IconButton(onPressed: () => callPhone(txt(p['phone'])), icon: const Icon(Icons.call_rounded, color: kPrimary), tooltip: 'اتصال'),
                IconButton(onPressed: editMedical, icon: const Icon(Icons.edit_outlined), tooltip: 'تعديل المعلومات الطبية'),
              ]),
              const Divider(height: 24, color: kLine),
              Text('الحساسية: ' + (txt(p['allergies']).isEmpty ? 'لا يوجد' : txt(p['allergies']))),
              const SizedBox(height: 4),
              Text('أمراض مزمنة: ' + (txt(p['chronic_conditions']).isEmpty ? 'لا يوجد' : txt(p['chronic_conditions']))),
            ]),
          ),
          DoctorRemindersList(key: ValueKey(f), patientId: p['id'].toString()),
          const SectionTitle('سجل الزيارات'),
          FutureBuilder<List<dynamic>>(
            future: f,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
              if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
              if (s.data!.isEmpty) return const Empty(Icons.history_rounded, 'مفيش زيارات متسجلة');
              return Column(children: [
                for (final v in s.data!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: VisitCard(
                      v: v,
                      showPrivate: true,
                      patientName: txt(p['full_name']),
                      onPaid: (val) async {
                        await sb.from('visits').update({'paid': val}).eq('id', v['id']);
                        setState(() => f = load());
                      },
                    ),
                  ),
              ]);
            },
          ),
        ]),
      );
}

class _Med {
  final medicine = TextEditingController(),
      dose = TextEditingController(),
      freq = TextEditingController(),
      duration = TextEditingController();
  List<String> times = [];
}

class AddVisit extends StatefulWidget {
  final String clinicId, patientId, patientName;
  final String? appointmentId;
  const AddVisit({super.key, required this.clinicId, required this.patientId, required this.patientName, this.appointmentId});
  @override
  State<AddVisit> createState() => _AddVisitState();
}

class _AddVisitState extends State<AddVisit> {
  final complaint = TextEditingController(),
      diagnosis = TextEditingController(),
      notes = TextEditingController(),
      priv = TextEditingController(),
      fee = TextEditingController(text: gLastFee);
  DateTime? followUp;
  final meds = <_Med>[_Med()];
  bool busy = false, paid = true;

  Future<void> save() async {
    setState(() => busy = true);
    try {
      final me = sb.auth.currentUser!.id;
      final v = await sb.from('visits').insert({
        'clinic_id': widget.clinicId,
        'patient_id': widget.patientId,
        'doctor_id': me,
        'appointment_id': widget.appointmentId,
        'complaint': complaint.text.trim(),
        'diagnosis': diagnosis.text.trim(),
        'notes': notes.text.trim(),
        'follow_up_date': followUp == null ? null : isoDate(followUp!),
        'fee': double.tryParse(fee.text.trim().replaceAll(',', '.')) ?? 0,
        'paid': paid,
      }).select('id').single();
      gLastFee = fee.text.trim();
      if (priv.text.trim().isNotEmpty) {
        await sb.from('visit_private_notes').insert({'visit_id': v['id'], 'clinic_id': widget.clinicId, 'note': priv.text.trim()});
      }
      final items = [
        for (final m in meds)
          if (m.medicine.text.trim().isNotEmpty)
            {
              'visit_id': v['id'],
              'clinic_id': widget.clinicId,
              'medicine': m.medicine.text.trim(),
              'dose': m.dose.text.trim(),
              'frequency': m.freq.text.trim(),
              'duration': m.duration.text.trim(),
            }
      ];
      if (items.isNotEmpty) await sb.from('prescription_items').insert(items);
      var reminderError = '';
      try {
        final today = DateTime.now();
        final rem = [
          for (final m in meds)
            if (m.medicine.text.trim().isNotEmpty && m.times.isNotEmpty)
              {
                'clinic_id': widget.clinicId,
                'patient_id': widget.patientId,
                'user_id': null,
                'medicine': m.medicine.text.trim(),
                'dose': m.dose.text.trim().isEmpty ? null : m.dose.text.trim(),
                'times': m.times,
                'end_date': isoDate(DateTime(today.year, today.month, today.day + guessDays(m.duration.text) - 1)),
              }
        ];
        if (rem.isNotEmpty) await sb.from('med_reminders').insert(rem);
      } catch (e) {
        reminderError = e.toString();
      }
      if (reminderError.isNotEmpty && mounted) toast(context, 'اتحفظ الكشف لكن التذكيرات مااتسجلتش: ' + reminderError);
      if (widget.appointmentId != null) {
        await sb.from('appointments').update({'status': 'completed'}).eq('id', widget.appointmentId!);
      }
      if (mounted) {
        toast(context, 'تم حفظ الكشف ✅');
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, 'حصل خطأ: ' + e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(TextEditingController c, String l, IconData icon, {int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(controller: c, minLines: lines, maxLines: lines + 2, decoration: deco(l, icon)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text('كشف: ' + widget.patientName, style: const TextStyle(fontWeight: FontWeight.w800)),
          backgroundColor: Colors.transparent,
          foregroundColor: kInk,
          elevation: 0,
          scrolledUnderElevation: 0,
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: kPrimary),
              onPressed: busy ? null : save,
              icon: const Icon(Icons.check_rounded),
              label: const Text('حفظ الكشف', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          const SectionTitle('التفاصيل'),
          Panel(
            child: Column(children: [
              field(complaint, 'الشكوى', Icons.sick_outlined, lines: 2),
              field(diagnosis, 'التشخيص', Icons.fact_check_outlined, lines: 2),
              field(notes, 'ملاحظات (المريض يشوفها)', Icons.notes_rounded, lines: 2),
              field(priv, 'ملاحظة خاصة بيك (المريض مش بيشوفها)', Icons.lock_outline, lines: 1),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                icon: const Icon(Icons.event_repeat_rounded),
                label: Text(followUp == null ? 'ميعاد المتابعة (اختياري)' : 'المتابعة: ' + isoDate(followUp!)),
                onPressed: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now().add(const Duration(days: 7)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (d != null) setState(() => followUp = d);
                },
              ),
            ]),
          ),
          const SectionTitle('الحساب'),
          Panel(
            child: Column(children: [
              TextField(controller: fee, keyboardType: TextInputType.number, decoration: deco('سعر الكشف (جنيه)', Icons.payments_outlined)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('تم الدفع'),
                value: paid,
                onChanged: (b) => setState(() => paid = b),
              ),
            ]),
          ),
          const SectionTitle('الروشتة'),
          for (int k = 0; k < meds.length; k++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                child: Column(children: [
                  Row(children: [
                    Expanded(child: TextField(controller: meds[k].medicine, decoration: deco('اسم الدواء', Icons.medication_outlined))),
                    if (meds.length > 1)
                      IconButton(onPressed: () => setState(() => meds.removeAt(k)), icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626))),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: TextField(controller: meds[k].dose, decoration: deco('الجرعة', Icons.opacity_outlined))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: meds[k].freq, decoration: deco('التكرار', Icons.repeat_rounded))),
                  ]),
                  const SizedBox(height: 10),
                  TextField(controller: meds[k].duration, decoration: deco('المدة', Icons.timelapse_rounded)),
                  const SizedBox(height: 12),
                  DoseTimes(meds[k], key: ObjectKey(meds[k])),
                ]),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => setState(() => meds.add(_Med())),
            icon: const Icon(Icons.add_rounded),
            label: const Text('إضافة دواء'),
          ),
        ]),
      );
}

// =================== PATIENT ===================
class PatientShell extends StatefulWidget {
  final Map clinic;
  final Map? doctor;
  const PatientShell({super.key, required this.clinic, required this.doctor});
  @override
  State<PatientShell> createState() => _PatientShellState();
}

class _PatientShellState extends State<PatientShell> {
  int i = 0;
  late Future<dynamic> reg;
  @override
  void initState() {
    super.initState();
    final m = sb.auth.currentUser!.userMetadata ?? {};
    reg = sb.rpc('register_as_patient', params: {
      'p_clinic': widget.clinic['id'],
      'p_name': m['full_name'] ?? '',
      'p_phone': m['phone'] ?? '',
    });
    reg.then((_) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) maybeAskPush(context);
      });
    }).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
        future: reg,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (s.hasError) {
            return Scaffold(appBar: pageBar(context, 'العيادة'), body: Empty(Icons.error_outline, s.error.toString()));
          }
          final pages = <Widget>[
            PatientHome(clinic: widget.clinic, goBook: () => setState(() => i = 1), goAppts: () => setState(() => i = 2), goVisits: () => setState(() => i = 3)),
            DoctorProfilePage(clinic: widget.clinic, doctor: widget.doctor, onBooked: () => setState(() => i = 2)),
            const MyAppointments(),
            const MyVisits(),
          ];
          return Scaffold(
            body: pages[i],
            bottomNavigationBar: NotchNav(
              index: i,
              onTap: (v) => setState(() => i = v),
              items: const [
                NavItem(Icons.home_rounded, 'الرئيسية'),
                NavItem(Icons.add_circle_rounded, 'احجز'),
                NavItem(Icons.event_rounded, 'مواعيدي'),
                NavItem(Icons.history_rounded, 'سجلي'),
              ],
            ),
          );
        },
      );
}

Widget apptActions(BuildContext context, Map a, VoidCallback refresh) => Wrap(spacing: 8, runSpacing: 8, children: [
      FilledButton.tonalIcon(
        icon: const Icon(Icons.edit_calendar_rounded),
        label: const Text('تغيير الميعاد'),
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (ctx) => BookPage(
                clinicId: a['clinic_id'].toString(),
                doctorId: a['doctor_id'].toString(),
                rescheduleId: a['id'].toString(),
                onBooked: () => Navigator.pop(ctx),
              )));
          refresh();
        },
      ),
      OutlinedButton.icon(
        icon: const Icon(Icons.close_rounded),
        label: const Text('إلغاء الحجز'),
        onPressed: () async {
          await cancelAppointment(context, a['id'].toString());
          refresh();
        },
      ),
    ]);

Future<void> cancelAppointment(BuildContext context, String id) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('إلغاء الحجز؟'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('لا')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('أيوه، إلغاء')),
      ],
    ),
  );
  if (ok == true) {
    try {
      await sb.rpc('cancel_my_appointment', params: {'p_appt': id});
    } catch (e) {
      if (context.mounted) toast(context, 'مقدرتش ألغي الحجز');
    }
  }
}

class PatientHome extends StatefulWidget {
  final Map clinic;
  final VoidCallback goBook;
  final VoidCallback goAppts;
  final VoidCallback goVisits;
  const PatientHome({super.key, required this.clinic, required this.goBook, required this.goAppts, required this.goVisits});
  @override
  State<PatientHome> createState() => _PatientHomeState();
}

class _PatientHomeState extends State<PatientHome> {
  late Future<Map<String, dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<Map<String, dynamic>> load() async {
    final now = DateTime.now().toUtc().toIso8601String();
    final next = await sb.from('appointments').select().eq('status', 'booked').gte('starts_at', now).order('starts_at').limit(1);
    final last = await sb.from('visits').select('*, prescription_items(*)').order('visit_date', ascending: false).limit(1);
    return {'next': List<dynamic>.from(next), 'last': List<dynamic>.from(last)};
  }

  Widget chip(IconData icon, String label, VoidCallback onTap, {bool primary = false}) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: primary ? kPrimary : Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: const [BoxShadow(color: Color(0x141E40AF), blurRadius: 14, offset: Offset(0, 5))],
            ),
            child: Column(children: [
              Icon(icon, color: primary ? Colors.white : kPrimary, size: 24),
              const SizedBox(height: 6),
              Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: primary ? Colors.white : kInk)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final meta = sb.auth.currentUser?.userMetadata ?? {};
    final name = txt(meta['full_name']);
    final first = name.isEmpty ? '' : name.split(' ').first;
    final c = widget.clinic;
    return Scaffold(
      body: Column(children: [
        HomeTopBar(
          icon: Icons.logout_rounded,
          tooltip: 'خروج',
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text('تسجيل الخروج؟'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('لا')),
                  FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text('خروج')),
                ],
              ),
            );
            if (ok == true) await sb.auth.signOut();
          },
        ),
        Expanded(
          child: FutureBuilder<Map<String, dynamic>>(
            future: f,
            builder: (cx, s) {
              if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
              if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
              final next = s.data!['next'] as List<dynamic>;
              final last = s.data!['last'] as List<dynamic>;
              return RefreshIndicator(
                onRefresh: () async => setState(() => f = load()),
                child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
                  mat.Text(L('أهلاً', 'Hello'), style: const TextStyle(fontSize: 26, color: kInk, fontWeight: FontWeight.w300)),
                  mat.Text(first.isEmpty ? '👋' : first + ' 👋', style: const TextStyle(fontSize: 30, color: kInk, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  Row(children: [
                    chip(Icons.add_rounded, 'احجز ميعاد', widget.goBook, primary: true),
                    const SizedBox(width: 10),
                    chip(Icons.event_rounded, 'مواعيدي', widget.goAppts),
                    const SizedBox(width: 10),
                    chip(Icons.history_rounded, 'زياراتي', widget.goVisits),
                    const SizedBox(width: 10),
                    chip(Icons.alarm_rounded, 'تذكيراتي', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RemindersPage()))),
                  ]),
                  const SectionTitle('ميعادك الجاي'),
                  if (next.isEmpty)
                    Panel(child: Text('مفيش ميعاد محجوز. اضغط احجز ميعاد.', style: const TextStyle(color: kMuted)))
                  else
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.topRight, end: Alignment.bottomLeft),
                        boxShadow: const [BoxShadow(color: Color(0x331E40AF), blurRadius: 18, offset: Offset(0, 8))],
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        mat.Text(fmtDay(next.first['starts_at']), style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 14)),
                        const SizedBox(height: 4),
                        mat.Text(fmtTime(next.first['starts_at']), style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        mat.Text(doctorName(c), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 12),
                        Theme(data: ThemeData.dark(), child: apptActions(context, next.first, () => setState(() => f = load()))),
                      ]),
                    ),
                  const SectionTitle('دكتورك'),
                  Panel(
                    onTap: widget.goBook,
                    child: Row(children: [
                      ClipOval(child: SizedBox(width: 60, height: 60, child: DoctorPhoto(txt(c['photo_url'])))),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          mat.Text(doctorName(c), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: kInk)),
                          mat.Text(doctorSpecialty(c), style: const TextStyle(color: kMuted, fontSize: 13)),
                          mat.Text(clinicName(c), style: const TextStyle(color: kPrimary, fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                      const Icon(Icons.chevron_left_rounded, color: kMuted),
                    ]),
                  ),
                  const SectionTitle('آخر زيارة'),
                  if (last.isEmpty) Panel(child: Text('لسه مفيش زيارات متسجلة.', style: const TextStyle(color: kMuted))) else VisitCard(v: last.first, patientName: name),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class BookPage extends StatefulWidget {
  final String clinicId, doctorId;
  final VoidCallback onBooked;
  final String? rescheduleId;
  final bool asDoctor;
  final bool embedded;
  const BookPage({super.key, required this.clinicId, required this.doctorId, required this.onBooked, this.rescheduleId, this.asDoctor = false, this.embedded = false});
  @override
  State<BookPage> createState() => _BookPageState();
}

class _BookPageState extends State<BookPage> {
  List<DateTime> days = [];
  DateTime? day;
  Future<List<dynamic>>? slots;
  String? slot;
  bool loadingDays = true, busy = false;
  final reason = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadDays();
  }

  Future<List<dynamic>> fetchSlots(DateTime d) async {
    final r = await sb.rpc('available_slots', params: {
      'p_clinic': widget.clinicId,
      'p_doctor': widget.doctorId,
      'p_day': isoDate(d),
    });
    return List<dynamic>.from(r as List);
  }

  Future<void> loadDays() async {
    final s = await sb.from('doctor_schedules').select('weekday').eq('doctor_id', widget.doctorId);
    final wd = <int>{};
    for (final r in s) {
      wd.add((r['weekday'] as num).toInt());
    }
    final now = DateTime.now();
    final list = <DateTime>[];
    for (int k = 0; k < 28; k++) {
      final d = DateTime(now.year, now.month, now.day + k);
      if (wd.contains(d.weekday % 7)) list.add(d);
    }
    if (!mounted) return;
    setState(() {
      days = list;
      loadingDays = false;
      if (list.isNotEmpty) {
        day = list.first;
        slots = fetchSlots(list.first);
      }
    });
  }

  Future<void> book() async {
    if (slot == null) return;
    setState(() => busy = true);
    try {
      if (widget.rescheduleId != null) {
        await sb.rpc(widget.asDoctor ? 'doctor_reschedule_appointment' : 'reschedule_my_appointment', params: {'p_appt': widget.rescheduleId, 'p_start': slot});
      } else {
        await sb.rpc('book_appointment', params: {
          'p_clinic': widget.clinicId,
          'p_doctor': widget.doctorId,
          'p_start': slot,
          'p_reason': reason.text.trim().isEmpty ? null : reason.text.trim(),
        });
      }
      if (mounted) {
        toast(context, widget.rescheduleId != null ? 'تم تغيير الميعاد ✅' : 'تم الحجز ✅');
        widget.onBooked();
      }
    } catch (e) {
      if (mounted) {
        toast(context, 'الميعاد ده اتحجز، اختار غيره');
        setState(() {
          slot = null;
          slots = fetchSlots(day!);
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget dayChip(DateTime d) {
    final sel = day != null && isoDate(d) == isoDate(day!);
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() {
          day = d;
          slot = null;
          slots = fetchSlots(d);
        }),
        child: Container(
          width: 66,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: sel ? kPrimary : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: sel ? kPrimary : kLine),
          ),
          child: Column(children: [
            Text(DateFormat('EEE', loc).format(d), style: TextStyle(color: sel ? Colors.white : kMuted, fontSize: 13)),
            const SizedBox(height: 2),
            Text(DateFormat('d', loc).format(d), style: TextStyle(color: sel ? Colors.white : kInk, fontSize: 20, fontWeight: FontWeight.w900)),
            Text(DateFormat('MMM', loc).format(d), style: TextStyle(color: sel ? Colors.white70 : kMuted, fontSize: 12)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = loadingDays
            ? const Center(child: CircularProgressIndicator())
            : days.isEmpty
                ? const Empty(Icons.event_busy_outlined, 'مفيش مواعيد متاحة حاليا')
                : ListView(shrinkWrap: widget.embedded, physics: widget.embedded ? const NeverScrollableScrollPhysics() : null, padding: EdgeInsets.fromLTRB(widget.embedded ? 0 : 16, 0, widget.embedded ? 0 : 16, 24), children: [
                    const SectionTitle('1. اختار اليوم'),
                    SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (final d in days) dayChip(d)])),
                    const SectionTitle('2. اختار الساعة'),
                    FutureBuilder<List<dynamic>>(
                      future: slots,
                      builder: (c, s) {
                        if (s.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
                        if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
                        final list = s.data!;
                        if (list.isEmpty) return const Empty(Icons.schedule_outlined, 'مفيش مواعيد فاضية في اليوم ده، جرب يوم تاني');
                        return Wrap(spacing: 8, runSpacing: 8, children: [
                          for (final r in list)
                            ChoiceChip(
                              label: Text(fmtTime(r['slot_start'])),
                              selected: slot == r['slot_start'].toString(),
                              onSelected: (_) => setState(() => slot = r['slot_start'].toString()),
                            ),
                        ]);
                      },
                    ),
                    const SectionTitle('3. سبب الزيارة (اختياري)'),
                    TextField(controller: reason, decoration: deco('مثلا: كشف جديد، متابعة', Icons.edit_note_rounded)),
                    const SizedBox(height: 20),
                    if (slot != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Panel(color: const Color(0xFFEFF4FF), child: Text('ميعادك: ' + fmtFull(slot), style: const TextStyle(fontWeight: FontWeight.w800, color: kPrimaryDark))),
                      ),
                    FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), backgroundColor: kPrimary),
                      onPressed: (slot == null || busy) ? null : book,
                      child: Text(busy ? 'جاري الحجز...' : (widget.rescheduleId != null ? 'تأكيد الميعاد الجديد' : 'تأكيد الحجز'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                  ]);
    if (widget.embedded) return body;
    return Scaffold(appBar: pageBar(context, widget.rescheduleId != null ? 'تغيير الميعاد' : 'احجز ميعاد'), body: body);
  }
}

class MyAppointments extends StatefulWidget {
  const MyAppointments({super.key});
  @override
  State<MyAppointments> createState() => _MyAppointmentsState();
}

class _MyAppointmentsState extends State<MyAppointments> {
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async {
    final r = await sb.from('appointments').select().order('starts_at', ascending: false);
    return List<dynamic>.from(r);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'مواعيدي'),
        body: FutureBuilder<List<dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            if (s.data!.isEmpty) return const Empty(Icons.event_busy_outlined, 'مفيش مواعيد لسه');
            return RefreshIndicator(
              onRefresh: () async => setState(() => f = load()),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                for (final a in s.data!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ApptTile(
                      a: a,
                      actions: (a['status'] == 'booked' && dt(a['starts_at']).isAfter(DateTime.now()))
                          ? apptActions(context, a, () => setState(() => f = load()))
                          : null,
                    ),
                  ),
              ]),
            );
          },
        ),
      );
}

class MyVisits extends StatefulWidget {
  const MyVisits({super.key});
  @override
  State<MyVisits> createState() => _MyVisitsState();
}

class _MyVisitsState extends State<MyVisits> {
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async {
    final r = await sb.from('visits').select('*, prescription_items(*)').order('visit_date', ascending: false);
    return List<dynamic>.from(r);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'سجلي الطبي'),
        body: FutureBuilder<List<dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            if (s.data!.isEmpty) return const Empty(Icons.history_rounded, 'مفيش زيارات متسجلة لسه. بعد أول كشف هتلاقي هنا التشخيص والروشتة.');
            return RefreshIndicator(
              onRefresh: () async => setState(() => f = load()),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                for (final v in s.data!) Padding(padding: const EdgeInsets.only(bottom: 10), child: VisitCard(v: v, patientName: txt((sb.auth.currentUser?.userMetadata ?? {})['full_name']))),
              ]),
            );
          },
        ),
      );
}


// ---------------- follow-ups (doctor) ----------------
class FollowUps extends StatefulWidget {
  const FollowUps({super.key});
  @override
  State<FollowUps> createState() => _FollowUpsState();
}

class _FollowUpsState extends State<FollowUps> {
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async {
    final from = DateTime.now().subtract(const Duration(days: 14));
    final r = await sb
        .from('visits')
        .select('id, follow_up_date, diagnosis, patients(id, full_name, phone)')
        .gte('follow_up_date', isoDate(from))
        .order('follow_up_date')
        .limit(100);
    return List<dynamic>.from(r);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'المتابعات'),
        body: FutureBuilder<List<dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            if (s.data!.isEmpty) return const Empty(Icons.update_rounded, 'مفيش متابعات جاية. بتظهر هنا لما تحدد ميعاد متابعة في الكشف.');
            final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
            return RefreshIndicator(
              onRefresh: () async => setState(() => f = load()),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                for (final v in s.data!)
                  Builder(builder: (_) {
                    final p = v['patients'];
                    final name = p is Map ? txt(p['full_name']) : '';
                    final phone = p is Map ? txt(p['phone']) : '';
                    final d = DateTime.parse(txt(v['follow_up_date']));
                    final diff = DateTime(d.year, d.month, d.day).difference(today).inDays;
                    final label = diff == 0 ? 'النهاردة' : (diff > 0 ? 'بعد ' + diff.toString() + ' يوم' : 'فات ' + (-diff).toString() + ' يوم');
                    final color = diff < 0 ? const Color(0xFFDC2626) : (diff == 0 ? const Color(0xFFEA580C) : const Color(0xFF2563EB));
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Panel(
                        child: Row(children: [
                          Avatar(name),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
                              Text(txt(v['follow_up_date']) + (txt(v['diagnosis']).isEmpty ? '' : '  •  ' + txt(v['diagnosis'])),
                                  style: const TextStyle(color: kMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(20)),
                                child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
                              ),
                            ]),
                          ),
                          if (phone.isNotEmpty) IconButton(onPressed: () => callPhone(phone), icon: const Icon(Icons.call_rounded, color: kPrimary)),
                        ]),
                      ),
                    );
                  }),
              ]),
            );
          },
        ),
      );
}

// =================== NEW IN v5: profile, settings, working days ===================
class DoctorProfilePage extends StatefulWidget {
  final Map clinic;
  final Map? doctor;
  final VoidCallback onBooked;
  const DoctorProfilePage({super.key, required this.clinic, required this.doctor, required this.onBooked});
  @override
  State<DoctorProfilePage> createState() => _DoctorProfilePageState();
}

class _DoctorProfilePageState extends State<DoctorProfilePage> {
  late Future<List<dynamic>> sched;
  @override
  void initState() {
    super.initState();
    sched = load();
  }

  Future<List<dynamic>> load() async {
    if (widget.doctor == null) return [];
    final r = await sb.from('doctor_schedules').select('weekday, start_time, end_time').eq('doctor_id', widget.doctor!['user_id']);
    return List<dynamic>.from(r);
  }

  Widget infoChip(IconData icon, String value, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(color: const Color(0xFFF3F6FC), borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            Icon(icon, color: kPrimary, size: 22),
            const SizedBox(height: 6),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: kInk))),
            Text(label, style: const TextStyle(color: kMuted, fontSize: 11)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = widget.clinic;
    final years = txt(c['years_experience']);
    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        SizedBox(
          height: 330,
          child: Stack(children: [
            PositionedDirectional(
              end: 0,
              top: 70,
              width: 210,
              height: 260,
              child: ShaderMask(
                shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black, Colors.black, Colors.transparent], stops: [0, 0.72, 1]).createShader(r),
                blendMode: BlendMode.dstIn,
                child: ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(110)), child: DoctorPhoto(txt(c['photo_url']))),
              ),
            ),
            PositionedDirectional(
              start: 0,
              end: 0,
              top: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: Row(children: [
                    const LangToggle(),
                    const Spacer(),
                    RoundBtn(Icons.call_rounded, tooltip: 'اتصال', onTap: txt(c['phone']).isEmpty ? null : () => callPhone(txt(c['phone']))),
                  ]),
                ),
              ),
            ),
            PositionedDirectional(
              start: 24,
              top: 90,
              width: 190,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: kPrimary.withAlpha(24), borderRadius: BorderRadius.circular(12)),
                  child: Text(doctorSpecialty(c), style: const TextStyle(color: kPrimary, fontSize: 11.5, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(height: 10),
                Text(doctorName(c), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: kInk, height: 1.25)),
                const SizedBox(height: 10),
                Row(children: [
                  const Icon(Icons.local_hospital_rounded, color: kPrimary, size: 18),
                  const SizedBox(width: 6),
                  Expanded(child: Text(clinicName(c), style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w700, fontSize: 13))),
                ]),
                if (clinicAddress(c).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: GestureDetector(onTap: () => openMap(clinicAddress(c)), child: Text(clinicAddress(c), style: const TextStyle(color: kMuted, fontSize: 12))),
                  ),
              ]),
            ),
          ]),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 120),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
            boxShadow: [BoxShadow(color: Color(0x141E40AF), blurRadius: 30, offset: Offset(0, -10))],
          ),
          child: FutureBuilder<List<dynamic>>(
            future: sched,
            builder: (ctx, s) {
              final rows = s.data ?? [];
              final days = <int>{for (final r in rows) (r['weekday'] as num).toInt()};
              var hours = clinicField(c, 'hours_text', 'hours_text_en');
              if (hours.isEmpty && rows.isNotEmpty) hours = hm(txt(rows.first['start_time'])) + ' - ' + hm(txt(rows.first['end_time']));
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(L('معلومات الدكتور', 'Doctor information'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
                const SizedBox(height: 12),
                Row(children: [
                  infoChip(Icons.work_outline_rounded, years.isEmpty ? '-' : L(years + ' سنين', years + ' years'), L('خبرة', 'Experience')),
                  const SizedBox(width: 10),
                  infoChip(Icons.translate_rounded, L('العربية • English', 'Arabic • English'), L('اللغات', 'Languages')),
                  const SizedBox(width: 10),
                  infoChip(Icons.schedule_rounded, hours.isEmpty ? '-' : hours, L('مواعيد العمل', 'Working hours')),
                ]),
                const SizedBox(height: 16),
                Text(L('أيام العمل', 'Working days'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final wd in [6, 0, 1, 2, 3, 4, 5])
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: days.contains(wd) ? kPrimary : const Color(0xFFF3F6FC),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: mat.Text(dayName(wd), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: days.contains(wd) ? Colors.white : kMuted)),
                    ),
                ]),
                const SizedBox(height: 22),
                Text(L('احجز ميعاد', 'Appointment'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
                const SizedBox(height: 10),
                if (widget.doctor == null)
                  const Empty(Icons.person_off_outlined, 'مفيش دكتور متسجل لسه')
                else
                  BookPage(clinicId: widget.clinic['id'].toString(), doctorId: widget.doctor!['user_id'].toString(), onBooked: widget.onBooked, embedded: true),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}

// Doctor settings: profile, working days, language, sign out.
class DoctorSettingsPage extends StatelessWidget {
  final Map clinic;
  const DoctorSettingsPage({super.key, required this.clinic});

  Widget item(BuildContext context, IconData icon, String title, String sub, Widget Function() page) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Panel(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page())),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: kPrimary.withAlpha(24), shape: BoxShape.circle),
              child: Icon(icon, color: kPrimary),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 15)),
                Text(sub, style: const TextStyle(color: kMuted, fontSize: 12.5)),
              ]),
            ),
            const Icon(Icons.chevron_left_rounded, color: kMuted),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(L('الإعدادات', 'Settings'), style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          item(context, Icons.badge_outlined, L('بيانات الدكتور والعيادة', 'Doctor and clinic profile'), L('الاسم، الصورة، العنوان، سنين الخبرة', 'Name, photo, address, experience'), () => ProfileEditPage(clinic: clinic)),
          item(context, Icons.event_available_outlined, L('أيام وساعات الشغل', 'Working days and hours'), L('حدد أيام الشغل والإجازات في أي وقت', 'Set working days and days off any time'), () => ScheduleEditPage(clinic: clinic)),
          Panel(
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: kPrimary.withAlpha(24), shape: BoxShape.circle),
                child: const Icon(Icons.translate_rounded, color: kPrimary),
              ),
              const SizedBox(width: 14),
              Expanded(child: Text(L('اللغة', 'Language'), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 15))),
              const LangToggle(),
            ]),
          ),
          const SizedBox(height: 10),
          Panel(
            onTap: () async {
              await sb.auth.signOut();
              if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
            },
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(color: Color(0x1ADC2626), shape: BoxShape.circle),
                child: const Icon(Icons.logout_rounded, color: Color(0xFFDC2626)),
              ),
              const SizedBox(width: 14),
              Text(L('تسجيل الخروج', 'Sign out'), style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFDC2626), fontSize: 15)),
            ]),
          ),
        ]),
      );
}

class ProfileEditPage extends StatefulWidget {
  final Map clinic;
  const ProfileEditPage({super.key, required this.clinic});
  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  final Map<String, TextEditingController> c = {};
  String photo = '';
  bool busy = false;
  static const fields = [
    ['doctor_name', 'اسم الدكتور (عربي)', 'Doctor name (Arabic)'],
    ['doctor_name_en', 'اسم الدكتور (إنجليزي)', 'Doctor name (English)'],
    ['specialty', 'التخصص (عربي)', 'Specialty (Arabic)'],
    ['specialty_en', 'التخصص (إنجليزي)', 'Specialty (English)'],
    ['name', 'اسم العيادة (عربي)', 'Clinic name (Arabic)'],
    ['name_en', 'اسم العيادة (إنجليزي)', 'Clinic name (English)'],
    ['address', 'العنوان (عربي)', 'Address (Arabic)'],
    ['address_en', 'العنوان (إنجليزي)', 'Address (English)'],
    ['phone', 'تليفون العيادة', 'Clinic phone'],
    ['years_experience', 'سنين الخبرة (رقم)', 'Years of experience (number)'],
    ['hours_text', 'مواعيد العمل للعرض (عربي)', 'Hours text (Arabic)'],
    ['hours_text_en', 'مواعيد العمل للعرض (إنجليزي)', 'Hours text (English)'],
  ];
  @override
  void initState() {
    super.initState();
    for (final f in fields) {
      c[f[0]] = TextEditingController(text: txt(widget.clinic[f[0]]));
    }
    photo = txt(widget.clinic['photo_url']);
  }

  Future<void> pickPhoto() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 900, imageQuality: 85);
      if (x == null) return;
      setState(() => busy = true);
      final bytes = await x.readAsBytes();
      final path = widget.clinic['id'].toString() + '/doctor.jpg';
      await sb.storage.from('clinic-photos').uploadBinary(path, bytes, fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'));
      final url = sb.storage.from('clinic-photos').getPublicUrl(path) + '?v=' + DateTime.now().millisecondsSinceEpoch.toString();
      await sb.from('clinics').update({'photo_url': url}).eq('id', widget.clinic['id']);
      widget.clinic['photo_url'] = url;
      if (mounted) {
        setState(() => photo = url);
        toast(context, L('تم رفع الصورة ✅', 'Photo uploaded ✅'));
      }
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أرفع الصورة: ', "Couldn't upload the photo: ") + e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    setState(() => busy = true);
    try {
      final upd = <String, dynamic>{};
      for (final f in fields) {
        final v = c[f[0]]!.text.trim();
        if (f[0] == 'years_experience') {
          upd[f[0]] = int.tryParse(v);
        } else if (f[0] == 'name') {
          if (v.isNotEmpty) upd[f[0]] = v;
        } else {
          upd[f[0]] = v.isEmpty ? null : v;
        }
      }
      await sb.from('clinics').update(upd).eq('id', widget.clinic['id']);
      widget.clinic.addAll(upd);
      gClinicName = txt(widget.clinic['name']);
      gClinicAddress = txt(widget.clinic['address']);
      gClinicPhone = txt(widget.clinic['phone']);
      if (mounted) {
        toast(context, L('تم الحفظ ✅', 'Saved ✅'));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(L('بيانات الدكتور والعيادة', 'Doctor and clinic profile'), style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: kPrimary),
              onPressed: busy ? null : save,
              child: Text(L('حفظ', 'Save'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          Center(
            child: Stack(children: [
              ClipOval(child: SizedBox(width: 120, height: 120, child: DoctorPhoto(photo))),
              PositionedDirectional(
                end: 0,
                bottom: 0,
                child: GestureDetector(
                  onTap: busy ? null : pickPhoto,
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(color: kPrimary, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
                    child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 18),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 6),
          Center(child: Text(L('اضغط على الكاميرا لرفع صورتك', 'Tap the camera to upload your photo'), style: const TextStyle(color: kMuted, fontSize: 12.5))),
          const SizedBox(height: 14),
          Panel(
            child: Column(children: [
              for (final f in fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: c[f[0]],
                    keyboardType: f[0] == 'years_experience' ? TextInputType.number : TextInputType.text,
                    textDirection: f[0].endsWith('_en') ? TextDirection.ltr : null,
                    decoration: deco(isAr ? f[1] : f[2], Icons.edit_outlined),
                  ),
                ),
            ]),
          ),
        ]),
      );
}

class _Day {
  final int wd;
  bool on;
  TimeOfDay start, end;
  _Day(this.wd, this.on, this.start, this.end);
}

String _hhmm(TimeOfDay t) => t.hour.toString().padLeft(2, '0') + ':' + t.minute.toString().padLeft(2, '0') + ':00';
TimeOfDay _parseT(String s) {
  final p = s.split(':');
  return TimeOfDay(hour: int.tryParse(p[0]) ?? 17, minute: int.tryParse(p.length > 1 ? p[1] : '0') ?? 0);
}

class ScheduleEditPage extends StatefulWidget {
  final Map clinic;
  const ScheduleEditPage({super.key, required this.clinic});
  @override
  State<ScheduleEditPage> createState() => _ScheduleEditPageState();
}

class _ScheduleEditPageState extends State<ScheduleEditPage> {
  final days = <_Day>[];
  int slot = 30;
  bool loading = true, busy = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final me = sb.auth.currentUser!.id;
    final r = await sb.from('doctor_schedules').select().eq('doctor_id', me);
    final byDay = <int, Map>{};
    for (final x in r) {
      byDay.putIfAbsent((x['weekday'] as num).toInt(), () => x);
    }
    if (r.isNotEmpty) slot = (r.first['slot_minutes'] as num).toInt();
    for (final wd in [6, 0, 1, 2, 3, 4, 5]) {
      final x = byDay[wd];
      days.add(_Day(wd, x != null, x == null ? const TimeOfDay(hour: 17, minute: 0) : _parseT(txt(x['start_time'])), x == null ? const TimeOfDay(hour: 21, minute: 0) : _parseT(txt(x['end_time']))));
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> pick(_Day d, bool isStart) async {
    final t = await showTimePicker(context: context, initialTime: isStart ? d.start : d.end);
    if (t == null) return;
    setState(() {
      if (isStart) {
        d.start = t;
      } else {
        d.end = t;
      }
    });
  }

  Future<void> save() async {
    for (final d in days) {
      if (d.on && d.end.hour * 60 + d.end.minute <= d.start.hour * 60 + d.start.minute) {
        toast(context, L('وقت النهاية لازم يكون بعد البداية في يوم ', 'End time must be after start on ') + dayName(d.wd));
        return;
      }
    }
    setState(() => busy = true);
    try {
      final me = sb.auth.currentUser!.id;
      final cid = widget.clinic['id'];
      await sb.from('doctor_schedules').delete().eq('doctor_id', me).eq('clinic_id', cid);
      final rows = [
        for (final d in days)
          if (d.on) {'clinic_id': cid, 'doctor_id': me, 'weekday': d.wd, 'start_time': _hhmm(d.start), 'end_time': _hhmm(d.end), 'slot_minutes': slot}
      ];
      if (rows.isNotEmpty) await sb.from('doctor_schedules').insert(rows);
      if (mounted) {
        toast(context, L('تم حفظ أيام الشغل ✅', 'Working days saved ✅'));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget timeBtn(String label, TimeOfDay t, VoidCallback onTap) => Expanded(
        child: OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(label + '  ' + hm(_hhmm(t)), style: const TextStyle(fontWeight: FontWeight.w600))),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(L('أيام وساعات الشغل', 'Working days and hours'), style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), backgroundColor: kPrimary),
              onPressed: (busy || loading) ? null : save,
              child: Text(L('حفظ', 'Save'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                Panel(
                  color: const Color(0xFFEFF4FF),
                  child: Text(
                    L('فعّل الأيام اللي بتشتغل فيها واقفل أيام الإجازة. تقدر تغيرها في أي وقت. المرضى هيشوفوا مواعيد فاضية في أيام الشغل بس. المواعيد المحجوزة قبل كده مش بتتلغي لوحدها، ألغيها من تاب المواعيد لو محتاج.',
                        'Turn on the days you work and turn off your days off. You can change this any time. Patients only see free slots on working days. Appointments already booked are not cancelled automatically; cancel them from the Appointments tab if needed.'),
                    style: const TextStyle(color: kInk, height: 1.5),
                  ),
                ),
                const SizedBox(height: 12),
                for (final d in days)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      child: Column(children: [
                        Row(children: [
                          Expanded(child: Text(dayName(d.wd), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: d.on ? kInk : kMuted))),
                          Text(d.on ? L('شغل', 'Open') : L('إجازة', 'Day off'), style: TextStyle(color: d.on ? kPrimary : kMuted, fontWeight: FontWeight.w600)),
                          Switch(value: d.on, onChanged: (v) => setState(() => d.on = v)),
                        ]),
                        if (d.on)
                          Row(children: [
                            timeBtn(L('من', 'From'), d.start, () => pick(d, true)),
                            const SizedBox(width: 8),
                            timeBtn(L('إلى', 'To'), d.end, () => pick(d, false)),
                          ]),
                      ]),
                    ),
                  ),
                const SizedBox(height: 4),
                Panel(
                  child: Row(children: [
                    Expanded(child: Text(L('مدة الكشف (دقيقة)', 'Visit length (minutes)'), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk))),
                    DropdownButton<int>(
                      value: slot,
                      underline: const SizedBox.shrink(),
                      items: [for (final v in [10, 15, 20, 30, 45, 60]) DropdownMenuItem(value: v, child: mat.Text(v.toString()))],
                      onChanged: (v) => setState(() => slot = v ?? slot),
                    ),
                  ]),
                ),
              ]),
      );
}

// =================== NEW IN v6: medicine reminders (push notifications) ===================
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

String _latin(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  var o = s;
  for (int i = 0; i < 10; i++) {
    o = o.replaceAll(ar[i], i.toString());
  }
  return o;
}

// "3 مرات يوميا" -> 3 ; "كل 8 ساعات" -> 3
int guessTimesPerDay(String freq) {
  final f = _latin(freq);
  final every = RegExp(r'كل\s*(\d+)\s*ساع').firstMatch(f);
  if (every != null) {
    final h = int.parse(every.group(1)!);
    if (h > 0) return (24 / h).round().clamp(1, 6);
  }
  if (f.contains('مرتين')) return 2;
  final n = RegExp(r'(\d+)').firstMatch(f);
  if (n != null) return int.parse(n.group(1)!).clamp(1, 6);
  if (f.contains('ثلاث')) return 3;
  if (f.contains('اربع') || f.contains('أربع')) return 4;
  return 1;
}

// "7 أيام" -> 7 ; "أسبوعين" -> 14 ; "شهر" -> 30
int guessDays(String dur) {
  final d = _latin(dur);
  final n = RegExp(r'(\d+)').firstMatch(d);
  final k = n == null ? 1 : int.parse(n.group(1)!);
  if (d.contains('أسبوعين') || d.contains('اسبوعين')) return 14;
  if (d.contains('شهرين')) return 60;
  if (d.contains('أسبوع') || d.contains('اسبوع') || d.contains('أسابيع') || d.contains('اسابيع')) return (n == null ? 1 : k) * 7;
  if (d.contains('شهر') || d.contains('شهور')) return (n == null ? 1 : k) * 30;
  if (n != null) return k.clamp(1, 365);
  return 7;
}

List<String> defaultTimes(int n) {
  switch (n) {
    case 1:
      return ['09:00'];
    case 2:
      return ['09:00', '21:00'];
    case 3:
      return ['08:00', '14:00', '22:00'];
    case 4:
      return ['08:00', '12:00', '16:00', '22:00'];
    case 5:
      return ['07:00', '11:00', '15:00', '19:00', '23:00'];
    default:
      return ['06:00', '10:00', '14:00', '18:00', '21:00', '23:30'];
  }
}

String _hhmm5(TimeOfDay t) => t.hour.toString().padLeft(2, '0') + ':' + t.minute.toString().padLeft(2, '0');
String _show12(String t) => hm(t);

class RemindersPage extends StatefulWidget {
  const RemindersPage({super.key});
  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  Map<String, dynamic> sup = {};
  bool subscribed = false, busy = false, loading = true;
  String vapidKey = '';
  List<dynamic> reminders = [];
  List<Map<String, String>> suggestions = [];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      sup = Map<String, dynamic>.from(jsonDecode(_pushSupport().toDart));
    } catch (_) {
      sup = {'sw': false, 'push': false};
    }
    try {
      final cur = (await _pushCurrent().toDart).toDart;
      subscribed = cur.isNotEmpty && sup['perm'] == 'granted';
    } catch (_) {
      subscribed = false;
    }
    try {
      final k = await sb.from('app_public').select('v').eq('k', 'vapid_public').maybeSingle();
      vapidKey = k == null ? '' : txt(k['v']);
    } catch (_) {}
    try {
      reminders = List<dynamic>.from(await sb.from('med_reminders').select().order('created_at', ascending: false));
      final vs = await sb.from('visits').select('visit_date, prescription_items(*)').order('visit_date', ascending: false).limit(4);
      suggestions = [];
      final seen = <String>{};
      for (final v in vs) {
        for (final it in (v['prescription_items'] as List? ?? [])) {
          final m = txt(it['medicine']);
          if (m.isEmpty || !seen.add(m)) continue;
          suggestions.add({'medicine': m, 'frequency': txt(it['frequency']), 'duration': txt(it['duration'])});
        }
      }
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أحمّل التذكيرات: ', "Couldn't load reminders: ") + e.toString());
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> enable() async {
    if (vapidKey.isEmpty) {
      toast(context, L('التذكيرات لسه متجهزتش من السيرفر. جرب بعد دقيقة.', 'Reminders are not ready on the server yet. Try again in a minute.'));
      return;
    }
    setState(() => busy = true);
    try {
      final res = await _pushEnable(vapidKey.toJS).toDart;
      final sub = Map<String, dynamic>.from(jsonDecode(res.toDart));
      await saveSubscription(sub);
      if (mounted) toast(context, L('تم تفعيل التذكيرات ✅', 'Reminders enabled ✅'));
    } catch (e) {
      final s = e.toString();
      if (mounted) {
        toast(context, s.contains('denied') ? L('الإشعارات مرفوضة. فعّلها من إعدادات الموبايل للتطبيق ده.', 'Notifications were blocked. Allow them in the phone settings for this app.') : L('مقدرتش أفعّل التذكيرات: ', "Couldn't enable reminders: ") + s);
      }
    }
    await load();
    if (mounted) setState(() => busy = false);
  }

  Future<void> disable() async {
    setState(() => busy = true);
    try {
      final ep = (await _pushDisable().toDart).toDart;
      if (ep.isNotEmpty) await sb.from('push_subscriptions').delete().eq('endpoint', ep);
    } catch (_) {}
    await load();
    if (mounted) setState(() => busy = false);
  }

  Future<void> localTest() async {
    try {
      await _pushTest().toDart;
    } catch (e) {
      if (mounted) toast(context, L('التجربة فشلت: ', 'Test failed: ') + e.toString());
    }
  }

  Widget step(int n, String ar, String en) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: kPrimary, shape: BoxShape.circle),
            child: mat.Text(n.toString(), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Expanded(child: mat.Text(L(ar, en), style: const TextStyle(color: kInk, height: 1.5))),
        ]),
      );

  Widget statusCard() {
    final supported = sup['sw'] == true && sup['push'] == true;
    final ios = sup['ios'] == true;
    final standalone = sup['standalone'] == true;
    if (ios && !standalone) {
      return Panel(
        color: const Color(0xFFFFF7ED),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          mat.Text(L('عشان توصلك التذكيرات على الأيفون', 'To get reminders on iPhone'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kInk)),
          const SizedBox(height: 10),
          step(1, 'افتح الموقع من متصفح Safari (مش كروم).', 'Open this site in Safari (not Chrome).'),
          step(2, 'اضغط زر المشاركة (المربع اللي فيه سهم لفوق) في أسفل الشاشة.', 'Tap the Share button (square with an arrow) at the bottom.'),
          step(3, 'اختار "إضافة إلى الشاشة الرئيسية" (Add to Home Screen) ثم "إضافة".', 'Choose "Add to Home Screen", then "Add".'),
          step(4, 'اقفل Safari وافتح التطبيق من الأيقونة اللي على الشاشة الرئيسية.', 'Close Safari and open the app from the new Home Screen icon.'),
          step(5, 'ادخل على "تذكيراتي" واضغط "فعّل التذكيرات" ووافق على الإشعارات.', 'Open "Reminders", tap "Enable reminders" and allow notifications.'),
          mat.Text(L('لازم الأيفون يكون iOS 16.4 أو أحدث.', 'Needs iOS 16.4 or newer.'), style: const TextStyle(color: kMuted, fontSize: 12.5)),
        ]),
      );
    }
    if (!supported) {
      return Panel(
        color: const Color(0xFFFEF2F2),
        child: mat.Text(L('المتصفح ده مش بيدعم الإشعارات. جرب كروم على الأندرويد، أو أضف الموقع للشاشة الرئيسية على الأيفون.', 'This browser does not support notifications. Try Chrome on Android, or add the site to the Home Screen on iPhone.'),
            style: const TextStyle(color: kInk, height: 1.5)),
      );
    }
    if (subscribed) {
      return Panel(
        color: const Color(0xFFECFDF5),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.notifications_active_rounded, color: Color(0xFF16A34A)),
            const SizedBox(width: 10),
            Expanded(child: mat.Text(L('التذكيرات شغالة على الموبايل ده', 'Reminders are on for this phone'), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk))),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 8, children: [
            OutlinedButton(onPressed: localTest, child: Text(L('جرّب إشعار', 'Test notification'))),
            TextButton(onPressed: busy ? null : disable, child: Text(L('إيقاف', 'Turn off'))),
          ]),
        ]),
      );
    }
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        mat.Text(L('فعّل التذكيرات عشان يجيلك إشعار في ميعاد كل دواء.', 'Turn on reminders to get a notification at each medicine time.'), style: const TextStyle(color: kInk, height: 1.5)),
        const SizedBox(height: 10),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: kPrimary, minimumSize: const Size.fromHeight(48)),
          onPressed: busy ? null : enable,
          icon: const Icon(Icons.notifications_rounded),
          label: Text(L('فعّل التذكيرات', 'Enable reminders')),
        ),
        const SizedBox(height: 8),
        mat.Text(L('ده تذكير مساعد وليس منبّه مضمون. ممكن يتأخر لو الموبايل في توفير الطاقة أو من غير إنترنت.', 'This is a helper reminder, not a guaranteed alarm. It can be late if the phone is in battery saver or offline.'), style: const TextStyle(color: kMuted, fontSize: 12.5)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(L('تذكيراتي', 'Reminders'), style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 100), children: [
                statusCard(),
                SectionTitle(L('مواعيد الدواء من دكتورك', 'Medicine times from your doctor')),
                if (reminders.isEmpty) Empty(Icons.alarm_off_outlined, L('مفيش مواعيد دواء لسه. الدكتور هيسجلها لك.', 'No medicine times yet. Your doctor will add them.')),
                for (final r in reminders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Panel(
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            mat.Text(txt(r['medicine']), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 15)),
                            const SizedBox(height: 4),
                            mat.Text((r['times'] as List).map((t) => _show12(t.toString())).join('  •  '), style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
                            mat.Text(L('لحد ', 'Until ') + txt(r['end_date']), style: const TextStyle(color: kMuted, fontSize: 12)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
              ]),
      );
}

// =================== NEW IN v7: doctor sets dose times, patient is asked to allow notifications ===================
@JS('clinicPush.subscription')
external JSPromise<JSString> _pushSubscription();
@JS('clinicPush.pref')
external JSString _pushPref(JSString k);
@JS('clinicPush.setPref')
external void _pushSetPref(JSString k, JSString v);

Future<void> saveSubscription(Map<String, dynamic> sub) async {
  final keys = Map<String, dynamic>.from(sub['keys'] ?? {});
  await sb.rpc('claim_push_subscription', params: {'p_endpoint': sub['endpoint'], 'p_p256dh': keys['p256dh'], 'p_auth': keys['auth']});
}

// Shown once a day to a patient who has not allowed notifications yet (and on iPhone, explains the Home Screen step).
Future<void> maybeAskPush(BuildContext context) async {
  try {
    Map<String, dynamic> sup;
    try {
      sup = Map<String, dynamic>.from(jsonDecode(_pushSupport().toDart));
    } catch (_) {
      return;
    }
    final ios = sup['ios'] == true, standalone = sup['standalone'] == true;
    final canPush = sup['sw'] == true && sup['push'] == true;
    if (!(ios && !standalone) && !canPush) return;
    if (canPush && sup['perm'] == 'granted') {
      // Already allowed on this phone: make sure this account owns the subscription.
      final s = (await _pushSubscription().toDart).toDart;
      if (s.isNotEmpty) {
        await saveSubscription(Map<String, dynamic>.from(jsonDecode(s)));
        return;
      }
    }
    if (canPush && sup['perm'] == 'denied') return;
    final last = int.tryParse(_pushPref('pushAsk'.toJS).toDart) ?? 0;
    if (DateTime.now().millisecondsSinceEpoch - last < 24 * 3600 * 1000) return;
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => PushPromptSheet(sup: sup),
    );
    _pushSetPref('pushAsk'.toJS, DateTime.now().millisecondsSinceEpoch.toString().toJS);
  } catch (_) {}
}

class PushPromptSheet extends StatefulWidget {
  final Map<String, dynamic> sup;
  const PushPromptSheet({super.key, required this.sup});
  @override
  State<PushPromptSheet> createState() => _PushPromptSheetState();
}

class _PushPromptSheetState extends State<PushPromptSheet> {
  String vapidKey = '';
  bool busy = false;
  @override
  void initState() {
    super.initState();
    // Loaded now so the allow button can ask the phone straight away (phones require it right after the tap).
    sb.from('app_public').select('v').eq('k', 'vapid_public').maybeSingle().then((k) {
      if (mounted) setState(() => vapidKey = k == null ? '' : txt(k['v']));
    }).catchError((_) {});
  }

  Future<void> allow() async {
    setState(() => busy = true);
    try {
      final res = await _pushEnable(vapidKey.toJS).toDart;
      await saveSubscription(Map<String, dynamic>.from(jsonDecode(res.toDart)));
      if (mounted) {
        toast(context, L('تم تفعيل التذكيرات ✅', 'Reminders enabled ✅'));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        toast(context, e.toString().contains('denied') ? L('الإشعارات مرفوضة. فعّلها من إعدادات الموبايل للتطبيق ده.', 'Notifications were blocked. Allow them in the phone settings for this app.') : L('مقدرتش أفعّل التذكيرات: ', "Couldn't enable reminders: ") + e.toString());
        setState(() => busy = false);
      }
    }
  }

  Widget step(int n, String ar, String en) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: kPrimary, shape: BoxShape.circle),
            child: mat.Text(n.toString(), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          Expanded(child: mat.Text(L(ar, en), style: const TextStyle(color: kInk, height: 1.5))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final needHome = widget.sup['ios'] == true && widget.sup['standalone'] != true;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: kPrimary.withAlpha(24), shape: BoxShape.circle),
                child: const Icon(Icons.notifications_active_rounded, color: kPrimary, size: 34),
              ),
            ),
            const SizedBox(height: 14),
            Center(child: mat.Text(L('فعّل تذكيرات الدواء', 'Turn on medicine reminders'), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: kInk))),
            const SizedBox(height: 8),
            mat.Text(L('الدكتور هيحدد مواعيد الدواء وإحنا نبعتلك إشعار في كل ميعاد.', 'Your doctor sets the medicine times and we send you a notification at each one.'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.5)),
            const SizedBox(height: 16),
            if (needHome) ...[
              mat.Text(L('على الأيفون لازم الأول تضيف التطبيق للشاشة الرئيسية:', 'On iPhone, first add the app to the Home Screen:'), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk)),
              const SizedBox(height: 10),
              step(1, 'افتح الموقع من متصفح Safari (مش كروم).', 'Open this site in Safari (not Chrome).'),
              step(2, 'اضغط زر المشاركة (المربع اللي فيه سهم لفوق) في أسفل الشاشة.', 'Tap the Share button (square with an arrow) at the bottom.'),
              step(3, 'اختار "إضافة إلى الشاشة الرئيسية" (Add to Home Screen) ثم "إضافة".', 'Choose "Add to Home Screen", then "Add".'),
              step(4, 'اقفل Safari وافتح التطبيق من الأيقونة الجديدة، وهيسألك تفعّل الإشعارات.', 'Close Safari and open the app from the new icon. It will ask you to allow notifications.'),
              mat.Text(L('محتاج iOS 16.4 أو أحدث.', 'Needs iOS 16.4 or newer.'), style: const TextStyle(color: kMuted, fontSize: 12.5)),
              const SizedBox(height: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: () => Navigator.pop(context),
                child: Text(L('تمام', 'OK')),
              ),
            ] else ...[
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: kPrimary, minimumSize: const Size.fromHeight(52)),
                onPressed: (busy || vapidKey.isEmpty) ? null : allow,
                icon: const Icon(Icons.notifications_rounded),
                label: Text(L('فعّل الإشعارات', 'Enable notifications'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              TextButton(onPressed: () => Navigator.pop(context), child: Text(L('مش دلوقتي', 'Not now'))),
              mat.Text(L('ده تذكير مساعد وليس منبّه مضمون.', 'This is a helper reminder, not a guaranteed alarm.'), textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 12)),
            ],
          ]),
        ),
      ),
    );
  }
}

// Doctor: dose times for one medicine (patient is reminded at these times).
class DoseTimes extends StatefulWidget {
  final _Med med;
  const DoseTimes(this.med, {super.key});
  @override
  State<DoseTimes> createState() => _DoseTimesState();
}

class _DoseTimesState extends State<DoseTimes> {
  Future<void> add() async {
    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (t == null) return;
    final s = _hhmm5(t);
    if (!widget.med.times.contains(s)) setState(() => widget.med.times = ([...widget.med.times, s]..sort()));
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.alarm_rounded, color: kPrimary, size: 20),
          const SizedBox(width: 6),
          Expanded(child: mat.Text(L('مواعيد الجرعات (تذكير للمريض)', 'Dose times (patient reminder)'), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 13.5))),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in widget.med.times)
            InputChip(label: mat.Text(hm(t)), onDeleted: () => setState(() => widget.med.times = widget.med.times.where((x) => x != t).toList())),
          ActionChip(avatar: const Icon(Icons.add_rounded, size: 18), label: Text(L('وقت', 'Time')), onPressed: add),
          ActionChip(
            avatar: const Icon(Icons.auto_fix_high_rounded, size: 18),
            label: Text(L('حسب التكرار', 'From frequency')),
            onPressed: () => setState(() => widget.med.times = defaultTimes(guessTimesPerDay(widget.med.freq.text))),
          ),
        ]),
        if (widget.med.times.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: mat.Text(L('من غير مواعيد مفيش تذكير للمريض.', 'No times means no reminder for the patient.'), style: const TextStyle(color: kMuted, fontSize: 12)),
          ),
      ]);
}

// Doctor: the patient's active reminders, can be stopped.
class DoctorRemindersList extends StatefulWidget {
  final String patientId;
  const DoctorRemindersList({super.key, required this.patientId});
  @override
  State<DoctorRemindersList> createState() => _DoctorRemindersListState();
}

class _DoctorRemindersListState extends State<DoctorRemindersList> {
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async {
    final today = isoDate(DateTime.now());
    final r = await sb.from('med_reminders').select().eq('patient_id', widget.patientId).gte('end_date', today).order('created_at', ascending: false);
    return List<dynamic>.from(r);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<dynamic>>(
        future: f,
        builder: (c, s) {
          final list = s.data ?? [];
          if (list.isEmpty) return const SizedBox.shrink();
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionTitle(L('تذكيرات الدواء الشغالة', 'Active medicine reminders')),
            for (final r in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  child: Row(children: [
                    const Icon(Icons.alarm_rounded, color: kPrimary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        mat.Text(txt(r['medicine']), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                        mat.Text((r['times'] as List).map((t) => hm(t.toString())).join('  •  ') + '   ' + L('لحد ', 'Until ') + txt(r['end_date']), style: const TextStyle(color: kMuted, fontSize: 12.5)),
                      ]),
                    ),
                    IconButton(
                      tooltip: L('إيقاف', 'Stop'),
                      icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFDC2626)),
                      onPressed: () async {
                        await sb.from('med_reminders').delete().eq('id', r['id']);
                        setState(() => f = load());
                      },
                    ),
                  ]),
                ),
              ),
          ]);
        },
      );
}

