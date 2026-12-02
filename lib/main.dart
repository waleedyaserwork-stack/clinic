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
          // Full window on every screen size (computer included).
          return inner;
        },
        home: const SplashGate(),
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
              if (txt(a['kind']) == 'followup')
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: const Color(0xFFEFF4FF), borderRadius: BorderRadius.circular(8)),
                    child: const Text('متابعة', style: TextStyle(color: kPrimaryDark, fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ),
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
  final Future<void> Function(double)? onPayAmount;
  const VisitCard({super.key, required this.v, this.showPrivate = false, this.patientName = '', this.onPaid, this.onPayAmount});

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
          final paid = vOwed(v) <= 0;
          final got = vPaid(v);
          if (fee <= 0) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Icon(Icons.payments_outlined, size: 18, color: kMuted),
              const SizedBox(width: 6),
              Text('الكشف: ' + money(fee), style: const TextStyle(color: kInk, fontWeight: FontWeight.w700)),
              const SizedBox(width: 10),
              if (onPaid != null || onPayAmount != null)
                ActionChip(
                  label: Text(paid ? 'مدفوع ✓' : (got > 0 ? 'مدفوع ' + money(got) + ' • باقي ' + money(vOwed(v)) : 'لم يُدفع، اضغط للتحصيل')),
                  onPressed: () async {
                    if (onPayAmount == null) {
                      await onPaid!(!paid);
                      return;
                    }
                    final c = TextEditingController(text: got == 0 ? fee.toStringAsFixed(fee == fee.roundToDouble() ? 0 : 2) : got.toStringAsFixed(got == got.roundToDouble() ? 0 : 2));
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text('المبلغ المدفوع فعلا (سعر الكشف ' + money(fee) + ')'),
                        content: TextField(controller: c, keyboardType: TextInputType.number, decoration: deco('المدفوع (جنيه)', Icons.payments_outlined)),
                        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ'))],
                      ),
                    );
                    if (ok != true) return;
                    final a = double.tryParse(c.text.trim().replaceAll(',', '.'));
                    if (a == null || a < 0) return;
                    await onPayAmount!(a);
                  },
                )
              else
                Text(paid ? 'مدفوع' : (got > 0 ? 'مدفوع ' + money(got) + ' • باقي ' + money(vOwed(v)) : 'لم يُدفع'), style: TextStyle(color: paid ? const Color(0xFF16A34A) : const Color(0xFFDC2626))),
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
// Opening screen: animated logo over a faint pattern of small logo copies and medical icons, then the app.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key});
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool done = false;
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2800), () {
      if (mounted) setState(() => done = true);
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: const Duration(milliseconds: 600),
        child: done ? const AuthGate(key: ValueKey('app')) : const SplashScreen(key: ValueKey('splash')),
      );
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController run = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))..forward();
  @override
  void dispose() {
    run.dispose();
    super.dispose();
  }

  static const icons = [
    Icons.medical_services_outlined,
    Icons.favorite_border_rounded,
    Icons.medication_outlined,
    Icons.vaccines_outlined,
    Icons.healing_rounded,
    Icons.monitor_heart_outlined,
    Icons.bloodtype_outlined,
    Icons.science_outlined,
    Icons.local_hospital_outlined,
    Icons.masks_outlined,
  ];

  Widget pattern(Size size) {
    const cell = 96.0;
    final cols = (size.width / cell).ceil() + 1, rows = (size.height / cell).ceil() + 1;
    final kids = <Widget>[];
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final i = r * cols + c;
        final x = c * cell + (r.isOdd ? cell / 2 : 0) + ((i * 37) % 17) - 8;
        final y = r * cell + ((i * 53) % 19) - 9;
        final angle = (((i * 29) % 60) - 30) * 3.14159 / 180;
        kids.add(Positioned(
          left: x,
          top: y,
          child: Transform.rotate(
            angle: angle,
            child: i % 3 == 0
                ? Opacity(opacity: 0.09, child: LogoMark(size: 34))
                : Icon(icons[i % icons.length], size: 30, color: kPrimary.withAlpha(26)),
          ),
        ));
      }
    }
    return Stack(clipBehavior: Clip.hardEdge, children: kids);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Container(
      color: const Color(0xFFF4F7FD),
      child: Stack(children: [
        Positioned.fill(child: pattern(size)),
        Center(
          child: AnimatedBuilder(
            animation: run,
            builder: (context, _) {
              final t = Curves.easeInOutCubic.transform(run.value);
              final fade = Curves.easeOut.transform((run.value * 2.2).clamp(0.0, 1.0));
              return SizedBox(
                width: 190,
                height: 190,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                    width: 150,
                    height: 150,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                      boxShadow: [BoxShadow(color: Color(0x261E40AF), blurRadius: 30, offset: Offset(0, 12))],
                    ),
                  ),
                  Opacity(
                    opacity: fade,
                    child: ClipOval(
                      child: SizedBox(
                        width: 136,
                        height: 136,
                        child: Image.network(
                          Uri.base.resolve('logo.png').toString(),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const LogoMark(size: 136),
                        ),
                      ),
                    ),
                  ),
                  CustomPaint(size: const Size(190, 190), painter: _RingPainter(t)),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double t;
  _RingPainter(this.t);
  @override
  void paint(Canvas canvas, Size s) {
    final rect = Rect.fromCircle(center: s.center(Offset.zero), radius: s.width / 2 - 6);
    final sweep = 6.2831853 * t;
    final start = -1.5707963 + 6.2831853 * (1 - t) * (1 - t);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6
      ..shader = const SweepGradient(
        colors: [Color(0xFF1E40AF), Color(0xFF2DD4BF), Color(0xFF1E40AF)],
        transform: GradientRotation(-1.5707963),
      ).createShader(rect);
    if (t >= 0.999) {
      canvas.drawArc(rect, 0, 6.2831853, false, p);
    } else if (sweep > 0.01) {
      canvas.drawArc(rect, start, sweep, false, p);
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.t != t;
}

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
    gDefaultFee = amt(clinic['default_fee']);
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
          if (d['member'] != null && d['member']['role'] == 'staff') return StaffShell(clinic: d['clinic']);
          if (d['member'] != null) return DoctorShell(clinic: d['clinic']);
          return PatientShell(clinic: d['clinic'], doctor: d['doctor']);
        },
      );
}

double gDefaultFee = 0;
// =================== NEW IN v9: accounts (التحصيل) ===================
String methodLabel(String m) => m == 'vodafone_cash' ? L('فودافون كاش', 'Vodafone Cash') : (m == 'instapay' ? L('انستاباي', 'InstaPay') : L('كاش', 'Cash'));
double amt(dynamic v) => (v is num) ? v.toDouble() : (double.tryParse(txt(v)) ?? 0);
double vPaid(dynamic v) => v['paid_amount'] != null ? amt(v['paid_amount']) : (v['paid'] == true ? amt(v['fee']) : 0.0);
double vOwed(dynamic v) {
  final o = amt(v['fee']) - vPaid(v);
  return o > 0 ? o : 0.0;
}

String monthKey(DateTime m) => m.year.toString() + '-' + m.month.toString().padLeft(2, '0');

Future<Map<String, String>> peopleNames(String clinicId) async {
  final r = await sb.rpc('clinic_people', params: {'p_clinic': clinicId});
  final m = <String, String>{};
  for (final x in (r as List)) {
    m[txt(x['o_user'])] = txt(x['o_name']).isEmpty ? txt(x['o_phone']) : txt(x['o_name']);
  }
  return m;
}

Future<bool?> showPaymentSheet(BuildContext context, {required String clinicId, required String? patientId, required String patientName, String? appointmentId}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => PaymentSheet(clinicId: clinicId, patientId: patientId, patientName: patientName, appointmentId: appointmentId),
  );
}

class PaymentSheet extends StatefulWidget {
  final String clinicId, patientName;
  final String? patientId, appointmentId;
  const PaymentSheet({super.key, required this.clinicId, required this.patientId, required this.patientName, this.appointmentId});
  @override
  State<PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<PaymentSheet> {
  final amount = TextEditingController(), note = TextEditingController();
  String method = 'cash';
  bool busy = false;
  @override
  void initState() {
    super.initState();
    final f = gDefaultFee;
    if (f > 0) amount.text = f == f.roundToDouble() ? f.round().toString() : f.toString();
  }

  Future<void> save() async {
    final a = double.tryParse(_latin(amount.text.trim()).replaceAll(',', '.')) ?? 0;
    if (a <= 0) {
      toast(context, L('اكتب المبلغ.', 'Enter the amount.'));
      return;
    }
    setState(() => busy = true);
    try {
      await sb.from('payments').insert({
        'clinic_id': widget.clinicId,
        'patient_id': widget.patientId,
        'appointment_id': widget.appointmentId,
        'amount': a,
        'method': method,
        'note': note.text.trim().isEmpty ? null : note.text.trim(),
        'received_by': sb.auth.currentUser!.id,
      });
      if (mounted) {
        toast(context, L('تم تسجيل التحصيل ✅', 'Payment recorded ✅'));
        Navigator.pop(context, true);
      }
    } catch (e) {
      final s = e.toString();
      if (mounted) {
        toast(context, s.contains('payments_one_per_appt') ? L('الحجز ده اتسجل له تحصيل قبل كده.', 'This booking already has a payment.') : L('حصل خطأ: ', 'Error: ') + s);
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            mat.Text(L('تحصيل جديد', 'New payment'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
            const SizedBox(height: 4),
            mat.Text(widget.patientName, style: const TextStyle(color: kMuted)),
            const SizedBox(height: 14),
            TextField(controller: amount, keyboardType: TextInputType.number, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kPrimary), decoration: deco(L('المبلغ المستلم (جنيه)', 'Amount received (EGP)'), Icons.payments_rounded)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final m in ['cash', 'vodafone_cash', 'instapay']) ChoiceChip(label: mat.Text(methodLabel(m)), selected: method == m, onSelected: (_) => setState(() => method = m)),
            ]),
            const SizedBox(height: 12),
            TextField(controller: note, decoration: deco(L('ملاحظة (اختياري، مثلا سبب الخصم)', 'Note (optional, e.g. reason for a discount)'), Icons.notes_rounded)),
            const SizedBox(height: 10),
            Panel(
              color: const Color(0xFFFFF7ED),
              child: mat.Text(L('التحصيل بيتسجل باسمك ووقته، ومينفعش تمسحه. لو غلطتي اطلبي من الدكتور يلغيه.', 'The payment is saved under your name and time and cannot be deleted. If it is wrong, ask the doctor to void it.'), style: const TextStyle(color: Color(0xFF9A3412), fontSize: 13, height: 1.5)),
            ),
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kPrimary, minimumSize: const Size.fromHeight(52)),
              onPressed: busy ? null : save,
              child: Text(L('تأكيد الاستلام', 'Confirm received'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      );
}

// ---------- secretary ----------
class StaffShell extends StatefulWidget {
  final Map clinic;
  const StaffShell({super.key, required this.clinic});
  @override
  State<StaffShell> createState() => _StaffShellState();
}

class _StaffShellState extends State<StaffShell> {
  int i = 0;
  @override
  Widget build(BuildContext context) {
    final cid = widget.clinic['id'].toString();
    final pages = <Widget>[StaffToday(clinicId: cid), StaffNewPayment(clinicId: cid), MyPayments(clinicId: cid)];
    return Scaffold(
      body: pages[i],
      bottomNavigationBar: NotchNav(
        index: i,
        onTap: (v) => setState(() => i = v),
        items: const [NavItem(Icons.event_rounded, 'اليوم'), NavItem(Icons.add_card_rounded, 'تحصيل جديد'), NavItem(Icons.receipt_long_rounded, 'تحصيلاتي')],
      ),
    );
  }
}

class StaffToday extends StatefulWidget {
  final String clinicId;
  const StaffToday({super.key, required this.clinicId});
  @override
  State<StaffToday> createState() => _StaffTodayState();
}

class _StaffTodayState extends State<StaffToday> {
  late Future<Map<String, dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<Map<String, dynamic>> load() async {
    final n = DateTime.now();
    final s = DateTime(n.year, n.month, n.day), e = DateTime(n.year, n.month, n.day + 1);
    final appts = await sb.from('appointments').select('*, patients(id, full_name, phone)').gte('starts_at', s.toUtc().toIso8601String()).lt('starts_at', e.toUtc().toIso8601String()).neq('status', 'cancelled').order('starts_at');
    final pays = await sb.from('payments').select('amount, appointment_id, voided').eq('received_by', sb.auth.currentUser!.id).gte('created_at', s.toUtc().toIso8601String());
    final list = List<dynamic>.from(appts);
    list.sort((x, y) => dt(x['starts_at']).compareTo(dt(y['starts_at'])));
    return {'appts': list, 'pays': List<dynamic>.from(pays)};
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'اليوم'),
        body: FutureBuilder<Map<String, dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            final appts = s.data!['appts'] as List<dynamic>;
            final pays = (s.data!['pays'] as List<dynamic>).where((p) => p['voided'] != true).toList();
            final paidAppts = {for (final p in pays) txt(p['appointment_id'])};
            var total = 0.0;
            for (final p in pays) {
              total += amt(p['amount']);
            }
            return RefreshIndicator(
              onRefresh: () async => setState(() => f = load()),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.topRight, end: Alignment.bottomLeft),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    mat.Text(L('اللي اتحصل النهاردة', 'Collected today'), style: const TextStyle(color: Color(0xCCFFFFFF))),
                    mat.Text(money(total), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
                    mat.Text(L('${pays.length} تحصيل', '${pays.length} payments'), style: const TextStyle(color: Color(0xCCFFFFFF))),
                  ]),
                ),
                SectionTitle(L('حجوزات النهاردة', "Today's bookings")),
                if (appts.isEmpty) Empty(Icons.event_busy_outlined, L('مفيش حجوزات النهاردة', 'No bookings today')),
                for (final a in appts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ApptTile(
                      a: a,
                      showPatient: true,
                      actions: paidAppts.contains(txt(a['id']))
                          ? Row(children: [const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A), size: 20), const SizedBox(width: 6), mat.Text(L('اتحصل', 'Collected'), style: const TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.w700))])
                          : FilledButton.icon(
                              icon: const Icon(Icons.payments_rounded),
                              label: Text(L('تسجيل تحصيل', 'Record payment')),
                              onPressed: () async {
                                final p = a['patients'];
                                final ok = await showPaymentSheet(context, clinicId: widget.clinicId, patientId: p is Map ? txt(p['id']) : null, patientName: p is Map ? txt(p['full_name']) : '', appointmentId: txt(a['id']));
                                if (ok == true) setState(() => f = load());
                              },
                            ),
                    ),
                  ),
              ]),
            );
          },
        ),
      );
}

class StaffNewPayment extends StatefulWidget {
  final String clinicId;
  const StaffNewPayment({super.key, required this.clinicId});
  @override
  State<StaffNewPayment> createState() => _StaffNewPaymentState();
}

class _StaffNewPaymentState extends State<StaffNewPayment> {
  final q = TextEditingController();
  Future<List<dynamic>>? res;

  void search() {
    final t = q.text.trim();
    if (t.length < 2) {
      setState(() => res = null);
      return;
    }
    final safe = t.replaceAll(RegExp(r'[,()%]'), ' ');
    setState(() => res = sb.from('patients').select('id, full_name, phone').or('full_name.ilike.%' + safe + '%,phone.ilike.%' + safe + '%').limit(20).then((r) => List<dynamic>.from(r)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'تحصيل جديد'),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          mat.Text(L('ابحث عن المريض بالاسم أو التليفون، واضغط عليه.', 'Search the patient by name or phone, then tap.'), style: const TextStyle(color: kMuted)),
          const SizedBox(height: 10),
          TextField(controller: q, onChanged: (_) => search(), decoration: deco(L('اسم المريض أو التليفون', 'Patient name or phone'), Icons.search_rounded)),
          const SizedBox(height: 10),
          if (res != null)
            FutureBuilder<List<dynamic>>(
              future: res,
              builder: (c, s) {
                if (s.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
                if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
                final l = s.data!;
                if (l.isEmpty) return Empty(Icons.person_search_outlined, L('مفيش مريض بالاسم ده', 'No patient found'));
                return Column(children: [
                  for (final p in l)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Panel(
                        onTap: () => showPaymentSheet(context, clinicId: widget.clinicId, patientId: txt(p['id']), patientName: txt(p['full_name'])),
                        child: Row(children: [
                          Avatar(txt(p['full_name'])),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [mat.Text(txt(p['full_name']), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk)), mat.Text(txt(p['phone']), style: const TextStyle(color: kMuted, fontSize: 12.5))])),
                          const Icon(Icons.chevron_left_rounded, color: kMuted),
                        ]),
                      ),
                    ),
                ]);
              },
            ),
        ]),
      );
}

class MyPayments extends StatefulWidget {
  final String clinicId;
  const MyPayments({super.key, required this.clinicId});
  @override
  State<MyPayments> createState() => _MyPaymentsState();
}

class _MyPaymentsState extends State<MyPayments> {
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async {
    final n = DateTime.now();
    final r = await sb.from('payments').select('*, patients(full_name)').eq('received_by', sb.auth.currentUser!.id).gte('created_at', DateTime(n.year, n.month, 1).toUtc().toIso8601String()).order('created_at', ascending: false);
    return List<dynamic>.from(r);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'تحصيلاتي'),
        body: FutureBuilder<List<dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            final l = s.data!;
            var total = 0.0;
            for (final p in l) {
              if (p['voided'] != true) total += amt(p['amount']);
            }
            return RefreshIndicator(
              onRefresh: () async => setState(() => f = load()),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                Panel(child: Row(children: [mat.Text(L('الشهر ده', 'This month'), style: const TextStyle(fontWeight: FontWeight.w700)), const Spacer(), mat.Text(money(total), style: const TextStyle(fontWeight: FontWeight.w800, color: kPrimary, fontSize: 18))])),
                const SizedBox(height: 10),
                if (l.isEmpty) Empty(Icons.receipt_long_outlined, L('مفيش تحصيلات لسه', 'No payments yet')),
                for (final p in l) Padding(padding: const EdgeInsets.only(bottom: 8), child: PaymentRow(p)),
              ]),
            );
          },
        ),
      );
}

class PaymentRow extends StatelessWidget {
  final Map p;
  final Widget? trailing;
  const PaymentRow(this.p, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) {
    final voided = p['voided'] == true;
    final pt = p['patients'];
    return Panel(
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            mat.Text(pt is Map ? txt(pt['full_name']) : L('بدون مريض', 'No patient'), style: TextStyle(fontWeight: FontWeight.w700, color: voided ? kMuted : kInk, decoration: voided ? TextDecoration.lineThrough : null)),
            mat.Text(fmtDay(p['created_at']) + '  •  ' + fmtTime(p['created_at']) + '  •  ' + methodLabel(txt(p['method'])), style: const TextStyle(color: kMuted, fontSize: 12.5)),
            if (txt(p['note']).isNotEmpty) mat.Text(txt(p['note']), style: const TextStyle(color: kMuted, fontSize: 12.5)),
            if (voided) mat.Text(L('ملغي: ', 'Voided: ') + txt(p['void_reason']), style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12.5)),
          ]),
        ),
        mat.Text(money(p['amount']), style: TextStyle(fontWeight: FontWeight.w800, color: voided ? kMuted : const Color(0xFF16A34A), fontSize: 16)),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

// ---------- doctor ----------
class AccountsPage extends StatefulWidget {
  final Map clinic;
  const AccountsPage({super.key, required this.clinic});
  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
  String mode = 'day'; // day, month, year
  late Future<Map<String, dynamic>> f;

  DateTime get pStart => mode == 'day' ? DateTime(month.year, month.month, month.day) : mode == 'year' ? DateTime(month.year, 1, 1) : DateTime(month.year, month.month, 1);
  DateTime get pEnd => mode == 'day' ? DateTime(month.year, month.month, month.day + 1) : mode == 'year' ? DateTime(month.year + 1, 1, 1) : DateTime(month.year, month.month + 1, 1);
  String get pLabel => mode == 'day' ? DateFormat('EEEE d MMMM yyyy', loc).format(month) : mode == 'year' ? DateFormat('yyyy', loc).format(month) : DateFormat('MMMM yyyy', loc).format(month);
  String get pName => mode == 'day' ? L('اليوم ده', 'this day') : mode == 'year' ? L('السنة دي', 'this year') : L('الشهر ده', 'this month');
  @override
  void initState() {
    super.initState();
    f = load();
  }

  String get cid => widget.clinic['id'].toString();

  Future<Map<String, dynamic>> load() async {
    final s = pStart.toUtc().toIso8601String();
    final e = pEnd.toUtc().toIso8601String();
    final pays = List<dynamic>.from(await sb.from('payments').select('*, patients(full_name)').eq('clinic_id', cid).gte('created_at', s).lt('created_at', e).order('created_at', ascending: false));
    final sets = List<dynamic>.from(await sb.from('settlements').select().eq('clinic_id', cid).gte('created_at', s).lt('created_at', e).order('created_at', ascending: false));
    final done = List<dynamic>.from(await sb.from('appointments').select('id, starts_at, patients(full_name)').eq('clinic_id', cid).eq('status', 'completed').gte('starts_at', s).lt('starts_at', e).order('starts_at'));
    final vis = List<dynamic>.from(await sb.from('visits').select('appointment_id, fee, paid, patients(full_name)').eq('clinic_id', cid).gte('visit_date', s).lt('visit_date', e));
    final exps = List<dynamic>.from(await sb.from('clinic_expenses').select().eq('clinic_id', cid).gte('spent_on', isoDate(pStart)).lt('spent_on', isoDate(pEnd)).order('spent_on', ascending: false));
    final chg = List<dynamic>.from(await sb.from('patient_charges').select('*, patients(full_name)').eq('clinic_id', cid).gte('created_at', s).lt('created_at', e).order('created_at', ascending: false));
    final closing = await sb.from('month_closings').select().eq('clinic_id', cid).eq('month', monthKey(month)).maybeSingle();
    final names = await peopleNames(cid);
    return {'pays': pays, 'sets': sets, 'done': done, 'vis': vis, 'chg': chg, 'exps': exps, 'closing': closing, 'names': names};
  }

  Future<void> pickPeriod() async {
    final now = DateTime.now();
    if (mode == 'day') {
      final d = await showDatePicker(context: context, initialDate: month.isAfter(now) ? now : month, firstDate: DateTime(2020, 1, 1), lastDate: DateTime(now.year + 1, 12, 31), locale: Locale(gLang.value));
      if (d == null) return;
      setState(() {
        month = d;
        f = load();
      });
    } else if (mode == 'year') {
      final years = [for (int y = now.year + 1; y >= 2020; y--) y];
      final y = await showDialog<int>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(L('اختار السنة', 'Pick a year')),
          children: [for (final y in years) SimpleDialogOption(onPressed: () => Navigator.pop(ctx, y), child: mat.Text(y.toString(), style: TextStyle(fontSize: 18, fontWeight: y == month.year ? FontWeight.w900 : FontWeight.w500, color: y == month.year ? kPrimary : kInk)))],
        ),
      );
      if (y == null) return;
      setState(() {
        month = DateTime(y, 1, 1);
        f = load();
      });
    } else {
      var yy = month.year;
      final r = await showDialog<DateTime>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setD) => AlertDialog(
            title: Row(children: [
              IconButton(onPressed: () => setD(() => yy--), icon: const Icon(Icons.chevron_right_rounded)),
              Expanded(child: Center(child: mat.Text(yy.toString(), style: const TextStyle(fontWeight: FontWeight.w800)))),
              IconButton(onPressed: yy > now.year ? null : () => setD(() => yy++), icon: const Icon(Icons.chevron_left_rounded)),
            ]),
            content: SizedBox(
              width: 300,
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (int m = 1; m <= 12; m++)
                  ChoiceChip(
                    label: mat.Text(DateFormat('MMMM', loc).format(DateTime(2000, m, 1))),
                    selected: yy == month.year && m == month.month,
                    onSelected: (_) => Navigator.pop(ctx, DateTime(yy, m, 1)),
                  ),
              ]),
            ),
          ),
        ),
      );
      if (r == null) return;
      setState(() {
        month = r;
        f = load();
      });
    }
  }

  void reload() => setState(() => f = load());
  void shift(int d) => setState(() {
        month = mode == 'day' ? DateTime(month.year, month.month, month.day + d) : mode == 'year' ? DateTime(month.year + d, month.month, 1) : DateTime(month.year, month.month + d, 1);
        f = load();
      });

  Widget stat(String label, String value, Color c) => Expanded(child: Column(children: [mat.Text(value, style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 15)), mat.Text(label, style: const TextStyle(color: kMuted, fontSize: 11.5))]));

  Future<void> addExpense() async {
    final title = TextEditingController();
    final amount = TextEditingController();
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(L('مصروف جديد', 'New expense')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: deco(L('البيان (مثلاً: إيجار، مستهلكات)', 'What (rent, supplies)'), Icons.receipt_long_outlined)),
          const SizedBox(height: 10),
          TextField(controller: amount, keyboardType: TextInputType.number, decoration: deco(L('المبلغ', 'Amount'), Icons.payments_outlined)),
          const SizedBox(height: 10),
          TextField(controller: note, decoration: deco(L('ملاحظة (اختياري)', 'Note (optional)'), Icons.notes_rounded)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(L('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(L('حفظ', 'Save'))),
        ],
      ),
    );
    if (ok != true) return;
    final a = double.tryParse(amount.text.trim().replaceAll(',', '.')) ?? 0;
    if (title.text.trim().isEmpty || a <= 0) {
      if (mounted) toast(context, L('اكتب البيان والمبلغ صح', 'Enter a title and a valid amount'));
      return;
    }
    try {
      await sb.from('clinic_expenses').insert({'clinic_id': cid, 'title': title.text.trim(), 'amount': a, 'note': note.text.trim().isEmpty ? null : note.text.trim()});
      reload();
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    }
  }

  void showList(String title, List<String> lines) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            mat.Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: kInk)),
            const SizedBox(height: 10),
            Flexible(child: ListView(shrinkWrap: true, children: [for (final l in lines) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: mat.Text(l, style: const TextStyle(color: kInk, height: 1.4)))])),
          ]),
        ),
      ),
    );
  }

  Future<void> closeMonth(Map<String, dynamic> d, Map<String, Map<String, dynamic>> by) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('إقفال الحساب؟'),
        content: Text(L('بعد الإقفال مفيش إلغاء تحصيلات ولا تسجيل تسليمات للشهر ده. هيتحفظ كشف الحساب ويتطبع.', 'After closing, no payments can be voided and no hand-overs added for this month. The statement is saved and printed.')),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text('إقفال'))],
      ),
    );
    if (ok != true) return;
    final html = statementHtml(d, by);
    try {
      await sb.from('month_closings').insert({'clinic_id': cid, 'month': monthKey(month), 'summary': html});
      runJs("var w=window.open('','_blank'); if(w){w.document.write(" + jsonEncode(html) + "); w.document.close(); w.focus(); setTimeout(function(){w.print();},400);}");
      reload();
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    }
  }

  String statementHtml(Map<String, dynamic> d, Map<String, Map<String, dynamic>> by) {
    final names = d['names'] as Map<String, String>;
    final b = StringBuffer();
    for (final e in by.entries) {
      b.write('<tr><td>' + esc(names[e.key] ?? '?') + '</td><td>' + e.value['count'].toString() + '</td><td>' + money(e.value['total']) + '</td><td>' + money(e.value['cash']) + '</td><td>' + money(e.value['settled']) + '</td><td>' + money(amt(e.value['cash']) - amt(e.value['settled'])) + '</td></tr>');
    }
    var total = 0.0;
    for (final p in d['pays'] as List) {
      if (p['voided'] != true) total += amt(p['amount']);
    }
    return '<html dir="rtl" lang="ar"><head><meta charset="utf-8"><title>كشف حساب</title><style>body{font-family:Tahoma,Arial,sans-serif;margin:32px;color:#111}table{border-collapse:collapse;width:100%}td,th{border:1px solid #bbb;padding:8px;text-align:right}th{background:#eef2ff}</style></head><body>' +
        '<h2>' + esc(gClinicName) + '</h2><h3>كشف حساب شهر ' + monthKey(month) + '</h3><p>إجمالي التحصيل: <b>' + money(total) + '</b></p>' +
        '<table><tr><th>السكرتيرة</th><th>عدد التحصيلات</th><th>الإجمالي</th><th>الكاش</th><th>اللي اتسلّم</th><th>المتبقي</th></tr>' + b.toString() + '</table></body></html>';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'الحسابات'),
        body: FutureBuilder<Map<String, dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            final d = s.data!;
            final names = d['names'] as Map<String, String>;
            final pays = d['pays'] as List<dynamic>;
            final sets = d['sets'] as List<dynamic>;
            final closed = mode == 'month' && d['closing'] != null;
            final live = pays.where((p) => p['voided'] != true).toList();
            // ignore: unused_local_variable
            var total = 0.0, cash = 0.0, wallets = 0.0;
            final by = <String, Map<String, dynamic>>{};
            for (final p in live) {
              final a = amt(p['amount']);
              total += a;
              final isCash = txt(p['method']) == 'cash';
              if (isCash) {
                cash += a;
              } else {
                wallets += a;
              }
              final k = txt(p['received_by']);
              final m = by.putIfAbsent(k, () => {'count': 0, 'total': 0.0, 'cash': 0.0, 'settled': 0.0});
              m['count'] = (m['count'] as int) + 1;
              m['total'] = amt(m['total']) + a;
              if (isCash) m['cash'] = amt(m['cash']) + a;
            }
            for (final x in sets) {
              final m = by.putIfAbsent(txt(x['secretary_id']), () => {'count': 0, 'total': 0.0, 'cash': 0.0, 'settled': 0.0});
              m['settled'] = amt(m['settled']) + amt(x['amount']);
            }
            // needs review
            final paidAppt = {for (final p in live) txt(p['appointment_id'])};
            final noPay = (d['done'] as List).where((a) => !paidAppt.contains(txt(a['id']))).toList();
            final fees = {for (final v in d['vis'] as List) txt(v['appointment_id']): amt(v['fee'])};
            final under = live.where((p) => p['appointment_id'] != null && (fees[txt(p['appointment_id'])] ?? 0) > amt(p['amount'])).toList();
            final voided = pays.where((p) => p['voided'] == true).toList();
            // One source of truth. Visits: what was actually paid (partial payments count only what was paid).
            // A visit that has a secretary payment is counted through that payment, once. Charges: procedures / items.
            final visList = d['vis'] as List<dynamic>;
            final chgList = d['chg'] as List<dynamic>;
            final payAppts = {for (final p in live) txt(p['appointment_id'])};
            var paidVisits = 0.0, unpaidVisits = 0.0, extraPays = 0.0, chgPaid = 0.0, chgOwed = 0.0;
            final unpaidList = <String>[];
            for (final v in visList) {
              if (payAppts.contains(txt(v['appointment_id']))) continue;
              paidVisits += vPaid(v);
              final ow = vOwed(v);
              if (ow > 0) {
                unpaidVisits += ow;
                unpaidList.add((v['patients'] is Map ? txt(v['patients']['full_name']) : '') + '  •  ' + L('كشف: باقي ', 'Visit: owes ') + money(ow));
              }
            }
            for (final p in live) {
              extraPays += amt(p['amount']);
            }
            for (final c2 in chgList) {
              final pdv = amt(c2['paid_amount']);
              chgPaid += pdv;
              final ow = amt(c2['amount']) - pdv;
              if (ow > 0.001) {
                chgOwed += ow;
                unpaidList.add((c2['patients'] is Map ? txt(c2['patients']['full_name']) : '') + '  •  ' + txt(c2['title']) + L(': باقي ', ': owes ') + money(ow));
              }
            }
            unpaidVisits += chgOwed;
            final income = paidVisits + extraPays + chgPaid;
            final exps = d['exps'] as List<dynamic>;
            var expTotal = 0.0;
            for (final x in exps) {
              expTotal += amt(x['amount']);
            }
            Widget review(String label, int n, Color col, VoidCallback onTap) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(onTap: n == 0 ? null : onTap, child: Row(children: [
                    Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: col.withAlpha(30), borderRadius: BorderRadius.circular(12)), child: mat.Text(label, style: TextStyle(color: col, fontWeight: FontWeight.w700, fontSize: 12.5))),
                    const Spacer(),
                    mat.Text(n.toString(), style: TextStyle(fontWeight: FontWeight.w800, color: n == 0 ? kMuted : kInk, fontSize: 16)),
                    if (n > 0) const Icon(Icons.chevron_left_rounded, color: kMuted),
                  ])),
                );
            return RefreshIndicator(
              onRefresh: () async => reload(),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (final m in const ['day', 'month', 'year'])
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: mat.Text(m == 'day' ? L('يوم', 'Day') : m == 'month' ? L('شهر', 'Month') : L('سنة', 'Year')),
                          selected: mode == m,
                          onSelected: (_) => setState(() {
                            mode = m;
                            f = load();
                          }),
                        ),
                      ),
                    TextButton(
                      onPressed: () => setState(() {
                        month = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
                        f = load();
                      }),
                      child: mat.Text(L('النهاردة', 'Today')),
                    ),
                  ]),
                ),
                Row(children: [
                  IconButton(onPressed: () => shift(-1), icon: const Icon(Icons.chevron_right_rounded)),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: pickPeriod,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: kLine)),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.calendar_month_rounded, color: kPrimary, size: 20),
                          const SizedBox(width: 8),
                          Flexible(child: mat.Text(pLabel, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk))),
                        ]),
                      ),
                    ),
                  ),
                  IconButton(onPressed: () => shift(1), icon: const Icon(Icons.chevron_left_rounded)),
                ]),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.topRight, end: Alignment.bottomLeft), boxShadow: const [BoxShadow(color: Color(0x331E40AF), blurRadius: 18, offset: Offset(0, 8))]),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    mat.Text(L('إجمالي اللي دخل العيادة', 'Total received by the clinic'), style: const TextStyle(color: Color(0xCCFFFFFF))),
                    mat.Text(money(income), style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
                    mat.Text(L('كشوفات ${money(paidVisits)}  •  عمليات ورسوم ${money(chgPaid)}  •  تحصيلات السكرتارية ${money(extraPays)}', 'Visits ${money(paidVisits)}  •  procedures & charges ${money(chgPaid)}  •  secretary payments ${money(extraPays)}'), style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13)),
                    if (closed) Padding(padding: const EdgeInsets.only(top: 8), child: mat.Text(L('🔒 الشهر مقفل', '🔒 Month closed'), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                  ]),
                ),
                const SizedBox(height: 10),
                Panel(
                  child: Row(children: [
                    stat(L('محصّل', 'Collected'), money(income), const Color(0xFF16A34A)),
                    stat(L('لم يُحصّل', 'Unpaid'), money(unpaidVisits), const Color(0xFFDC2626)),
                    stat(L('المصاريف', 'Expenses'), money(expTotal), const Color(0xFFB45309)),
                    stat(L('الصافي', 'Net'), money(income - expTotal), kPrimaryDark),
                  ]),
                ),
                const SizedBox(height: 8),
                review(L('لم يُحصّل (كشوفات وعمليات)', 'Not collected (visits & charges)'), unpaidList.length, const Color(0xFFDC2626), () => showList(L('لم يُحصّل', 'Not collected'), unpaidList)),
                SectionTitle(L('المصاريف', 'Expenses')),
                if (exps.isEmpty) Empty(Icons.receipt_long_outlined, L('مفيش مصاريف في الفترة دي', 'No expenses in this period')),
                for (final x in exps.take(10))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Panel(
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            mat.Text(txt(x['title']), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                            mat.Text(fmtDay(x['spent_on']) + (txt(x['note']).isEmpty ? '' : '  •  ' + txt(x['note'])), style: const TextStyle(color: kMuted, fontSize: 12.5)),
                          ]),
                        ),
                        mat.Text(money(x['amount']), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFB45309))),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                          onPressed: () async {
                            await sb.from('clinic_expenses').delete().eq('id', x['id']);
                            reload();
                          },
                        ),
                      ]),
                    ),
                  ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                  onPressed: addExpense,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(L('إضافة مصروف', 'Add expense')),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: const Color(0xFFECFDF3), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF86EFAC))),
                  child: Row(children: [
                    const Icon(Icons.inventory_2_rounded, color: Color(0xFF16A34A), size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        mat.Text(L('في الدرج (كاش)', 'In the drawer (cash)'), style: const TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 15)),
                        mat.Text(L('اللي دخل ناقص المحافظ والمصاريف', 'Income minus wallets and expenses'), style: const TextStyle(color: kMuted, fontSize: 12)),
                      ]),
                    ),
                    mat.Text(money(income - wallets - expTotal), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Color(0xFF16A34A))),
                  ]),
                ),
                SectionTitle(L('حسب السكرتيرة', 'By secretary')),
                if (by.isEmpty) Empty(Icons.groups_outlined, L('مفيش تحصيلات في الشهر ده', 'No payments this month')),
                for (final e in by.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      onTap: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => SecretaryAccountPage(clinicId: cid, userId: e.key, name: names[e.key] ?? '?', month: DateTime(month.year, month.month, 1), closed: closed)));
                        reload();
                      },
                      child: Column(children: [
                        Row(children: [
                          Avatar(names[e.key] ?? '?'),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [mat.Text(names[e.key] ?? '?', style: const TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 16)), mat.Text(L('${e.value['count']} تحصيل', '${e.value['count']} payments'), style: const TextStyle(color: kMuted, fontSize: 12.5))])),
                          mat.Text(money(e.value['total']), style: const TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 17)),
                          const Icon(Icons.chevron_left_rounded, color: kMuted),
                        ]),
                        const Divider(height: 18, color: kLine),
                        Row(children: [
                          stat(L('كاش', 'Cash'), money(e.value['cash']), kInk),
                          stat(L('اتسلّم', 'Handed over'), money(e.value['settled']), const Color(0xFF16A34A)),
                          stat(L('المتبقي', 'Remaining'), money(amt(e.value['cash']) - amt(e.value['settled'])), amt(e.value['cash']) - amt(e.value['settled']) > 0.5 ? const Color(0xFFDC2626) : const Color(0xFF16A34A)),
                        ]),
                      ]),
                    ),
                  ),
                SectionTitle(L('يحتاج مراجعة', 'Needs review')),
                review(L('كشف اتم من غير تحصيل', 'Completed visit with no payment'), noPay.length, const Color(0xFFDC2626), () => showList(L('كشوفات من غير تحصيل', 'Visits with no payment'), [for (final a in noPay) fmtDay(a['starts_at']) + '  •  ' + (a['patients'] is Map ? txt(a['patients']['full_name']) : '')])),
                review(L('مبلغ أقل من سعر الكشف المسجل', 'Paid less than the recorded visit fee'), under.length, const Color(0xFFB45309), () => showList(L('مبالغ أقل من المسجل', 'Paid less than recorded'), [for (final p in under) (p['patients'] is Map ? txt(p['patients']['full_name']) : '') + '  •  ' + money(p['amount']) + L(' بدل ', ' instead of ') + money(fees[txt(p['appointment_id'])])])),
                review(L('تحصيلات ملغية', 'Voided payments'), voided.length, const Color(0xFFDC2626), () => showList(L('التحصيلات الملغية', 'Voided payments'), [for (final p in voided) (names[txt(p['received_by'])] ?? '') + '  •  ' + money(p['amount']) + '  •  ' + txt(p['void_reason'])])),
                const SizedBox(height: 14),
                if (mode == 'month' && !closed && by.isNotEmpty)
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: kPrimary, minimumSize: const Size.fromHeight(52)),
                    onPressed: () => closeMonth(d, by),
                    icon: const Icon(Icons.lock_rounded),
                    label: Text(L('إقفال الحساب وطباعة الكشف', 'Close month and print statement'), style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
              ]),
            );
          },
        ),
      );
}

class SecretaryAccountPage extends StatefulWidget {
  final String clinicId, userId, name;
  final DateTime month;
  final bool closed;
  const SecretaryAccountPage({super.key, required this.clinicId, required this.userId, required this.name, required this.month, required this.closed});
  @override
  State<SecretaryAccountPage> createState() => _SecretaryAccountPageState();
}

class _SecretaryAccountPageState extends State<SecretaryAccountPage> {
  late Future<Map<String, dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<Map<String, dynamic>> load() async {
    final s = widget.month.toUtc().toIso8601String();
    final e = DateTime(widget.month.year, widget.month.month + 1, 1).toUtc().toIso8601String();
    final pays = List<dynamic>.from(await sb.from('payments').select('*, patients(full_name)').eq('clinic_id', widget.clinicId).eq('received_by', widget.userId).gte('created_at', s).lt('created_at', e).order('created_at', ascending: false));
    final sets = List<dynamic>.from(await sb.from('settlements').select().eq('clinic_id', widget.clinicId).eq('secretary_id', widget.userId).gte('created_at', s).lt('created_at', e).order('created_at', ascending: false));
    return {'pays': pays, 'sets': sets};
  }

  void reload() => setState(() => f = load());

  Future<void> addSettlement() async {
    final a = TextEditingController(), n = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(L('تسجيل تسليم', 'Record hand-over')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: a, keyboardType: TextInputType.number, decoration: deco(L('المبلغ اللي استلمته منها', 'Amount you received from her'), Icons.payments_rounded)),
          const SizedBox(height: 10),
          TextField(controller: n, decoration: deco(L('ملاحظة (اختياري)', 'Note (optional)'), Icons.notes_rounded)),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text('حفظ'))],
      ),
    );
    if (ok != true) return;
    final v = double.tryParse(_latin(a.text.trim()).replaceAll(',', '.')) ?? 0;
    if (v <= 0) return;
    try {
      await sb.from('settlements').insert({'clinic_id': widget.clinicId, 'secretary_id': widget.userId, 'amount': v, 'note': n.text.trim().isEmpty ? null : n.text.trim()});
      reload();
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    }
  }

  Future<void> voidPayment(Map p) async {
    final r = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(L('إلغاء التحصيل؟', 'Void this payment?')),
        content: TextField(controller: r, decoration: deco(L('السبب (لازم)', 'Reason (required)'), Icons.edit_note_rounded)),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('لا')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(L('إلغاء التحصيل', 'Void')))],
      ),
    );
    if (ok != true || r.text.trim().isEmpty) return;
    try {
      await sb.from('payments').update({'voided': true, 'void_reason': r.text.trim(), 'voided_by': sb.auth.currentUser!.id, 'voided_at': DateTime.now().toUtc().toIso8601String()}).eq('id', p['id']);
      reload();
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(L('محاسبة ', 'Account: ') + widget.name, style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
        body: FutureBuilder<Map<String, dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            final pays = s.data!['pays'] as List<dynamic>;
            final sets = s.data!['sets'] as List<dynamic>;
            var cash = 0.0, wallets = 0.0, settled = 0.0;
            for (final p in pays) {
              if (p['voided'] == true) continue;
              if (txt(p['method']) == 'cash') {
                cash += amt(p['amount']);
              } else {
                wallets += amt(p['amount']);
              }
            }
            for (final x in sets) {
              settled += amt(x['amount']);
            }
            final diff = cash - settled;
            Widget line(String l, String v, {Color? col, bool bold = false}) => Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [mat.Text(l, style: TextStyle(color: bold ? kInk : kMuted, fontWeight: bold ? FontWeight.w700 : FontWeight.w500)), const Spacer(), mat.Text(v, style: TextStyle(fontWeight: FontWeight.w800, color: col ?? kInk))]));
            return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
              Panel(child: Column(children: [
                line(L('المفروض تسلّم (كاش)', 'Should hand over (cash)'), money(cash), bold: true),
                line(L('محافظ إلكترونية (مش مطلوب تسليمها)', 'E-wallets (no hand-over needed)'), money(wallets)),
                const Divider(color: kLine),
                line(L('اللي اتسلّم فعلا', 'Handed over'), money(settled), col: const Color(0xFF16A34A), bold: true),
                line(L('الفرق', 'Difference'), money(diff), col: diff > 0.5 ? const Color(0xFFDC2626) : const Color(0xFF16A34A), bold: true),
              ])),
              SectionTitle(L('دفعات التسليم', 'Hand-overs')),
              if (sets.isEmpty) Empty(Icons.savings_outlined, L('مفيش تسليمات لسه', 'No hand-overs yet')),
              for (final x in sets)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: Panel(child: Row(children: [mat.Text(fmtDay(x['created_at']), style: const TextStyle(fontWeight: FontWeight.w600)), if (txt(x['note']).isNotEmpty) mat.Text('  •  ' + txt(x['note']), style: const TextStyle(color: kMuted)), const Spacer(), mat.Text('+' + money(x['amount']), style: const TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.w800))]))),
              if (!widget.closed) OutlinedButton.icon(onPressed: addSettlement, icon: const Icon(Icons.add_rounded), label: Text(L('تسجيل تسليم جديد', 'Record a hand-over'))),
              SectionTitle(L('التحصيلات (${pays.length})', 'Payments (${pays.length})')),
              for (final p in pays)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PaymentRow(p, trailing: (p['voided'] == true || widget.closed) ? null : IconButton(tooltip: L('إلغاء', 'Void'), icon: const Icon(Icons.block_rounded, color: Color(0xFFDC2626)), onPressed: () => voidPayment(p))),
                ),
            ]);
          },
        ),
      );
}

class StaffPage extends StatefulWidget {
  final Map clinic;
  const StaffPage({super.key, required this.clinic});
  @override
  State<StaffPage> createState() => _StaffPageState();
}

class _StaffPageState extends State<StaffPage> {
  late Future<List<dynamic>> f;
  final phone = TextEditingController();
  bool busy = false;
  String get cid => widget.clinic['id'].toString();
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async => List<dynamic>.from(await sb.rpc('clinic_people', params: {'p_clinic': cid}) as List).where((x) => x['o_role'] == 'staff').toList();

  Future<void> add() async {
    if (phone.text.trim().isEmpty) return;
    setState(() => busy = true);
    try {
      final n = await sb.rpc('add_staff_by_phone', params: {'p_clinic': cid, 'p_phone': normPhone(phone.text)});
      phone.clear();
      if (mounted) toast(context, L('اتضافت: ', 'Added: ') + txt(n));
      setState(() => f = load());
    } catch (e) {
      if (mounted) toast(context, e.toString().contains('no account') ? L('مفيش حساب بالرقم ده. لازم تسجل حساب في التطبيق الأول.', 'No account with this phone. She must sign up in the app first.') : L('حصل خطأ: ', 'Error: ') + e.toString());
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(L('السكرتارية', 'Secretaries'), style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          Panel(
            color: const Color(0xFFEFF4FF),
            child: mat.Text(L('السكرتيرة تسجل حساب في التطبيق الأول (زي أي مريض برقم تليفونها)، وبعدين اكتب رقمها هنا. هتشوف الحجوزات وتسجل التحصيل بس، ومش هتشوف الملفات الطبية.', 'The secretary first signs up in the app with her phone, then enter her number here. She sees bookings and records payments only, not medical records.'), style: const TextStyle(color: kInk, height: 1.5)),
          ),
          const SizedBox(height: 12),
          Panel(child: Column(children: [
            TextField(controller: phone, keyboardType: TextInputType.phone, decoration: deco(L('رقم تليفون السكرتيرة', "Secretary's phone"), Icons.phone_rounded)),
            const SizedBox(height: 10),
            FilledButton(style: FilledButton.styleFrom(backgroundColor: kPrimary, minimumSize: const Size.fromHeight(48)), onPressed: busy ? null : add, child: Text(L('إضافة سكرتيرة', 'Add secretary'))),
          ])),
          SectionTitle(L('السكرتارية الحالية', 'Current secretaries')),
          FutureBuilder<List<dynamic>>(
            future: f,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
              if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
              final l = s.data!;
              if (l.isEmpty) return Empty(Icons.groups_outlined, L('مفيش سكرتارية لسه', 'No secretaries yet'));
              return Column(children: [
                for (final x in l)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Panel(child: Row(children: [
                      Avatar(txt(x['o_name'])),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [mat.Text(txt(x['o_name']), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk)), mat.Text(txt(x['o_phone']), style: const TextStyle(color: kMuted, fontSize: 12.5))])),
                      IconButton(
                        icon: const Icon(Icons.person_remove_rounded, color: Color(0xFFDC2626)),
                        onPressed: () async {
                          await sb.rpc('remove_staff', params: {'p_clinic': cid, 'p_user': x['o_user']});
                          setState(() => f = load());
                        },
                      ),
                    ])),
                  ),
              ]);
            },
          ),
        ]),
      );
}

// =================== DOCTOR ===================
// =================== NEW IN v17: left sidebar + audit log + debts + reports ===================
class SideItem {
  final String id;
  final IconData icon;
  final String ar, en;
  final bool soon;
  const SideItem(this.id, this.icon, this.ar, this.en, {this.soon = false});
}

const kSideItems = <SideItem>[
  SideItem('today', Icons.dashboard_rounded, 'النهاردة', 'Today'),
  SideItem('appts', Icons.calendar_month_rounded, 'المواعيد', 'Appointments'),
  SideItem('patients', Icons.groups_rounded, 'المرضى', 'Patients'),
  SideItem('follow', Icons.update_rounded, 'متابعات', 'Follow-ups'),
  SideItem('accounts', Icons.account_balance_wallet_rounded, 'الحسابات', 'Accounts'),
  SideItem('debts', Icons.request_quote_rounded, 'مديونيات المرضى', 'Patient debts'),
  SideItem('reports', Icons.bar_chart_rounded, 'التقارير وتصدير Excel', 'Reports & Excel'),
  SideItem('audit', Icons.history_rounded, 'سجل التعديلات', 'Audit log'),
  SideItem('teeth', Icons.healing_rounded, 'خريطة الأسنان وخطط العلاج', 'Tooth chart & plans', soon: true),
  SideItem('files', Icons.attach_file_rounded, 'مرفقات وأشعة', 'Attachments & X-rays', soon: true),
  SideItem('stock', Icons.inventory_2_rounded, 'المخزون والمشتريات', 'Inventory', soon: true),
  SideItem('secretary', Icons.badge_rounded, 'حساب السكرتيرة', 'Secretary account', soon: true),
];

class DoctorShell extends StatefulWidget {
  final Map clinic;
  const DoctorShell({super.key, required this.clinic});
  @override
  State<DoctorShell> createState() => _DoctorShellState();
}

class _DoctorShellState extends State<DoctorShell> {
  String cur = 'today';
  bool open = false;
  static const navIds = ['today', 'appts', 'patients', 'accounts'];

  String get cid => widget.clinic['id'].toString();

  Widget page(String id) {
    switch (id) {
      case 'today':
        return DoctorToday(clinic: widget.clinic);
      case 'appts':
        return const DoctorAppointments();
      case 'patients':
        return PatientsTab(clinicId: cid);
      case 'follow':
        return const FollowUps();
      case 'accounts':
        return AccountsPage(clinic: widget.clinic);
      case 'debts':
        return DebtsPage(clinicId: cid);
      case 'reports':
        return ReportsPage(clinicId: cid);
      case 'audit':
        return AuditPage(clinicId: cid);
      default:
        final it = kSideItems.firstWhere((x) => x.id == id);
        return SoonPage(item: it);
    }
  }

  void pick(String id) => setState(() {
        cur = id;
        open = false;
      });

  Widget sidebar(TextDirection textDir, {required bool overlay}) => Directionality(
        textDirection: textDir,
        child: Material(
          color: Colors.white,
          elevation: overlay ? 16 : 0,
          child: Container(
            width: 270,
            decoration: const BoxDecoration(border: Border(right: BorderSide(color: kLine))),
            child: SafeArea(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(children: [
                    const ClipOval(child: LogoMark(size: 44)),
                    const SizedBox(width: 10),
                    Expanded(child: mat.Text(txt(widget.clinic['name']).isEmpty ? L('العيادة', 'Clinic') : txt(widget.clinic['name']), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk))),
                    if (overlay) IconButton(onPressed: () => setState(() => open = false), icon: const Icon(Icons.close_rounded)),
                  ]),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10), children: [
                    for (final it in kSideItems) ...[
                      if (it.id == 'debts' || it.id == 'teeth') const Padding(padding: EdgeInsets.symmetric(vertical: 6, horizontal: 6), child: Divider(height: 1)),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Material(
                          color: cur == it.id ? kPrimary.withAlpha(24) : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => pick(it.id),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              child: Row(children: [
                                Icon(it.icon, size: 22, color: cur == it.id ? kPrimary : kMuted),
                                const SizedBox(width: 12),
                                Expanded(child: mat.Text(L(it.ar, it.en), style: TextStyle(fontSize: 14.5, fontWeight: cur == it.id ? FontWeight.w800 : FontWeight.w600, color: cur == it.id ? kPrimary : kInk))),
                                if (it.soon) Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(8)), child: mat.Text(L('قريباً', 'Soon'), style: const TextStyle(fontSize: 11, color: kAmber, fontWeight: FontWeight.w700))),
                              ]),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ]),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(children: [
                    const LangToggle(),
                    const Spacer(),
                    IconButton(tooltip: L('الإعدادات', 'Settings'), icon: const Icon(Icons.settings_rounded), onPressed: () {
                      setState(() => open = false);
                      Navigator.push(context, MaterialPageRoute(builder: (_) => DoctorSettingsPage(clinic: widget.clinic)));
                    }),
                    logoutButton(context),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final dir = Directionality.of(context);
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 900;
      final content = KeyedSubtree(key: ValueKey(cur), child: page(cur));
      if (wide) {
        return Scaffold(
          body: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(children: [
              sidebar(dir, overlay: false),
              Expanded(child: Directionality(textDirection: dir, child: content)),
            ]),
          ),
        );
      }
      final navIndex = navIds.contains(cur) ? navIds.indexOf(cur) : 4;
      return Scaffold(
        body: Stack(children: [
          Positioned.fill(child: content),
          if (open) Positioned.fill(child: GestureDetector(onTap: () => setState(() => open = false), child: Container(color: Colors.black38))),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            left: open ? 0 : -290,
            top: 0,
            bottom: 0,
            width: 270,
            child: sidebar(dir, overlay: true),
          ),
        ]),
        bottomNavigationBar: NotchNav(
          index: navIndex,
          onTap: (v) {
            if (v == 4) {
              setState(() => open = true);
            } else {
              pick(navIds[v]);
            }
          },
          items: [
            NavItem(Icons.dashboard_rounded, L('النهاردة', 'Today')),
            NavItem(Icons.calendar_month_rounded, L('المواعيد', 'Appts')),
            NavItem(Icons.groups_rounded, L('المرضى', 'Patients')),
            NavItem(Icons.account_balance_wallet_rounded, L('الحسابات', 'Accounts')),
            NavItem(Icons.menu_rounded, L('القائمة', 'Menu')),
          ],
        ),
      );
    });
  }
}

Widget pageHeader(String title, {List<Widget> actions = const []}) => SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
        child: Row(children: [
          Expanded(child: mat.Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: kInk))),
          ...actions,
        ]),
      ),
    );

class SoonPage extends StatelessWidget {
  final SideItem item;
  const SoonPage({super.key, required this.item});
  @override
  Widget build(BuildContext context) => Column(children: [
        pageHeader(L(item.ar, item.en)),
        Expanded(child: Empty(item.icon, L('الشاشة دي جاية في نسخة جاية.', 'This screen arrives in an upcoming version.'))),
      ]);
}

// ---------- audit log ----------
const _auditTables = {
  'visits': ['الكشوفات', 'Visits'],
  'patient_charges': ['حسابات المرضى', 'Patient charges'],
  'clinic_expenses': ['المصروفات', 'Expenses'],
  'payments': ['مدفوعات السكرتارية', 'Secretary payments'],
  'appointments': ['المواعيد', 'Appointments'],
  'settlements': ['التسليم للدكتور', 'Hand-overs'],
};
const _auditFields = {
  'title': ['البيان', 'Item'],
  'amount': ['المبلغ', 'Amount'],
  'fee': ['سعر الكشف', 'Fee'],
  'paid_amount': ['المدفوع', 'Paid'],
  'paid': ['مدفوع', 'Paid'],
  'status': ['الحالة', 'Status'],
  'diagnosis': ['التشخيص', 'Diagnosis'],
  'complaint': ['الشكوى', 'Complaint'],
  'notes': ['ملاحظات', 'Notes'],
  'note': ['ملاحظة', 'Note'],
  'starts_at': ['الميعاد', 'Time'],
  'method': ['الطريقة', 'Method'],
  'voided': ['ملغي', 'Voided'],
  'kind': ['النوع', 'Type'],
};

String _auditVal(String k, dynamic v) {
  if (v == null) return '-';
  if (k == 'starts_at') return fmtFull(v);
  if (v is bool) return v ? L('أيوه', 'yes') : L('لا', 'no');
  if (k == 'amount' || k == 'fee' || k == 'paid_amount') return money(v);
  final s = txt(v);
  return s.length > 40 ? s.substring(0, 40) + '…' : s;
}

class AuditPage extends StatefulWidget {
  final String clinicId;
  const AuditPage({super.key, required this.clinicId});
  @override
  State<AuditPage> createState() => _AuditPageState();
}

class _AuditPageState extends State<AuditPage> {
  String filter = 'all';
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async {
    var q = sb.from('audit_log').select().eq('clinic_id', widget.clinicId);
    if (filter != 'all') q = q.eq('table_name', filter);
    return List<dynamic>.from(await q.order('created_at', ascending: false).limit(200));
  }

  String detail(Map r) {
    final act = r['action'].toString();
    final o = r['old_data'] is Map ? r['old_data'] as Map : <String, dynamic>{};
    final n = r['new_data'] is Map ? r['new_data'] as Map : <String, dynamic>{};
    final parts = <String>[];
    if (act == 'UPDATE') {
      for (final k in _auditFields.keys) {
        if (n.containsKey(k) && txt(o[k]) != txt(n[k])) {
          parts.add(L(_auditFields[k]![0], _auditFields[k]![1]) + ': ' + _auditVal(k, o[k]) + ' ← ' + _auditVal(k, n[k]));
        }
      }
    } else {
      final src = act == 'INSERT' ? n : o;
      for (final k in ['title', 'amount', 'fee', 'paid_amount', 'status', 'kind', 'method', 'starts_at', 'diagnosis']) {
        if (src[k] != null && txt(src[k]).isNotEmpty) parts.add(L(_auditFields[k]![0], _auditFields[k]![1]) + ': ' + _auditVal(k, src[k]));
      }
    }
    return parts.take(5).join('  •  ');
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        pageHeader(L('سجل التعديلات', 'Audit log'), actions: [IconButton(onPressed: () => setState(() => f = load()), icon: const Icon(Icons.refresh_rounded))]),
        SizedBox(
          height: 46,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
            for (final e in [MapEntry('all', ['الكل', 'All']), ..._auditTables.entries])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: ChoiceChip(
                  label: mat.Text(L(e.value[0], e.value[1])),
                  selected: filter == e.key,
                  onSelected: (_) => setState(() {
                    filter = e.key;
                    f = load();
                  }),
                ),
              ),
          ]),
        ),
        Expanded(
          child: FutureBuilder<List<dynamic>>(
            future: f,
            builder: (context, s) {
              if (s.hasError) return Empty(Icons.error_outline, L('السجل مش جاهز. شغّل ملف SQL بتاع النسخة دي الأول.', 'Log not ready. Run this version\'s SQL file first.'));
              if (!s.hasData) return const Center(child: CircularProgressIndicator());
              final rows = s.data!;
              if (rows.isEmpty) return Empty(Icons.history_rounded, L('مفيش تعديلات مسجلة لسه. أي تعديل من دلوقتي هيظهر هنا.', 'No changes recorded yet. Any change from now on shows here.'));
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: rows.length,
                itemBuilder: (_, i) {
                  final r = rows[i] as Map;
                  final act = r['action'].toString();
                  final color = act == 'INSERT' ? const Color(0xFF16A34A) : act == 'DELETE' ? const Color(0xFFDC2626) : kPrimary;
                  final label = act == 'INSERT' ? L('إضافة', 'Added') : act == 'DELETE' ? L('حذف', 'Deleted') : L('تعديل', 'Edited');
                  final tn = _auditTables[r['table_name']];
                  final who = txt(r['actor_email']).isEmpty ? L('النظام', 'System') : txt(r['actor_email']);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3), decoration: BoxDecoration(color: color.withAlpha(28), borderRadius: BorderRadius.circular(10)), child: mat.Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12.5))),
                          const SizedBox(width: 8),
                          Expanded(child: mat.Text(tn == null ? txt(r['table_name']) : L(tn[0], tn[1]), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk))),
                          mat.Text(fmtFull(r['created_at']), style: const TextStyle(color: kMuted, fontSize: 11.5)),
                        ]),
                        const SizedBox(height: 6),
                        mat.Text(L('بواسطة: ', 'By: ') + who, style: const TextStyle(color: kMuted, fontSize: 12.5)),
                        if (detail(r).isNotEmpty) ...[const SizedBox(height: 4), mat.Text(detail(r), style: const TextStyle(color: kInk, fontSize: 13.5, height: 1.5))],
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]);
}

// ---------- patient debts ----------
String waPhone(String p) {
  final d = p.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('20')) return d;
  if (d.startsWith('0')) return '2' + d;
  return d;
}

class DebtsPage extends StatefulWidget {
  final String clinicId;
  const DebtsPage({super.key, required this.clinicId});
  @override
  State<DebtsPage> createState() => _DebtsPageState();
}

class _DebtsPageState extends State<DebtsPage> {
  late Future<List<Map<String, dynamic>>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<Map<String, dynamic>>> load() async {
    final vis = List<dynamic>.from(await sb.from('visits').select('appointment_id, fee, paid, paid_amount, patient_id, patients(full_name, phone)').eq('clinic_id', widget.clinicId));
    final chg = List<dynamic>.from(await sb.from('patient_charges').select('amount, paid_amount, patient_id, patients(full_name, phone)').eq('clinic_id', widget.clinicId));
    final pays = List<dynamic>.from(await sb.from('payments').select('appointment_id, amount, voided').eq('clinic_id', widget.clinicId));
    final byAppt = <String, double>{};
    for (final p in pays) {
      if (p['voided'] == true || p['appointment_id'] == null) continue;
      byAppt[txt(p['appointment_id'])] = (byAppt[txt(p['appointment_id'])] ?? 0) + amt(p['amount']);
    }
    final m = <String, Map<String, dynamic>>{};
    Map<String, dynamic> slot(dynamic pid, dynamic pat) => m.putIfAbsent(txt(pid), () => {'id': txt(pid), 'name': pat is Map ? txt(pat['full_name']) : '', 'phone': pat is Map ? txt(pat['phone']) : '', 'owed': 0.0, 'items': 0});
    for (final v in vis) {
      final fee = amt(v['fee']);
      final sp = byAppt[txt(v['appointment_id'])];
      final paid = sp != null ? sp : vPaid(v);
      final o = fee - paid;
      if (o > 0.009) {
        final s = slot(v['patient_id'], v['patients']);
        s['owed'] = (s['owed'] as double) + o;
        s['items'] = (s['items'] as int) + 1;
      }
    }
    for (final c in chg) {
      final o = amt(c['amount']) - amt(c['paid_amount']);
      if (o > 0.009) {
        final s = slot(c['patient_id'], c['patients']);
        s['owed'] = (s['owed'] as double) + o;
        s['items'] = (s['items'] as int) + 1;
      }
    }
    final list = m.values.toList();
    list.sort((a, b) => (b['owed'] as double).compareTo(a['owed'] as double));
    return list;
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        pageHeader(L('مديونيات المرضى', 'Patient debts'), actions: [IconButton(onPressed: () => setState(() => f = load()), icon: const Icon(Icons.refresh_rounded))]),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: f,
            builder: (context, s) {
              if (s.hasError) return Empty(Icons.error_outline, L('مقدرتش أحمّل المديونيات.', 'Could not load debts.'));
              if (!s.hasData) return const Center(child: CircularProgressIndicator());
              final rows = s.data!;
              if (rows.isEmpty) return Empty(Icons.check_circle_outline, L('مفيش مديونيات. كله مدفوع.', 'No debts. Everything is paid.'));
              final total = rows.fold<double>(0, (a, r) => a + (r['owed'] as double));
              return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                Panel(
                  child: Row(children: [
                    const Icon(Icons.request_quote_rounded, color: kCoral),
                    const SizedBox(width: 10),
                    Expanded(child: mat.Text(L('إجمالي المتبقي عند المرضى', 'Total owed by patients'), style: const TextStyle(fontWeight: FontWeight.w700))),
                    mat.Text(money(total), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: kCoral)),
                  ]),
                ),
                const SizedBox(height: 10),
                for (final r in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      onTap: () => openPatient(context, widget.clinicId, r['id']),
                      child: Row(children: [
                        Avatar(txt(r['name'])),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            mat.Text(txt(r['name']).isEmpty ? '-' : txt(r['name']), style: const TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                            mat.Text(L('${r['items']} بند غير مدفوع', '${r['items']} unpaid item(s)'), style: const TextStyle(color: kMuted, fontSize: 12.5)),
                          ]),
                        ),
                        mat.Text(money(r['owed']), style: const TextStyle(fontWeight: FontWeight.w900, color: kCoral, fontSize: 15)),
                        if (txt(r['phone']).isNotEmpty)
                          IconButton(
                            tooltip: L('تذكير على واتساب', 'WhatsApp reminder'),
                            icon: const Icon(Icons.chat_rounded, color: Color(0xFF16A34A)),
                            onPressed: () => openUrl('https://wa.me/' + waPhone(txt(r['phone'])) + '?text=' + Uri.encodeComponent(L('أهلاً ${txt(r['name'])}، تذكير بسيط إن المتبقي عليك في العيادة ${money(r['owed'])}. شكراً لحضرتك.', 'Hello ${txt(r['name'])}, a friendly reminder that ${money(r['owed'])} is still due at the clinic. Thank you.'))),
                          ),
                      ]),
                    ),
                  ),
              ]);
            },
          ),
        ),
      ]);
}

// ---------- reports + Excel (CSV) export ----------
String csvCell(dynamic v) {
  final s = (v ?? '').toString().replaceAll('\r', ' ').replaceAll('\n', ' ');
  return '"' + s.replaceAll('"', '""') + '"';
}

void downloadCsv(String name, List<List<dynamic>> rows) {
  final csv = rows.map((r) => r.map(csvCell).join(',')).join('\r\n');
  runJs('(function(){var s=' + jsonEncode(csv) + ';var b=new Blob(["\\uFEFF"+s],{type:"text/csv;charset=utf-8"});var a=document.createElement("a");a.href=URL.createObjectURL(b);a.download=' + jsonEncode(name) + ';document.body.appendChild(a);a.click();setTimeout(function(){a.remove();},500);})()');
}

class ReportsPage extends StatefulWidget {
  final String clinicId;
  const ReportsPage({super.key, required this.clinicId});
  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  late DateTime from, to; // to is inclusive
  late Future<Map<String, dynamic>> f;
  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    from = DateTime(n.year, n.month, 1);
    to = DateTime(n.year, n.month, n.day);
    f = load();
  }

  Future<Map<String, dynamic>> load() async {
    final s = DateTime(from.year, from.month, from.day).toUtc().toIso8601String();
    final e = DateTime(to.year, to.month, to.day + 1).toUtc().toIso8601String();
    final c = widget.clinicId;
    final vis = List<dynamic>.from(await sb.from('visits').select('visit_date, appointment_id, fee, paid, paid_amount, diagnosis, patients(full_name)').eq('clinic_id', c).gte('visit_date', s).lt('visit_date', e).order('visit_date'));
    final pays = List<dynamic>.from(await sb.from('payments').select('created_at, amount, method, voided, appointment_id, patients(full_name)').eq('clinic_id', c).gte('created_at', s).lt('created_at', e).order('created_at'));
    final chg = List<dynamic>.from(await sb.from('patient_charges').select('created_at, title, kind, amount, paid_amount, patients(full_name)').eq('clinic_id', c).gte('created_at', s).lt('created_at', e).order('created_at'));
    final exps = List<dynamic>.from(await sb.from('clinic_expenses').select().eq('clinic_id', c).gte('spent_on', isoDate(from)).lt('spent_on', isoDate(DateTime(to.year, to.month, to.day + 1))).order('spent_on'));
    return {'vis': vis, 'pays': pays, 'chg': chg, 'exps': exps};
  }

  Future<void> pickRange() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: DateTimeRange(start: from, end: to),
      locale: Locale(gLang.value),
    );
    if (r == null) return;
    setState(() {
      from = r.start;
      to = r.end;
      f = load();
    });
  }

  void preset(String p) {
    final n = DateTime.now();
    setState(() {
      if (p == 'day') {
        from = DateTime(n.year, n.month, n.day);
        to = from;
      } else if (p == 'month') {
        from = DateTime(n.year, n.month, 1);
        to = DateTime(n.year, n.month, n.day);
      } else {
        from = DateTime(n.year, 1, 1);
        to = DateTime(n.year, n.month, n.day);
      }
      f = load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final tag = isoDate(from) + '_' + isoDate(to);
    return Column(children: [
      pageHeader(L('التقارير', 'Reports')),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          ActionChip(label: mat.Text(L('اليوم', 'Today')), onPressed: () => preset('day')),
          ActionChip(label: mat.Text(L('الشهر ده', 'This month')), onPressed: () => preset('month')),
          ActionChip(label: mat.Text(L('السنة دي', 'This year')), onPressed: () => preset('year')),
          OutlinedButton.icon(onPressed: pickRange, icon: const Icon(Icons.date_range_rounded, size: 18), label: mat.Text(isoDate(from) + '  →  ' + isoDate(to))),
        ]),
      ),
      Expanded(
        child: FutureBuilder<Map<String, dynamic>>(
          future: f,
          builder: (context, s) {
            if (s.hasError) return Empty(Icons.error_outline, L('مقدرتش أحمّل التقرير. اتأكد إن ملفات SQL السابقة اتشغلت.', 'Could not load the report. Make sure earlier SQL files were run.'));
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final d = s.data!;
            final vis = d['vis'] as List, pays = d['pays'] as List, chg = d['chg'] as List, exps = d['exps'] as List;
            final payAppts = {for (final p in pays) if (p['voided'] != true && p['appointment_id'] != null) txt(p['appointment_id'])};
            double visitsIncome = 0;
            for (final v in vis) {
              if (payAppts.contains(txt(v['appointment_id']))) continue;
              visitsIncome += vPaid(v);
            }
            final payIncome = pays.where((p) => p['voided'] != true).fold<double>(0, (a, p) => a + amt(p['amount']));
            final chgIncome = chg.fold<double>(0, (a, c) => a + amt(c['paid_amount']));
            final income = visitsIncome + payIncome + chgIncome;
            final spent = exps.fold<double>(0, (a, x) => a + amt(x['amount']));
            final owed = vis.fold<double>(0, (a, v) => a + vOwed(v)) + chg.fold<double>(0, (a, c) => a + (amt(c['amount']) - amt(c['paid_amount']) > 0 ? amt(c['amount']) - amt(c['paid_amount']) : 0));
            Widget stat(String label, String value, Color col) => Expanded(child: Column(children: [mat.Text(value, style: TextStyle(color: col, fontWeight: FontWeight.w900, fontSize: 16)), const SizedBox(height: 2), mat.Text(label, textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 12))]));
            Widget exp(String label, String file, List<List<dynamic>> rows) => OutlinedButton.icon(
                  onPressed: () => downloadCsv(file + '_' + tag + '.csv', rows),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: mat.Text(label),
                );
            return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
              Panel(
                child: Column(children: [
                  Row(children: [
                    stat(L('الدخل', 'Income'), money(income), const Color(0xFF16A34A)),
                    stat(L('المصروفات', 'Expenses'), money(spent), kCoral),
                    stat(L('الصافي', 'Net'), money(income - spent), kPrimary),
                  ]),
                  const Divider(height: 24),
                  Row(children: [
                    stat(L('عدد الكشوفات', 'Visits'), vis.length.toString(), kInk),
                    stat(L('إجراءات وبنود', 'Procedures'), chg.length.toString(), kInk),
                    stat(L('متبقي عند المرضى', 'Still owed'), money(owed), kAmber),
                  ]),
                ]),
              ),
              SectionTitle(L('تصدير Excel (ملف CSV يفتح في Excel)', 'Export to Excel (CSV opens in Excel)')),
              Wrap(spacing: 8, runSpacing: 8, children: [
                exp(L('الكشوفات', 'Visits'), 'visits', [
                  ['التاريخ', 'المريض', 'التشخيص', 'سعر الكشف', 'المدفوع'],
                  for (final v in vis) [isoDate(dt(v['visit_date'])), v['patients'] is Map ? v['patients']['full_name'] : '', v['diagnosis'], amt(v['fee']), vPaid(v)],
                ]),
                exp(L('البنود والإجراءات', 'Procedures'), 'charges', [
                  ['التاريخ', 'المريض', 'البند', 'المبلغ', 'المدفوع'],
                  for (final c in chg) [isoDate(dt(c['created_at'])), c['patients'] is Map ? c['patients']['full_name'] : '', c['title'], amt(c['amount']), amt(c['paid_amount'])],
                ]),
                exp(L('مدفوعات السكرتارية', 'Secretary payments'), 'payments', [
                  ['التاريخ', 'المريض', 'المبلغ', 'الطريقة', 'ملغي'],
                  for (final p in pays) [isoDate(dt(p['created_at'])), p['patients'] is Map ? p['patients']['full_name'] : '', amt(p['amount']), p['method'], p['voided'] == true ? 'نعم' : ''],
                ]),
                exp(L('المصروفات', 'Expenses'), 'expenses', [
                  ['التاريخ', 'البيان', 'المبلغ', 'ملاحظة'],
                  for (final x in exps) [x['spent_on'], x['title'], amt(x['amount']), x['note']],
                ]),
              ]),
              const SizedBox(height: 10),
              mat.Text(L('الدخل بيتحسب بنفس طريقة شاشة الحسابات: المدفوع من الكشوفات + مدفوعات السكرتارية + المدفوع من البنود.', 'Income uses the same rule as the Accounts screen: paid visits + secretary payments + paid procedures.'), style: const TextStyle(color: kMuted, fontSize: 12, height: 1.5)),
            ]);
          },
        ),
      ),
    ]);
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
  final list = List<dynamic>.from(r);
  list.sort((x, y) => dt(x['starts_at']).compareTo(dt(y['starts_at'])));
  return list;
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
                      onPayAmount: (a) async {
                        await sb.from('visits').update({'paid_amount': a, 'paid': a >= amt(v['fee'])}).eq('id', v['id']);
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
    final vis = await sb.from('visits').select('id').gte('visit_date', monthStart.toUtc().toIso8601String());
    return {
      'appts': appts,
      'patients': (pats as List).length,
      'monthVisits': (vis as List).length,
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
  // mode: all (all upcoming), today, tomorrow, d3 (exactly 3 days from today), week (next 7 days), pick (a chosen day), past
  String mode = 'all';
  DateTime? picked;
  final search = TextEditingController();
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  DateTime day0(int plus) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + plus);
  }

  Future<List<dynamic>> load() async {
    final now = DateTime.now().toUtc().toIso8601String();
    var q = sb.from('appointments').select('*, patients(id, full_name, phone)');
    String iso(DateTime d) => d.toUtc().toIso8601String();
    switch (mode) {
      case 'past':
        final r = await q.lt('starts_at', now).order('starts_at', ascending: false).limit(150);
        return List<dynamic>.from(r);
      case 'today':
        return List<dynamic>.from(await q.gte('starts_at', iso(day0(0))).lt('starts_at', iso(day0(1))).neq('status', 'cancelled').order('starts_at'));
      case 'tomorrow':
        return List<dynamic>.from(await q.gte('starts_at', iso(day0(1))).lt('starts_at', iso(day0(2))).neq('status', 'cancelled').order('starts_at'));
      case 'd3':
        return List<dynamic>.from(await q.gte('starts_at', iso(day0(3))).lt('starts_at', iso(day0(4))).neq('status', 'cancelled').order('starts_at'));
      case 'week':
        return List<dynamic>.from(await q.gte('starts_at', iso(day0(0))).lt('starts_at', iso(day0(7))).neq('status', 'cancelled').order('starts_at'));
      case 'pick':
        final p = picked ?? day0(0);
        final s = DateTime(p.year, p.month, p.day);
        return List<dynamic>.from(await q.gte('starts_at', iso(s)).lt('starts_at', iso(DateTime(s.year, s.month, s.day + 1))).neq('status', 'cancelled').order('starts_at'));
      default:
        return List<dynamic>.from(await q.gte('starts_at', now).neq('status', 'cancelled').order('starts_at').limit(300));
    }
  }

  void setMode(String m) => setState(() {
        mode = m;
        f = load();
      });

  Future<void> pickDay() async {
    final d = await showDatePicker(context: context, initialDate: picked ?? day0(0), firstDate: day0(-30), lastDate: day0(365));
    if (d == null) return;
    picked = d;
    setMode('pick');
  }

  Widget chip(String label, String m) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 8),
        child: ChoiceChip(label: mat.Text(label), selected: mode == m, onSelected: (_) => m == 'pick' ? pickDay() : setMode(m)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'المواعيد'),
        body: Column(children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Row(children: [
              chip(L('كل القادمة', 'All upcoming'), 'all'),
              chip(L('النهاردة', 'Today'), 'today'),
              chip(L('بكرة', 'Tomorrow'), 'tomorrow'),
              chip(L('بعد 3 أيام', 'In 3 days'), 'd3'),
              chip(L('7 أيام', 'Next 7 days'), 'week'),
              chip(mode == 'pick' && picked != null ? isoDate(picked!) : L('اختار يوم', 'Pick a day'), 'pick'),
              chip(L('السابقة', 'Past'), 'past'),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: search,
              onChanged: (_) => setState(() {}),
              decoration: deco(L('ابحث باسم المريض أو التليفون', 'Search patient name or phone'), Icons.search_rounded),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: f,
              builder: (c, s) {
                if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
                final q = search.text.trim().toLowerCase();
                final list = s.data!.where((a) {
                  if (q.isEmpty) return true;
                  final p = a['patients'];
                  if (p is! Map) return false;
                  return txt(p['full_name']).toLowerCase().contains(q) || txt(p['phone']).contains(q);
                }).toList();
                list.sort((x, y) => mode == 'past' ? dt(y['starts_at']).compareTo(dt(x['starts_at'])) : dt(x['starts_at']).compareTo(dt(y['starts_at'])));
                if (list.isEmpty) return Empty(Icons.event_busy_outlined, L('مفيش مواعيد', 'No appointments'));
                final counts = <String, int>{};
                for (final a in list) {
                  counts[fmtDay(a['starts_at'])] = (counts[fmtDay(a['starts_at'])] ?? 0) + 1;
                }
                final kids = <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 0),
                    child: mat.Text(L('${list.length} حجز', '${list.length} bookings'), style: const TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
                  ),
                ];
                String lastDay = '';
                final contentW = MediaQuery.of(context).size.width - 32;
                final twoCol = contentW >= 900;
                final itemW = twoCol ? (contentW - 12) / 2 : contentW;
                var tiles = <Widget>[];
                void flush() {
                  if (tiles.isEmpty) return;
                  kids.add(Wrap(spacing: 12, children: [for (final t in tiles) SizedBox(width: itemW, child: t)]));
                  tiles = <Widget>[];
                }

                for (final a in list) {
                  final d = fmtDay(a['starts_at']);
                  if (d != lastDay) {
                    flush();
                    kids.add(SectionTitle(d + '  •  ' + L('${counts[d]} حجز', '${counts[d]} bookings')));
                    lastDay = d;
                  }
                  final p = a['patients'];
                  tiles.add(Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: p is Map ? () => openPatient(context, txt(a['clinic_id']), p['id']) : null,
                      child: ApptTile(
                        a: a,
                        showPatient: true,
                        actions: a['status'] == 'booked'
                            ? Wrap(spacing: 8, runSpacing: 8, children: [
                                if (p is Map && txt(p['phone']).isNotEmpty)
                                  OutlinedButton.icon(onPressed: () => callPhone(txt(p['phone'])), icon: const Icon(Icons.call_rounded), label: Text('اتصال')),
                                ...doctorApptButtons(context, a, () => setState(() => f = load())),
                              ])
                            : null,
                      ),
                    ),
                  ));
                }
                flush();
                return RefreshIndicator(onRefresh: () async => setState(() => f = load()), child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: kids));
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
          PatientCharges(key: ValueKey(f), clinicId: widget.clinicId, patientId: p['id'].toString()),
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
                      onPayAmount: (a) async {
                        await sb.from('visits').update({'paid_amount': a, 'paid': a >= amt(v['fee'])}).eq('id', v['id']);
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

// Doctor: extra charges for one patient (procedures, dental items) and the patient's balance.
class PatientCharges extends StatefulWidget {
  final String clinicId, patientId;
  const PatientCharges({super.key, required this.clinicId, required this.patientId});
  @override
  State<PatientCharges> createState() => _PatientChargesState();
}

class _PatientChargesState extends State<PatientCharges> {
  late Future<Map<String, dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<Map<String, dynamic>> load() async {
    final ch = List<dynamic>.from(await sb.from('patient_charges').select().eq('patient_id', widget.patientId).order('created_at', ascending: false));
    final vis = List<dynamic>.from(await sb.from('visits').select('fee, paid, paid_amount').eq('patient_id', widget.patientId));
    return {'ch': ch, 'vis': vis};
  }

  void reload() => setState(() => f = load());

  String kindName(String k) => k == 'procedure' ? 'عملية' : k == 'dental' ? 'أسنان وخامات' : 'أخرى';

  Future<void> addCharge() async {
    var kind = 'procedure';
    final title = TextEditingController(), amount = TextEditingController(), paid = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('رسوم إضافية للمريض'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Wrap(spacing: 8, children: [
                for (final k in const ['procedure', 'dental', 'other'])
                  ChoiceChip(label: mat.Text(kindName(k)), selected: kind == k, onSelected: (_) => setD(() => kind = k)),
              ]),
              const SizedBox(height: 10),
              TextField(controller: title, decoration: deco('البيان (مثلاً: حشو عصب، تركيب)', Icons.medical_services_outlined)),
              const SizedBox(height: 10),
              TextField(controller: amount, keyboardType: TextInputType.number, decoration: deco('المبلغ المطلوب', Icons.payments_outlined)),
              const SizedBox(height: 10),
              TextField(controller: paid, keyboardType: TextInputType.number, decoration: deco('المدفوع دلوقتي (اختياري)', Icons.price_check_rounded)),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ'))],
        ),
      ),
    );
    if (ok != true) return;
    final a = double.tryParse(amount.text.trim().replaceAll(',', '.')) ?? 0;
    final pd = double.tryParse(paid.text.trim().replaceAll(',', '.')) ?? 0;
    if (title.text.trim().isEmpty || a <= 0 || pd < 0 || pd > a) {
      if (mounted) toast(context, 'اكتب البيان والمبلغ صح (المدفوع مايزيدش عن المطلوب)');
      return;
    }
    try {
      await sb.from('patient_charges').insert({'clinic_id': widget.clinicId, 'patient_id': widget.patientId, 'kind': kind, 'title': title.text.trim(), 'amount': a, 'paid_amount': pd});
      reload();
    } catch (e) {
      if (mounted) toast(context, 'حصل خطأ: ' + e.toString());
    }
  }

  Future<void> payCharge(Map c) async {
    final owed = amt(c['amount']) - amt(c['paid_amount']);
    final ctl = TextEditingController(text: owed.toStringAsFixed(owed == owed.roundToDouble() ? 0 : 2));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('تحصيل من: ' + txt(c['title'])),
        content: TextField(controller: ctl, keyboardType: TextInputType.number, decoration: deco('المبلغ المدفوع دلوقتي (الباقي ' + money(owed) + ')', Icons.payments_outlined)),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ'))],
      ),
    );
    if (ok != true) return;
    final a = double.tryParse(ctl.text.trim().replaceAll(',', '.')) ?? 0;
    if (a <= 0 || a > owed + 0.001) {
      if (mounted) toast(context, 'المبلغ لازم يكون أكبر من صفر ومايزيدش عن الباقي');
      return;
    }
    await sb.from('patient_charges').update({'paid_amount': amt(c['paid_amount']) + a}).eq('id', c['id']);
    reload();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: f,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) return const SizedBox.shrink();
          if (s.hasError) return Padding(padding: const EdgeInsets.only(top: 8), child: Text('الرسوم: ' + s.error.toString(), style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12)));
          final ch = s.data!['ch'] as List<dynamic>;
          final vis = s.data!['vis'] as List<dynamic>;
          var owed = 0.0;
          for (final v in vis) {
            owed += vOwed(v);
          }
          for (final x in ch) {
            owed += amt(x['amount']) - amt(x['paid_amount']);
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle('حساب المريض'),
            Panel(
              child: Column(children: [
                Row(children: [
                  Expanded(child: Text(owed > 0.5 ? 'عليه باقي' : 'مفيش باقي عليه', style: const TextStyle(fontWeight: FontWeight.w700, color: kInk))),
                  Text(money(owed), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: owed > 0.5 ? const Color(0xFFDC2626) : const Color(0xFF16A34A))),
                ]),
                for (final x in ch)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(txt(x['title']), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                          Text(kindName(txt(x['kind'])) + '  •  ' + fmtDay(x['created_at']) + '  •  ' + money(x['amount']) + '  •  مدفوع ' + money(x['paid_amount']), style: const TextStyle(color: kMuted, fontSize: 12.5)),
                        ]),
                      ),
                      if (amt(x['amount']) - amt(x['paid_amount']) > 0.001)
                        TextButton(onPressed: () => payCharge(x), child: Text('تحصيل ' + money(amt(x['amount']) - amt(x['paid_amount'])))),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                        onPressed: () async {
                          await sb.from('patient_charges').delete().eq('id', x['id']);
                          reload();
                        },
                      ),
                    ]),
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                  onPressed: addCharge,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('إضافة عملية / رسوم'),
                ),
              ]),
            ),
          ]);
        },
      );
}

class _Ex {
  final title = TextEditingController(), amount = TextEditingController();
}

class _Med {
  final medicine = TextEditingController(),
      dose = TextEditingController(),
      freq = TextEditingController(),
      duration = TextEditingController(),
      note = TextEditingController();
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
  String? followUpSlot;
  final meds = <_Med>[_Med()];
  bool busy = false;
  final paidNow = TextEditingController();
  final extras = <_Ex>[];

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
        'paid': (double.tryParse(paidNow.text.trim().replaceAll(',', '.')) ?? (double.tryParse(fee.text.trim().replaceAll(',', '.')) ?? 0)) >= (double.tryParse(fee.text.trim().replaceAll(',', '.')) ?? 0),
        'paid_amount': double.tryParse(paidNow.text.trim().replaceAll(',', '.')) ?? (double.tryParse(fee.text.trim().replaceAll(',', '.')) ?? 0),
      }).select('id').single();
      gLastFee = fee.text.trim();
      final ex = [
        for (final x in extras)
          if (x.title.text.trim().isNotEmpty && (double.tryParse(x.amount.text.trim().replaceAll(',', '.')) ?? 0) > 0)
            {
              'clinic_id': widget.clinicId,
              'patient_id': widget.patientId,
              'kind': 'procedure',
              'title': x.title.text.trim(),
              'amount': double.parse(x.amount.text.trim().replaceAll(',', '.')),
              'paid_amount': double.parse(x.amount.text.trim().replaceAll(',', '.')),
            }
      ];
      if (ex.isNotEmpty) await sb.from('patient_charges').insert(ex);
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
                'note': m.note.text.trim().isEmpty ? null : m.note.text.trim(),
                'end_date': isoDate(DateTime(today.year, today.month, today.day + guessDays(m.duration.text) - 1)),
              }
        ];
        if (rem.isNotEmpty) await sb.from('med_reminders').insert(rem);
      } catch (e) {
        reminderError = e.toString();
      }
      if (reminderError.isNotEmpty && mounted) toast(context, 'اتحفظ الكشف لكن التذكيرات مااتسجلتش: ' + reminderError);
      if (followUpSlot != null) {
        try {
          await sb.rpc('doctor_book_appointment', params: {
            'p_clinic': widget.clinicId,
            'p_doctor': me,
            'p_patient': widget.patientId,
            'p_start': followUpSlot,
            'p_kind': 'followup',
            'p_reason': 'متابعة',
          });
        } catch (e) {
          if (mounted) toast(context, 'اتحفظ الكشف لكن حجز المتابعة مااتمش: ' + e.toString());
        }
      }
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
                label: Text(followUpSlot == null ? 'حجز ميعاد المتابعة (اختياري)' : 'المتابعة: ' + fmtFull(followUpSlot)),
                onPressed: () async {
                  final s = await showModalBottomSheet<String>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => FollowUpPicker(clinicId: widget.clinicId, doctorId: sb.auth.currentUser!.id),
                  );
                  if (s != null) {
                    setState(() {
                      followUpSlot = s;
                      followUp = DateTime.tryParse(s);
                    });
                  }
                },
              ),
            ]),
          ),
          const SectionTitle('الحساب'),
          Panel(
            child: Column(children: [
              TextField(controller: fee, keyboardType: TextInputType.number, decoration: deco('سعر الكشف (جنيه)', Icons.payments_outlined)),
              const SizedBox(height: 10),
              TextField(controller: paidNow, keyboardType: TextInputType.number, decoration: deco('المدفوع فعلا (سيبه فاضي = دفع كامل)', Icons.price_check_rounded)),
              const Padding(padding: EdgeInsets.only(top: 6), child: Text('لو دفع أقل، الباقي بيتسجل عليه ديون للمريض.', style: TextStyle(color: kMuted, fontSize: 12.5))),
              const SizedBox(height: 10),
              for (int k = 0; k < extras.length; k++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Expanded(flex: 3, child: TextField(controller: extras[k].title, decoration: deco('عملية / رسوم إضافية', Icons.medical_services_outlined))),
                    const SizedBox(width: 8),
                    Expanded(flex: 2, child: TextField(controller: extras[k].amount, keyboardType: TextInputType.number, decoration: deco('المبلغ', Icons.payments_outlined))),
                    IconButton(onPressed: () => setState(() => extras.removeAt(k)), icon: const Icon(Icons.close_rounded, color: Color(0xFFDC2626))),
                  ]),
                ),
              OutlinedButton.icon(
                onPressed: () => setState(() => extras.add(_Ex())),
                icon: const Icon(Icons.add_rounded),
                label: const Text('إضافة عملية / رسوم (بتتحسب مدفوعة)'),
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
                  const SizedBox(height: 10),
                  MedNoteField(med: meds[k], clinicId: widget.clinicId),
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

// Follow-up slot picker for the doctor: defaults to 5 days ahead, uses the real free slots.
class FollowUpPicker extends StatefulWidget {
  final String clinicId, doctorId;
  const FollowUpPicker({super.key, required this.clinicId, required this.doctorId});
  @override
  State<FollowUpPicker> createState() => _FollowUpPickerState();
}

class _FollowUpPickerState extends State<FollowUpPicker> {
  List<DateTime> days = [];
  DateTime? day;
  Future<List<dynamic>>? slots;
  String? slot;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadDays();
  }

  Future<List<dynamic>> fetchSlots(DateTime d) async {
    final r = await sb.rpc('available_slots', params: {'p_clinic': widget.clinicId, 'p_doctor': widget.doctorId, 'p_day': isoDate(d)});
    return List<dynamic>.from(r as List);
  }

  Future<void> loadDays() async {
    final s = await sb.from('doctor_schedules').select('weekday').eq('doctor_id', widget.doctorId);
    final wd = <int>{};
    for (final r in s) {
      wd.add((r['weekday'] as num).toInt());
    }
    final now = DateTime.now();
    final target = DateTime(now.year, now.month, now.day + 5);
    final list = <DateTime>[];
    DateTime? first;
    for (int k = 0; k < 35; k++) {
      final d = DateTime(now.year, now.month, now.day + k);
      if (wd.contains(d.weekday % 7)) {
        list.add(d);
        if (first == null && !d.isBefore(target)) first = d;
      }
    }
    if (!mounted) return;
    setState(() {
      days = list;
      loading = false;
      day = first ?? (list.isNotEmpty ? list.first : null);
      if (day != null) slots = fetchSlots(day!);
    });
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
          child: loading
              ? const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()))
              : days.isEmpty
                  ? const SizedBox(height: 220, child: Center(child: Text('مفيش مواعيد في الجدول حاليا')))
                  : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const Text('حجز المتابعة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: kInk)),
                      const SizedBox(height: 4),
                      const Text('اليوم مضبوط على بعد 5 أيام، وممكن تغيّره', style: TextStyle(color: kMuted)),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(children: [
                          for (final d in days)
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: ChoiceChip(
                                label: Text(DateFormat('EEE d/M', loc).format(d)),
                                selected: day != null && isoDate(d) == isoDate(day!),
                                onSelected: (_) => setState(() {
                                  day = d;
                                  slot = null;
                                  slots = fetchSlots(d);
                                }),
                              ),
                            ),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      FutureBuilder<List<dynamic>>(
                        future: slots,
                        builder: (c, s) {
                          if (s.connectionState != ConnectionState.done) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
                          if (s.hasError) return Text(s.error.toString(), style: const TextStyle(color: Color(0xFFDC2626)));
                          final list = s.data!;
                          if (list.isEmpty) return const Padding(padding: EdgeInsets.all(12), child: Text('مفيش مواعيد فاضية في اليوم ده، اختار يوم تاني', style: TextStyle(color: kMuted)));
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
                      const SizedBox(height: 16),
                      FilledButton(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50), backgroundColor: kPrimary),
                        onPressed: slot == null ? null : () => Navigator.pop(context, slot),
                        child: const Text('تأكيد ميعاد المتابعة', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ),
                    ]),
        ),
      );
}

// The doctor's own message shown with each dose reminder, with save/reuse phrases.
class MedNoteField extends StatefulWidget {
  final _Med med;
  final String clinicId;
  const MedNoteField({super.key, required this.med, required this.clinicId});
  @override
  State<MedNoteField> createState() => _MedNoteFieldState();
}

class _MedNoteFieldState extends State<MedNoteField> {
  Future<List<dynamic>> loadTemplates() async =>
      List<dynamic>.from(await sb.from('message_templates').select('id, text').eq('clinic_id', widget.clinicId).order('created_at'));

  Future<void> pickPhrase() async {
    List<dynamic> list;
    try {
      list = await loadTemplates();
    } catch (e) {
      if (mounted) toast(context, 'حصل خطأ: ' + e.toString());
      return;
    }
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('عبارات محفوظة'),
        content: SizedBox(
          width: double.maxFinite,
          child: list.isEmpty
              ? const Text('مفيش عبارات محفوظة لسه')
              : ListView(shrinkWrap: true, children: [
                  for (final t in list)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(txt(t['text'])),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)),
                        onPressed: () async {
                          await sb.from('message_templates').delete().eq('id', t['id']);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      ),
                      onTap: () {
                        widget.med.note.text = txt(t['text']);
                        Navigator.pop(ctx);
                      },
                    ),
                ]),
        ),
      ),
    );
  }

  Future<void> savePhrase() async {
    final s = widget.med.note.text.trim();
    if (s.isEmpty) return;
    try {
      await sb.from('message_templates').insert({'clinic_id': widget.clinicId, 'text': s});
      if (mounted) toast(context, 'اتحفظت العبارة ✅');
    } catch (e) {
      if (mounted) toast(context, 'حصل خطأ: ' + e.toString());
    }
  }

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: TextField(
            controller: widget.med.note,
            decoration: deco('رسالة مع كل جرعة (اختياري)', Icons.message_outlined),
          ),
        ),
        IconButton(tooltip: 'عبارات محفوظة', onPressed: pickPhrase, icon: const Icon(Icons.bookmark_outline_rounded, color: kPrimary)),
        IconButton(tooltip: 'احفظ العبارة', onPressed: savePhrase, icon: const Icon(Icons.save_outlined, color: kPrimary)),
      ]);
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
          item(context, Icons.badge_rounded, L('السكرتارية', 'Secretaries'), L('إضافة وحذف حسابات السكرتارية', 'Add or remove secretary accounts'), () => StaffPage(clinic: clinic)),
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
    ['default_fee', 'سعر الكشف الافتراضي (جنيه)', 'Default visit fee (EGP)'],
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
        } else if (f[0] == 'default_fee') {
          upd[f[0]] = double.tryParse(_latin(v).replaceAll(',', '.'));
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
      gDefaultFee = amt(widget.clinic['default_fee']);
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
                    keyboardType: (f[0] == 'years_experience' || f[0] == 'default_fee') ? TextInputType.number : TextInputType.text,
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

Future<void> saveSubscription(Map<String, dynamic> sub) async {
  final keys = Map<String, dynamic>.from(sub['keys'] ?? {});
  await sb.rpc('claim_push_subscription', params: {'p_endpoint': sub['endpoint'], 'p_p256dh': keys['p256dh'], 'p_auth': keys['auth']});
}

// Shown on every app open while notifications are not enabled yet (and on iPhone, explains the Home Screen step).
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
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => PushPromptSheet(sup: sup),
    );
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
    final denied = widget.sup['perm'] == 'denied';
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
            ] else if (denied) ...[
              mat.Text(L('الإشعارات مقفولة من المتصفح. فعّلها كده:', 'Notifications are blocked in the browser. Enable them like this:'), style: const TextStyle(fontWeight: FontWeight.w700, color: kInk)),
              const SizedBox(height: 10),
              step(1, 'اضغط على أيقونة القفل جنب اللينك فوق.', 'Tap the lock icon next to the site address above.'),
              step(2, 'افتح الأذونات Permissions وخلّي الإشعارات Allow.', 'Open Permissions and set Notifications to Allow.'),
              step(3, 'اقفل التطبيق وافتحه تاني، وهيسألك تفعّل.', 'Close and reopen the app; it will ask you again.'),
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

