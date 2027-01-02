import 'dart:async';
import 'dart:convert';
import 'platform/web_bridge.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as mat;
import 'package:image_picker/image_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:qr/qr.dart';
import 'clinic_link.dart';
import 'voltix/voltix_api.dart' as vx;

// Supabase project values (the publishable key is meant to be public).
const supabaseUrl = 'https://jlskqdygbzigqomwctwl.supabase.co';
const supabaseAnonKey = 'sb_publishable_Uop1Pwr-pUIrbIzDQEDI1g_fkgPvoVQ';

const kPrimary = Color(0xFF6C5CE7);
const kAppLink = 'https://waleedyaserwork-stack.github.io/clinic/';
const kPrimaryDark = Color(0xFF4B3FC4);
const kCoral = Color(0xFFFF6B57);
// ---------------- appearance (light / dark) ----------------
final ValueNotifier<bool> gDark = ValueNotifier<bool>(false);
bool get isDark => false; // light theme only (dark mode removed)
void setDark(bool v) {
  if (gDark.value == v) return;
  gDark.value = v;
  lsSet('theme', v ? 'dark' : 'light');
}
Color get kBg => const Color(0xFFF6F7FA);
Color get kInk => isDark ? const Color(0xFFE9EDF5) : const Color(0xFF0F172A);
Color get kMuted => isDark ? const Color(0xFF98A2B3) : const Color(0xFF64748B);
Color get kCard => isDark ? const Color(0xFF161B24) : Colors.white;
Color get kSurface => isDark ? const Color(0xFF161B24) : Colors.white;      // cards and sheets
Color get kSoft => const Color(0xFFEFF4FF);   // tinted inner blocks
Color get kChip => const Color(0xFFF1F5F9);   // neutral chips
const kLine = Color(0xFFE2E8F0);
const kAmber = Color(0xFFB45309);

final sb = Supabase.instance.client;

// Phones must lay the page out at their real width, not the 980px desktop width.
bool gPhoneScreen = false;

// بيقولنا إمتى حوار/شيت اتفتح فوق الصفحة، عشان الشارت (iframe) يتقفل مؤقتاً
// ويبطل ياخد الضغطات اللي المفروض تروح للحوار اللي فوقه.
final RouteObserver<ModalRoute<void>> gRouteObs = RouteObserver<ModalRoute<void>>();

// Visit drafts: kept in memory and in the device's local storage until the visit is saved.
final Map<String, String> gVisitDrafts = {};
String? lsGet(String k) => storeGet(k);
void lsSet(String k, String v) => storeSet(k, v);
void lsDel(String k) => storeDel(k);

void ensureMobileViewport() {
  gPhoneScreen = isPhoneViewport();
  ensureViewport();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initPlatformStorage();
  // لينك العيادة: لازم يتقرا قبل أي حاجة عشان شاشة الدخول تعرف العيادة.
  initClinicLink();
  // theme toggle removed: the app is light only
  // 3D tooth chart page: a standalone file that ships next to the app (web/teeth.html).
  setupChartViewFactory();
  ensureMobileViewport();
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
  watchAppVisibility();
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
  'منتظر': 'Waiting',
  'منتظر الكشف': 'Waiting',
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

class ThemeToggle extends StatelessWidget {
  const ThemeToggle({super.key});
  Widget seg(bool dark, IconData icon, String label) {
    final on = gDark.value == dark;
    return GestureDetector(
      onTap: () => setDark(dark),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: on ? kPrimary : Colors.transparent, borderRadius: BorderRadius.circular(18)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 15, color: on ? Colors.white : kMuted),
          const SizedBox(width: 5),
          mat.Text(label, style: TextStyle(color: on ? Colors.white : kMuted, fontWeight: FontWeight.w700, fontSize: 12.5)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(color: isDark ? const Color(0xFF1D2430) : const Color(0xFFEDEFF5), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [seg(false, Icons.light_mode_rounded, L('فاتح', 'Light')), seg(true, Icons.dark_mode_rounded, L('داكن', 'Dark'))]),
      );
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
          color: kSurface,
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Color(0x1A6C5CE7), blurRadius: 12, offset: Offset(0, 4))],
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
            decoration: BoxDecoration(color: kSurface, shape: BoxShape.circle, boxShadow: const [BoxShadow(color: Color(0x1A6C5CE7), blurRadius: 12, offset: Offset(0, 4))]),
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
  final Widget? extra;
  const HomeTopBar({super.key, required this.icon, required this.onTap, required this.tooltip, this.extra});
  @override
  Widget build(BuildContext context) => SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
          child: Row(children: [
            Container(
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
              child: const ClipOval(child: ClinicLogo(size: 42)),
            ),
            const SizedBox(width: 10),
            if (gClinicName.trim().isNotEmpty)
              Flexible(
                child: Text(
                  gClinicName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 13.5),
                ),
              ),
            const SizedBox(width: 10),
            const LangToggle(),
            const Spacer(),
            if (extra != null) ...[extra!, const SizedBox(width: 8)],
            RoundBtn(icon, onTap: onTap, tooltip: tooltip),
          ]),
        ),
      );
}

// Curved-notch bottom bar. The selected icon sits in a raised circle that slides between tabs.
class StaffBlocked extends StatelessWidget {
  const StaffBlocked({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0),
        body: const Empty(Icons.lock_outline_rounded, 'الشاشة دي للدكتور بس'),
      );
}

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
      height: 88 + bottom,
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
            Positioned(left: 0, right: 0, top: 0, height: 88 + bottom, child: CustomPaint(painter: _NotchPainter(x))),
            Positioned(
              left: x - 29,
              top: -24,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [Color(0xFF2F5BD8), kPrimary], begin: Alignment.topRight, end: Alignment.bottomLeft),
                  border: Border.all(color: Colors.white, width: 5),
                  boxShadow: const [BoxShadow(color: Color(0x666C5CE7), blurRadius: 18, offset: Offset(0, 8))],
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
                height: 88,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: Column(children: [
                    const SizedBox(height: 32),
                    Opacity(opacity: i == index ? 0 : 1, child: Icon(items[i].icon, color: const Color(0xFF8792AD), size: 23)),
                    const SizedBox(height: 6),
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
    canvas.drawShadow(p, const Color(0x666C5CE7), 14, false);
    canvas.drawPath(p, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_NotchPainter o) => o.x != x;
}

// Clinic logo: the clinic's own photo when set, otherwise the generic mark.
String gClinicLogo = '';
// اسم ولوجو العيادة قبل تسجيل الدخول: بنقراهم من دالة عامة (clinic_branding)
// عشان شاشة الدخول تبان باسم العيادة، مش باسم ثابت في الكود.
final ValueNotifier<int> gBrandingTick = ValueNotifier<int>(0);

// اللوجو اللي اترفع على bucket العيادة الخاص بيتنقل مرة واحدة على الـ bucket العام
// عشان يظهر في شاشة الدخول قبل تسجيل الدخول. بتشتغل بعد الدخول (محتاجة حساب).
Future<bool> ensurePublicLogo(Map clinic) async {
  final raw = txt(clinic['logo_url']);
  if (raw.isEmpty || !isClinicPhoto(raw)) return false;
  try {
    final oldPath = clinicPhotoPath(raw);
    if (oldPath.isEmpty) return false;
    final bytes = await sb.storage.from('clinic-photos').download(oldPath);
    final path = txt(clinic['id']) + '/logo.jpg';
    await sb.storage.from('clinic-logo').uploadBinary(path, bytes,
        fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'));
    final url = sb.storage.from('clinic-logo').getPublicUrl(path);
    await sb.from('clinics').update({'logo_url': url}).eq('id', clinic['id']);
    clinic['logo_url'] = url;
    gClinicLogo = url;
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> loadClinicBranding() async {
  try {
    // معانا كود عيادة من اللينك؟ بنجيب بيانات العيادة دي بالتحديد، ولو الدالة لسه
    // مش متشغّلة على السيرفر بنكمل بالدالة القديمة.
    dynamic r;
    if (gLinkClinic.isNotEmpty) {
      try {
        r = await sb.rpc('clinic_branding_by_id', params: {'p_clinic': gLinkClinic});
      } catch (_) {
        r = await sb.rpc('clinic_branding');
      }
    } else {
      r = await sb.rpc('clinic_branding');
    }
    final m = r is List ? (r.isEmpty ? null : r.first) : r;
    if (m is Map) {
      final n = txt(m['name']);
      final l = txt(m['logo_url']);
      if (n.isNotEmpty) gClinicName = n;
      if (l.isNotEmpty) gClinicLogo = l;
      gBrandingTick.value++;
    }
  } catch (_) {
    // الدالة لسه مش متشغّلة على السيرفر: بنكمل بالشعار العام.
  }
}

// clinic-photos is a PRIVATE bucket: a stored photo_url is a public-style link
// that no longer loads. Turn it into a short-lived signed URL (10 min) and reuse
// it from memory until it is about to expire.
final Map<String, String> _signedCache = {};
final Map<String, DateTime> _signedExpiry = {};

String clinicPhotoPath(String raw) {
  var u = raw.trim();
  if (u.isEmpty) return '';
  const marker = '/storage/v1/object/public/clinic-photos/';
  final i = u.indexOf(marker);
  if (i >= 0) u = u.substring(i + marker.length);
  final q = u.indexOf('?');
  if (q >= 0) u = u.substring(0, q);
  return u;
}

bool isClinicPhoto(String raw) => raw.contains('clinic-photos');

Future<String> clinicPhotoUrl(String raw) async {
  final path = clinicPhotoPath(raw);
  if (path.isEmpty) return '';
  final cached = _signedCache[path];
  final exp = _signedExpiry[path];
  if (cached != null && exp != null && exp.isAfter(DateTime.now())) return cached;
  try {
    final s = await sb.storage.from('clinic-photos').createSignedUrl(path, 600);
    _signedCache[path] = s;
    _signedExpiry[path] = DateTime.now().add(const Duration(minutes: 9));
    return s;
  } catch (_) {
    return '';
  }
}

// Shows a private clinic photo through a signed URL; falls back to the clinic
// mark while it resolves or if the bucket refuses.
class ClinicPhoto extends StatefulWidget {
  final String raw;
  final double? width, height;
  final BoxFit fit;
  final Widget Function() fallback;
  const ClinicPhoto(this.raw, {super.key, this.width, this.height, this.fit = BoxFit.cover, required this.fallback});
  @override
  State<ClinicPhoto> createState() => _ClinicPhotoState();
}

class _ClinicPhotoState extends State<ClinicPhoto> {
  String url = '';
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final u = await clinicPhotoUrl(widget.raw);
    if (mounted && u != url) setState(() => url = u);
  }

  @override
  void didUpdateWidget(covariant ClinicPhoto old) {
    super.didUpdateWidget(old);
    if (old.raw != widget.raw) {
      url = '';
      _load();
    }
  }

  @override
  Widget build(BuildContext context) => url.isEmpty
      ? widget.fallback()
      : Image.network(url, width: widget.width, height: widget.height, fit: widget.fit, errorBuilder: (_, __, ___) => widget.fallback());
}

class ClinicLogo extends StatelessWidget {
  final double size;
  const ClinicLogo({super.key, this.size = 40});
  @override
  Widget build(BuildContext context) {
    if (gClinicLogo.isEmpty) return LogoMark(size: size);
    /* اللوجو بقى في bucket عام (clinic-logo) فبيتحمّل بالرابط مباشرة.
       صور العيادة القديمة على clinic-photos الخاص لسه بتحتاج رابط موقّع. */
    final img = isClinicPhoto(gClinicLogo)
        ? ClinicPhoto(gClinicLogo, width: size, height: size, fallback: () => LogoMark(size: size))
        : Image.network(gClinicLogo,
            width: size, height: size, fit: BoxFit.cover, errorBuilder: (_, __, ___) => LogoMark(size: size));
    return ClipRRect(borderRadius: BorderRadius.circular(size * 0.26), child: img);
  }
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
      : isClinicPhoto(url)
          ? ClinicPhoto(url, width: width, height: height, fallback: placeholder)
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
// التاريخ كامل: اليوم + التاريخ + الشهر + السنة + الساعة
String fmtFullYear(dynamic v) => DateFormat('EEEE d MMMM yyyy', loc).format(dt(v)) + '  •  ' + fmtTime(v);
String isoDate(DateTime d) => DateFormat('yyyy-MM-dd', 'en').format(d);

String _two(int n) => n.toString().padLeft(2, '0');

// وقت كامل مع فرق التوقيت بتاع الجهاز: 2026-12-20T18:30:00+02:00
// بنستخدمه عشان الساعة توصل للسيرفر كاملة، مش تاريخ بس.
String? fullLocalIso(String raw) {
  final d = DateTime.tryParse(raw);
  if (d == null) return null;
  final l = d.isUtc ? d.toLocal() : d;
  final off = l.timeZoneOffset;
  final sign = off.isNegative ? '-' : '+';
  final oh = _two(off.inHours.abs());
  final om = _two(off.inMinutes.abs() % 60);
  return '${l.year.toString().padLeft(4, '0')}-${_two(l.month)}-${_two(l.day)}T${_two(l.hour)}:${_two(l.minute)}:00$sign$oh:$om';
}

// وقت بداية موعد محفوظ (بالسيرفر)، أو null لو القراءة فشلت.
Future<DateTime?> apptStartOf(String id) async {
  if (id.isEmpty) return null;
  try {
    final row = await sb.from('appointments').select('starts_at').eq('id', id).maybeSingle();
    return row == null ? null : DateTime.tryParse(txt(row['starts_at']));
  } catch (_) {
    return null;
  }
}
String txt(dynamic v) => (v ?? '').toString().trim();

// ---- helpers: open links, call, print (each platform does it its own way) ----
void openUrl(String url, {bool sameTab = false}) => openExternalUrl(url, sameTab: sameTab);
void callPhone(String p) => openUrl('tel:' + p.replaceAll(' ', ''), sameTab: true);

/* ---- بيانات دخول المريض على واتساب ----
   المريض بيدخل برقم موبايله، والباسورد ٨ أرقام عشوائية بيطلعها السيرفر.
   الباسورد بيتكتب في الرسالة بس لما السكرتيرة تكون شايفاه قدامها (بعد التسجيل
   أو بعد «باسورد جديد») — مش بيتخمّن من الرقم. */
String waLoginMsg(String name, String clinicId, {required bool withPassword, String password = ''}) {
  final clinic = gClinicName.trim().isEmpty ? L('العيادة', 'the clinic') : gClinicName.trim();
  final head = L('أهلاً ', 'Hello ') +
      name +
      L('، دي ', ', this is ') +
      clinic +
      L('. تحجز وتشوف ملفك ومواعيدك من هنا: ', '. Book and see your file and appointments here: ') +
      clinicJoinLink(clinicId);
  if (!withPassword) return head;
  final pw = password.trim();
  return head + (pw.isEmpty
      ? L(' الدخول برقم موبايلك، والباسورد اللي وصلك من العيادة.', ' Sign in with your phone number and the password the clinic gave you.')
      : L(' الدخول برقم موبايلك، والباسورد: ', ' Sign in with your phone number. Password: ') + pw);
}

Future<void> openPatientWhatsApp(String clinicId, Map p) async {
  final phone = txt(p['phone']);
  if (phone.isEmpty) {
    return;
  }
  var withPw = true;
  try {
    final r = await sb.from('patients').select('user_id, must_change_password').eq('id', txt(p['id'])).maybeSingle();
    if (r != null) {
      final hasLogin = txt(r['user_id']).isNotEmpty;
      final stillDefault = r['must_change_password'] == true;
      withPw = !hasLogin || stillDefault;
    }
  } catch (_) {}
  final msg = waLoginMsg(txt(p['full_name']), clinicId, withPassword: withPw);
  openUrl('https://wa.me/' + waPhone(phone) + '?text=' + Uri.encodeComponent(msg));
}

// تذكير ميعاد على واتساب: اليوم والساعة من نفس الميعاد
String waApptMsg(String name, Map a) {
  final day = fmtDay(a['starts_at']);
  final time = DateFormat('h:mm a', loc).format(dt(a['starts_at']).toLocal());
  final clinic = gClinicName.trim();
  return 'السلام عليكم يا $name، تذكير بموعدك' + (clinic.isEmpty ? '' : ' في $clinic') + ' يوم $day الساعة $time. لو محتاج تغيّره كلمنا. 🌷';
}
void openMap(String address) =>
    openUrl('https://www.google.com/maps/search/?api=1&query=' + Uri.encodeComponent(address));
String esc(String x) => x.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;');
String money(dynamic v) {
  final n = (v is num) ? v : (num.tryParse(txt(v)) ?? 0);
  return NumberFormat('#,##0.##', 'en').format(n) + (isAr ? ' ج' : ' EGP');
}

String gClinicName = '', gClinicAddress = '', gClinicPhone = '', gLastFee = '';
// أسنان الزيارة الحالية كما جاية من الشارت (تُحفظ مع الكشف)
List<Map<String, dynamic>> gChartTeeth = [];
// آخر سن اتداس عليه في المجسّم — جدول التشخيص بيسمع عليه

void printPrescription(Map v, String patientName) {
  final items = (v['prescription_items'] is List) ? v['prescription_items'] as List : [];
  final rows = StringBuffer();
  var n = 1;
  for (final m in items) {
    final parts = rxLine(m is Map ? m : const <String, dynamic>{});
    rows.write('<div class="m"><b>' + n.toString() + '. ' + esc(txt(m['medicine'])) + '</b><div>' + esc(parts) + '</div></div>');
    n++;
  }
  final follow = v['follow_up_date'] == null ? '' : '<p>موعد المتابعة: ' + esc(fmtFullYear(v['follow_up_date'])) + '</p>';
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

/* الروشتة بالكلام بدل أرقام: اللي متخزّن في prescription_items هو
   dose = عدد الحبات، frequency = عدد المرات في اليوم، duration = عدد الأيام.
   فـ 1 · 3 · 14 بتتقرا: «حبة واحدة كل 8 ساعات لمدة 14 يوم». */
String _latinDigits(String s) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  var out = '';
  for (final ch in s.split('')) {
    final i = ar.indexOf(ch);
    out += i >= 0 ? i.toString() : ch;
  }
  return out;
}

/* رقم صريح بس ("3" أو "١٤"). أي نص مكتوب بالكلام ("كل 8 ساعات") بيرجع زي ما هو. */
double? _rxNum(String raw) {
  final t = _latinDigits(raw.trim()).replaceAll(',', '.');
  if (!RegExp(r'^[0-9]+(\.[0-9]+)?$').hasMatch(t)) return null;
  final n = double.tryParse(t);
  return (n == null || n <= 0) ? null : n;
}

String _rxCount(double n) => n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toString();

String rxDose(String raw) {
  final n = _rxNum(raw);
  if (n == null) return raw.trim();
  if (n == 1) return 'حبة واحدة';
  if (n == 2) return 'حبتين';
  if (n == 0.5) return 'نص حبة';
  return _rxCount(n) + ' حبة';
}

String rxFreq(String raw) {
  final n = _rxNum(raw);
  if (n == null) return raw.trim();
  if (n == 1) return 'مرة واحدة في اليوم';
  if (n > 24) return _rxCount(n) + ' مرة في اليوم';
  final every = 24 / n;
  if ((every - every.roundToDouble()).abs() < 0.01) return 'كل ' + _rxCount(every) + ' ساعات';
  return _rxCount(n) + ' مرات في اليوم';
}

String rxDuration(String raw) {
  final n = _rxNum(raw);
  if (n == null) return raw.trim();
  if (n == 1) return 'لمدة يوم';
  if (n == 2) return 'لمدة يومين';
  return 'لمدة ' + _rxCount(n) + ' يوم';
}

/* جملة الروشتة كاملة للمريض. */
String rxLine(Map m) {
  final parts = [rxDose(txt(m['dose'])), rxFreq(txt(m['frequency'])), rxDuration(txt(m['duration']))]
      .where((e) => e.isNotEmpty)
      .toList();
  return parts.join(' ');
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

/* صيغة موحّدة **للمقارنة بس**: كل الأرقام، و+20/0020 بتتحول لـ0، والرقم اللي من
   غير 0 بيتضاف له 0. مش بنستخدمها في هوية الدخول (phoneToEmail) عشان منكسرش
   حسابات موجودة، ونفس المنطق موجود في عمود phone_norm في الداتابيز. */
String canonPhone(String x) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  var d = '';
  for (final ch in x.split('')) {
    final i = ar.indexOf(ch);
    final c = ch.codeUnitAt(0);
    if (i >= 0) {
      d += i.toString();
    } else if (c >= 48 && c <= 57) {
      d += ch;
    }
  }
  if (d.startsWith('0020')) {
    d = d.substring(4);
  } else if (d.startsWith('20') && d.length >= 12) {
    d = d.substring(2);
  }
  if (d.length == 10 && d.startsWith('1')) d = '0' + d;
  return d;
}

// خطأ تكرار من الداتابيز (الفهرس الفريد): كود 23505 أو نص duplicate key.
bool isDupErr(Object e) {
  final s = e.toString();
  return s.contains('duplicate key') || s.contains('23505') || s.contains('patients_clinic_phone_uniq');
}
String phoneToEmail(String x) => 'p' + normPhone(x) + '@' + kEmailDomain;

InputDecoration deco(String label, IconData icon) => InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: kMuted),
      filled: true,
      fillColor: isDark ? const Color(0xFF232838) : kChip,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kLine)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: kPrimary, width: 1.6)),
    );

// ---------------- auto refresh control ----------------
// بعض الشاشات بتعمل تحديث دوري. عشان منستهلكش استعلامات من غير داعي:
// بنوقف التحديث خالص لما التطبيق مش ظاهر (تاب مخفي أو في الخلفية)،
// وبنسيبه مرة كل ٣ دورات لو الشاشة ساكنة من ٣ دقايق.
bool gAppVisible = true;
DateTime gLastTouch = DateTime.now();
final Map<String, int> _autoTicks = {};
void markTouch() => gLastTouch = DateTime.now();

bool autoAllowed(String tag, {int slowEvery = 3, Duration idleAfter = const Duration(minutes: 3)}) {
  final n = (_autoTicks[tag] = (_autoTicks[tag] ?? 0) + 1);
  if (!gAppVisible) return false;
  if (DateTime.now().difference(gLastTouch) < idleAfter) return true;
  return n % slowEvery == 0;
}

// بيتابع ظهور التطبيق عشان المؤقتات تقف وهي مش ظاهرة.
AppLifecycleListener? gLifeWatch;
void watchAppVisibility() {
  gLifeWatch?.dispose();
  gLifeWatch = AppLifecycleListener(
    onShow: () => gAppVisible = true,
    onResume: () {
      gAppVisible = true;
      markTouch();
    },
    onHide: () => gAppVisible = false,
    onPause: () => gAppVisible = false,
    onInactive: () => gAppVisible = false,
  );
}

class ClinicApp extends StatelessWidget {
  const ClinicApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(valueListenable: gLang, builder: (context, lang, _) => Builder(builder: (context) { const dark = false; return MaterialApp(
        title: 'العيادة',
        debugShowCheckedModeBanner: false,
        navigatorObservers: [gRouteObs],
        locale: Locale(lang),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          useMaterial3: true,
          brightness: dark ? Brightness.dark : Brightness.light,
          colorScheme: ColorScheme.fromSeed(seedColor: kPrimary, brightness: dark ? Brightness.dark : Brightness.light),
          scaffoldBackgroundColor: Colors.transparent,
          fontFamily: lang == 'ar' ? 'IBMPlexArabic' : 'Jakarta',
          fontFamilyFallback: const ['IBMPlexArabic', 'Jakarta'],
        ),
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final inner = Container(
            decoration: BoxDecoration(gradient: LinearGradient(colors: dark ? const [Color(0xFF0B0F15), Color(0xFF0E131B), Color(0xFF0B0F15)] : [const Color(0xFFF8F9FC), const Color(0xFFF3F4F9), kChip], begin: Alignment.topCenter, end: Alignment.bottomCenter)),
            child: KeyedSubtree(key: ValueKey(lang), child: child ?? const SizedBox.shrink()),
          );
          // Full window on every screen size (computer included).
          // أي لمسة بترجّع الشاشة «نشيطة» فيرجع التحديث لسرعته.
          return Listener(
            behavior: HitTestBehavior.translucent,
            onPointerDown: (_) => markTouch(),
            onPointerMove: (_) => markTouch(),
            child: inner,
          );
        },
        home: const SplashGate(),
      );}));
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
        // اللوجو الافتراضي بقى علامة Automix (كان Voltix، العلامة القديمة).
        child: Image.asset(
          'assets/automex-icon-512.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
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
      decoration: BoxDecoration(borderRadius: r, boxShadow: const [BoxShadow(color: Color(0x146C5CE7), blurRadius: 16, offset: Offset(0, 6))]),
      child: Material(
        color: color ?? kCard,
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
        child: Text(text, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kInk)),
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
            Text(text, textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 15)),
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
    final names = {'booked': 'محجوز', 'arrived': 'انتظار عند الدكتور', 'completed': 'تم الكشف', 'cancelled': 'ملغي', 'no_show': 'لم يحضر'};
    final colors = {
      'booked': const Color(0xFF2563EB),
      'completed': const Color(0xFF16A34A),
      'cancelled': const Color(0xFFDC2626),
      'no_show': const Color(0xFFEA580C),
      'arrived': const Color(0xFFD97706),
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

// زرار الرجوع الموحّد: نفس شكل «رجوع» بتاع شاشات الدكتور (سهم + كلمة) وبيعمل pop فعلاً.
Widget backPill(BuildContext context) {
  final rtl = Directionality.of(context) == TextDirection.rtl;
  return Padding(
    padding: const EdgeInsetsDirectional.only(start: 6, end: 4),
    child: Material(
      color: kPrimary.withAlpha(18),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.maybePop(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(rtl ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded, size: 16, color: kPrimaryDark),
            const SizedBox(width: 3),
            mat.Text(L('رجوع', 'Back'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: kPrimaryDark)),
          ]),
        ),
      ),
    ),
  );
}

AppBar pageBar(BuildContext context, String title, {List<Widget> extra = const []}) {
  final canBack = Navigator.canPop(context);
  return AppBar(
      leadingWidth: canBack ? 84 : null,
      leading: canBack ? backPill(context) : null,
      title: Row(mainAxisSize: MainAxisSize.min, children: [
        // الشاشات الفرعية بتاخد «رجوع» مكان اللوجو، عشان العنوان ميتقطعش.
        if (!canBack) ...[const ClinicLogo(size: 32), const SizedBox(width: 10)],
        Flexible(child: Text(title, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800))),
      ]),
      centerTitle: false,
      backgroundColor: Colors.transparent,
      foregroundColor: kInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      actions: [...extra, const Padding(padding: EdgeInsets.symmetric(horizontal: 4), child: Center(child: LangToggle())), logoutButton(context), const SizedBox(width: 4)],
  );
}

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
                    decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(8)),
                    child: const Text('متابعة', style: TextStyle(color: kPrimaryDark, fontSize: 12, fontWeight: FontWeight.w800)),
                  ),
                ),
              if (showPatient && name.isNotEmpty)
                Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
              if (showPatient && phone.isNotEmpty)
                Text(phone, style: TextStyle(color: kMuted)),
              if (!showPatient)
                Text(fmtDay(a['starts_at']),
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
              if (reason.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('السبب: ' + reason, style: TextStyle(color: kMuted)),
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
          if (showPatient && phone.isNotEmpty)
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: L('واتساب', 'WhatsApp'),
              icon: const Icon(Icons.chat_rounded, color: Color(0xFF25D366)),
              onPressed: () => openUrl('https://wa.me/' + waPhone(phone) + '?text=' + Uri.encodeComponent(waApptMsg(name, a))),
            ),
          StatusBadge(txt(a['status'])),
        ]),
        if (a['_alerts'] is List && (a['_alerts'] as List).isNotEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: const Color(0xFFFEECEC), border: Border.all(color: const Color(0xFFDC2626)), borderRadius: BorderRadius.circular(10)),
            child: mat.Text(
                '⚠ ' + (name.isEmpty ? '' : name + ': ') + (a['_alerts'] as List).join('، '),
                style: const TextStyle(color: Color(0xFFB91C1C), fontWeight: FontWeight.w800, fontSize: 12.5)),
          ),
        if (actions != null) Padding(padding: const EdgeInsets.only(top: 12), child: actions!),
      ]),
    );
  }
}

// One visit with its prescription. showPrivate is true only on the doctor side.
/* صف جلسة بشكل موحّد: اللي جوه الخطة بيتعرض في شيت التفاصيل. */
Map<String, dynamic> _sessMap(dynamic s) => s is Map
    ? {
        'id': txt(s['id']),
        'title': txt(s['title']),
        'done': s['done'] == true,
        'session_no': s['session_no'],
        'done_at': txt(s['done_at']),
        'scheduled_on': txt(s['scheduled_on']),
        'amount': amt(s['amount']),
      }
    : <String, dynamic>{};

/* خطط العلاج لكل سن — شكل واحد للدكتور والمريض.
   المريض بيقراها من دالة my_tooth_plans (لو لسه مش متشغّلة على السيرفر بترجع
   فاضي والكارت بيشتغل من غيرها)، والدكتور بيقراها من الجدول مباشرة. */
Future<Map<String, List<Map<String, dynamic>>>> loadToothPlans({String patientId = '', bool mine = false}) async {
  final out = <String, List<Map<String, dynamic>>>{};
  void add(Map<String, dynamic> p) {
    final t = txt(p['tooth']);
    if (t.isEmpty) return;
    out.putIfAbsent(t, () => <Map<String, dynamic>>[]).add(p);
  }

  if (mine) {
    try {
      final r = await sb.rpc('my_tooth_plans');
      final list = r is List ? r : (r is Map ? [r] : const []);
      for (final raw in list) {
        if (raw is! Map) continue;
        add({
          'id': txt(raw['id']),
          'title': txt(raw['title']),
          'status': txt(raw['status']),
          'tooth': txt(raw['tooth']),
          'total': amt(raw['total']),
          'created_at': txt(raw['created_at']),
          'sessions': [
            for (final s in (raw['sessions'] as List? ?? const []))
              if (s is Map) _sessMap(s)
          ],
        });
      }
      if (out.isNotEmpty) return out;
    } catch (_) {}
    // مفيش دالة؟ بنحاول نقرا الجدول على طول — لو الـRLS سامح للمريض بصفوفه هتشتغل.
    if (patientId.isEmpty) {
      try {
        final rows = List<dynamic>.from(await sb
            .from('treatment_plans')
            .select('id, title, tooth, status, total, created_at, plan_sessions(id, session_no, title, done, done_at, scheduled_on, amount)')
            .order('created_at', ascending: false));
        for (final raw in rows) {
          if (raw is! Map) continue;
          add({
            'id': txt(raw['id']),
            'title': txt(raw['title']),
            'status': txt(raw['status']),
            'tooth': txt(raw['tooth']),
            'total': amt(raw['total']),
            'created_at': txt(raw['created_at']),
            'sessions': [
              for (final s in (raw['plan_sessions'] as List? ?? const []))
                if (s is Map) _sessMap(s)
            ],
          });
        }
      } catch (_) {}
      return out;
    }
  }

  if (patientId.isEmpty) return out;
  try {
    final rows = List<dynamic>.from(await sb
        .from('treatment_plans')
        .select('id, title, tooth, status, total, created_at, plan_sessions(id, session_no, title, done, done_at, scheduled_on, amount)')
        .eq('patient_id', patientId)
        .order('created_at', ascending: false));
    for (final raw in rows) {
      if (raw is! Map) continue;
      add({
        'id': txt(raw['id']),
        'title': txt(raw['title']),
        'status': txt(raw['status']),
        'tooth': txt(raw['tooth']),
        'total': amt(raw['total']),
        'created_at': txt(raw['created_at']),
        'sessions': [
          for (final s in (raw['plan_sessions'] as List? ?? const []))
            if (s is Map) _sessMap(s)
        ],
      });
    }
  } catch (_) {}
  return out;
}

/* تفاصيل خطة العلاج: جلساتها، اللي خلص وامتى، واللي لسه. قراءة بس — مابتعدلش حاجة. */
Future<void> showPlanSheet(BuildContext context, Map<String, dynamic> plan) async {
  final sessions = [for (final s in (plan['sessions'] as List? ?? const [])) if (s is Map) Map<String, dynamic>.from(s)];
  final done = sessions.where((s) => s['done'] == true).length;
  final status = txt(plan['status']);
  final tooth = txt(plan['tooth']);
  final finished = status == 'done' || (sessions.isNotEmpty && done == sessions.length);
  final color = status == 'cancelled' ? const Color(0xFFDC2626) : (finished ? const Color(0xFF16A34A) : kPrimary);
  final label = status == 'cancelled' ? 'ملغية' : (finished ? 'خلصت ✓' : 'شغالة');
  final tName = tooth.isEmpty ? '' : toothName(tooth);

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: kSoft,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.82),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 42,
            height: 4,
            margin: const EdgeInsets.only(top: 10, bottom: 12),
            decoration: BoxDecoration(color: kLine, borderRadius: BorderRadius.circular(4)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(txt(plan['title']), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: kInk, height: 1.35)),
                  const SizedBox(height: 7),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(color: color.withAlpha(28), borderRadius: BorderRadius.circular(20)),
                      child: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: color)),
                    ),
                    if (tooth.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(color: kChip, borderRadius: BorderRadius.circular(20)),
                        child: Text('سن ' + tooth + (tName.isEmpty ? '' : ' · ' + tName),
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: kInk)),
                      ),
                  ]),
                ]),
              ),
              IconButton(onPressed: () => Navigator.pop(ctx), icon: Icon(Icons.close_rounded, color: kMuted)),
            ]),
          ),
          if (sessions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 2),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text('خلصت ' + done.toString() + ' من ' + sessions.length.toString() + (sessions.length <= 2 ? ' جلسة' : ' جلسات'),
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: kInk)),
                  const Spacer(),
                  if (amt(plan['total']) > 0) Text(money(plan['total']), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: kPrimaryDark)),
                ]),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: done / sessions.length,
                    minHeight: 7,
                    backgroundColor: kLine,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ]),
            ),
          Flexible(
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(18, 12, 18, 6), children: [
              if (sessions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text('الخطة دي من غير جلسات مسجّلة.', style: TextStyle(color: kMuted, fontSize: 13)),
                ),
              for (final se in sessions) _planSessionRow(se),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('ده عرض للقراءة بس — التعديل من شاشة الخطة عند الدكتور.',
                    style: TextStyle(fontSize: 11, color: kMuted, height: 1.5)),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: kPrimary),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('تمام', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ),
          ),
        ]),
      ),
    ),
  );
}

Widget _planSessionRow(Map<String, dynamic> se) {
  final isDone = se['done'] == true;
  final at = txt(se['done_at']);
  final sched = txt(se['scheduled_on']);
  final title = txt(se['title']);
  return Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: BoxDecoration(
      color: isDone ? const Color(0xFFEAF7EF) : Colors.white,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: isDone ? const Color(0xFFBBE5C9) : kLine),
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked, size: 18, color: isDone ? const Color(0xFF16A34A) : kMuted),
      const SizedBox(width: 9),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title.isEmpty ? 'جلسة ' + txt(se['session_no']) : title,
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: kInk, height: 1.4)),
          const SizedBox(height: 3),
          Text(
            isDone ? (at.isEmpty ? 'خلصت' : 'خلصت · ' + fmtDay(at)) : (sched.isEmpty ? 'لسه' : 'لسه · مجدولة ' + fmtDay(sched)),
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: isDone ? const Color(0xFF15803D) : kMuted),
          ),
        ]),
      ),
      if (amt(se['amount']) > 0) Text(money(se['amount']), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kMuted)),
    ]),
  );
}

/* أسنان الزيارة وتحتها الخطة العلاجية بتاعت كل سن.
   الدكتور بيعلّم الجلسة والسن نفسه، والمريض بيشوف نفس الشكل للقراءة بس،
   وبعلامة «خلصت ✓» واضحة أول ما الدكتور يعمل التشيك. */
class VisitToothPlans extends StatefulWidget {
  final List teeth; // صفوف visit_teeth
  final Map<String, List<Map<String, dynamic>>> plans; // سن -> خططه
  final bool readOnly;
  final String visitId;
  final Future<void> Function()? onChanged;
  const VisitToothPlans({super.key, required this.teeth, required this.plans, this.readOnly = true, this.visitId = '', this.onChanged});
  @override
  State<VisitToothPlans> createState() => _VisitToothPlansState();
}

class _VisitToothPlansState extends State<VisitToothPlans> {
  late List<Map<String, dynamic>> rows;
  late Map<String, List<Map<String, dynamic>>> plans;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  @override
  void didUpdateWidget(covariant VisitToothPlans old) {
    super.didUpdateWidget(old);
    if (!identical(old.teeth, widget.teeth) || !identical(old.plans, widget.plans)) _reset();
  }

  void _reset() {
    rows = [
      for (final t in widget.teeth)
        if (t is Map) Map<String, dynamic>.from(t)
    ];
    plans = {
      for (final e in widget.plans.entries)
        e.key: [
          for (final p in e.value)
            {
              ...p,
              'sessions': [for (final s in (p['sessions'] as List? ?? const [])) if (s is Map) Map<String, dynamic>.from(s)],
            }
        ]
    };
  }

  String _statusName(String st) {
    final e = kToothStatus[st];
    return e == null ? '' : L(e[0] as String, e[1] as String);
  }

  /* السن بيبان لو حالته مش «سليم»، أو عليه علامة، أو ليه خطة — مش كل الـ32. */
  List<Map<String, dynamic>> get _shown => [
        for (final t in rows)
          if (txt(t['status']) != 'healthy' || t['treated'] == true || plans.containsKey(txt(t['tooth']))) t
      ];

  bool _planDone(Map<String, dynamic> p) {
    final ss = (p['sessions'] as List? ?? const []);
    if (ss.isEmpty) return txt(p['status']) == 'done';
    return ss.every((x) => x is Map && x['done'] == true);
  }

  bool _allDone(String tooth) {
    final ps = plans[tooth] ?? const <Map<String, dynamic>>[];
    if (ps.isEmpty) return false;
    return ps.every(_planDone);
  }

  Future<void> _toggleTooth(Map<String, dynamic> t) async {
    if (widget.readOnly) return;
    final vid = txt(t['visit_id']).isEmpty ? widget.visitId : txt(t['visit_id']);
    final next = t['treated'] != true;
    setState(() => t['treated'] = next);
    try {
      await sb.from('visit_teeth').update({'treated': next}).eq('visit_id', vid).eq('tooth', txt(t['tooth']));
      if (widget.onChanged != null) await widget.onChanged!();
    } catch (_) {
      if (!mounted) return;
      setState(() => t['treated'] = !next);
      toast(context, L('مقدرتش أحفظ العلامة، جرّب تاني.', 'Could not save the mark, try again.'));
    }
  }

  Future<void> _toggleSession(Map<String, dynamic> p, Map<String, dynamic> s) async {
    if (widget.readOnly) return;
    final id = txt(s['id']);
    if (id.isEmpty) return;
    final next = s['done'] != true;
    setState(() => s['done'] = next);
    try {
      await sb.from('plan_sessions').update({'done': next, 'done_at': next ? DateTime.now().toUtc().toIso8601String() : null}).eq('id', id);
      final ss = (p['sessions'] as List? ?? const []);
      if (next && ss.isNotEmpty && ss.every((x) => x is Map && x['done'] == true)) {
        final pid = txt(p['id']);
        if (pid.isNotEmpty) await sb.from('treatment_plans').update({'status': 'done'}).eq('id', pid);
        if (mounted) setState(() => p['status'] = 'done');
        if (mounted) toast(context, L('الخطة خلصت — المريض هيشوف السن خلصت ✓', 'Plan complete — the patient will see the tooth as done ✓'));
      }
      if (widget.onChanged != null) await widget.onChanged!();
    } catch (_) {
      if (!mounted) return;
      setState(() => s['done'] = !next);
      toast(context, L('مقدرتش أحفظ، جرّب تاني.', 'Could not save, try again.'));
    }
  }

  /* الجلسة اللي بعدها: أول جلسة لسه مخلصتش في ترتيب الخطة. */
  Map? _nextSession(Map<String, dynamic> p) {
    final ss = [for (final s in (p['sessions'] as List? ?? const [])) if (s is Map) s];
    for (final s in ss) {
      if (s['done'] != true) return s;
    }
    return null;
  }

  Widget _stageRow(Map se) {
    final done = se['done'] == true;
    final at = txt(se['done_at']);
    final title = txt(se['title']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 13, color: done ? const Color(0xFF16A34A) : kMuted),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            (title.isEmpty ? 'جلسة ' + txt(se['session_no']) : title) + (done && at.isNotEmpty ? ' — ' + fmtDay(at) : ''),
            style: TextStyle(fontSize: 11, height: 1.45, color: done ? const Color(0xFF15803D) : kInk, fontWeight: done ? FontWeight.w600 : FontWeight.w500),
          ),
        ),
      ]),
    );
  }

  Widget _nextLine(Map<String, dynamic> p) {
    final next = _nextSession(p);
    if (next == null) return const SizedBox.shrink(); // الخطة خلصت: مفيش جلسة جاية
    final sched = txt(next['scheduled_on']);
    final title = txt(next['title']);
    final when = sched.isNotEmpty ? fmtDay(sched) : '';
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.event_available_rounded, size: 13, color: Color(0xFF16A34A)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            'الجلسة الجاية: ' + (when.isEmpty ? (title.isEmpty ? 'لسه من غير ميعاد' : title) : when + (title.isEmpty ? '' : ' — ' + title)),
            style: TextStyle(fontSize: 11, height: 1.45, fontWeight: FontWeight.w800, color: const Color(0xFF15803D)),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    if (shown.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final t in shown) _toothCard(t)]);
  }

  Widget _badge(bool done, {required bool tappable, VoidCallback? onTap}) {
    final inner = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: done ? const Color(0xFF16A34A) : kChip, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(done ? Icons.check_circle_rounded : Icons.schedule_rounded, size: 13, color: done ? Colors.white : kMuted),
        const SizedBox(width: 4),
        Text(done ? 'خلصت ✓' : 'لسه', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: done ? Colors.white : kMuted)),
      ]),
    );
    if (!tappable) return inner;
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(20), child: inner);
  }

  Widget _toothCard(Map<String, dynamic> t) {
    final tooth = txt(t['tooth']);
    final name = _statusName(txt(t['status']));
    final note = txt(t['note']);
    final ps = plans[tooth] ?? const <Map<String, dynamic>>[];
    final done = t['treated'] == true || _allDone(tooth);
    final label = name.isEmpty ? note : (note.isEmpty || note == name ? name : name + ' — ' + note);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      decoration: BoxDecoration(
        color: done ? const Color(0xFFEAF7EF) : const Color(0xFFF8F7FE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: done ? const Color(0xFFBBE5C9) : kLine),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: done ? const Color(0xFFD6F0E0) : kPrimary.withAlpha(24), borderRadius: BorderRadius.circular(8)),
            child: Text('سن ' + tooth, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: done ? const Color(0xFF15803D) : kPrimaryDark)),
          ),
          const SizedBox(width: 7),
          Expanded(
              child: Text(label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: kInk, fontWeight: FontWeight.w600))),
          const SizedBox(width: 6),
          _badge(done, tappable: !widget.readOnly, onTap: () => _toggleTooth(t)),
        ]),
        for (final p in ps) ...[
          const SizedBox(height: 6),
          InkWell(
            onTap: () => showPlanSheet(context, p),
            borderRadius: BorderRadius.circular(8),
            child: Row(children: [
            const Icon(Icons.checklist_rounded, size: 14, color: kPrimary),
            const SizedBox(width: 5),
            Expanded(
                child: Text(txt(p['title']),
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: kInk))),
            if ((p['sessions'] as List? ?? const []).isNotEmpty)
              Text(
                (p['sessions'] as List).where((x) => x is Map && x['done'] == true).length.toString() +
                    '/' +
                    (p['sessions'] as List).length.toString(),
                style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: _planDone(p) ? const Color(0xFF15803D) : kMuted),
              ),
            Icon(Icons.chevron_left_rounded, size: 15, color: kMuted),
          ]),
          ),
          if ((p['sessions'] as List? ?? const []).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: widget.readOnly
                  // المريض: كل مرحلة بسطر مفهوم — اللي خلص وامتى، واللي لسه
                  ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      for (final s in (p['sessions'] as List))
                        if (s is Map) _stageRow(s),
                      _nextLine(p),
                    ])
                  : Wrap(spacing: 5, runSpacing: 5, children: [
                      for (final s in (p['sessions'] as List))
                        if (s is Map<String, dynamic>) _sessionChip(p, s),
                    ]),
            ),
        ],
      ]),
    );
  }

  Widget _sessionChip(Map<String, dynamic> p, Map<String, dynamic> s) {
    final done = s['done'] == true;
    final title = txt(s['title']);
    final label = title.isEmpty ? ('جلسة ' + txt(s['session_no'])) : title;
    return InkWell(
      onTap: widget.readOnly ? null : () => _toggleSession(p, s),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 4, 9, 4),
        decoration: BoxDecoration(
          color: done ? const Color(0xFFD6F0E0) : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: done ? const Color(0xFFBBE5C9) : kLine),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked, size: 13, color: done ? const Color(0xFF16A34A) : kMuted),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: done ? const Color(0xFF15803D) : kInk)),
        ]),
      ),
    );
  }
}

class VisitCard extends StatelessWidget {
  final Map v;
  final bool showPrivate;
  final String patientName;
  final Future<void> Function(bool)? onPaid;
  final Future<void> Function(double)? onPayAmount;
  /* عرض المريض: تاريخ بالسنة، وأسنان الزيارة (السن + الحالة + خلصت/لسه)،
     والفلوس بالتلاتة (مطلوب/مدفوع/باقي)، والجلسة الجاية. قراءة بس. */
  final bool patientView;
  final Map<String, List<Map<String, dynamic>>> plans;
  const VisitCard({
    super.key,
    required this.v,
    this.showPrivate = false,
    this.patientName = '',
    this.onPaid,
    this.onPayAmount,
    this.patientView = false,
    this.plans = const {},
  });

  Widget row(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(color: kInk, fontSize: 15, height: 1.4)),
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
          if (patientView) ...[
            ClinicLogo(size: 34),
            const SizedBox(width: 9),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(gClinicName.isNotEmpty ? gClinicName : 'عيادة الأسنان',
                    style: TextStyle(fontWeight: FontWeight.w900, color: kInk, fontSize: 14)),
                const SizedBox(height: 1),
                Text('زيارة ' + fmtFullYear(v['visit_date']),
                    style: TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w700)),
              ]),
            ),
          ] else ...[
            const Icon(Icons.event_note_rounded, color: kPrimary, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(fmtFull(v['visit_date']), style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 15)),
            ),
          ],
        ]),
        const Divider(height: 24, color: kLine),
        if (txt(v['complaint']).isNotEmpty) row('الشكوى', txt(v['complaint'])),
        if (txt(v['diagnosis']).isNotEmpty) row('التشخيص', txt(v['diagnosis'])),
        if (txt(v['notes']).isNotEmpty) row('ملاحظات الدكتور', txt(v['notes'])),
        // أسنان الزيارة وتحتها الخطة العلاجية بتاعت كل سن
        if (patientView && (v['_teeth'] is List) && (v['_teeth'] as List).isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('الأسنان وخطة علاجها', style: TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              VisitToothPlans(teeth: v['_teeth'] as List, plans: plans, readOnly: true, visitId: txt(v['id'])),
            ]),
          ),
        ],

        // الجلسة الجاية (لو الدكتور حدد متابعة)
        if (patientView && txt(v['follow_up_date']).isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Icon(Icons.event_available_rounded, size: 16, color: Color(0xFF16A34A)),
              const SizedBox(width: 6),
              Expanded(
                child: Text('الجلسة الجاية: ' + fmtFullYear(v['follow_up_date']),
                    style: TextStyle(color: kInk, fontSize: 13, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        if (items.isNotEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(12)),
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
                    Text(txt(m['medicine']), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                    Builder(builder: (_) {
                      final line = rxLine(m is Map ? m : const <String, dynamic>{});
                      if (line.isEmpty) return const SizedBox.shrink();
                      return Text(line, style: TextStyle(color: kMuted, height: 1.5));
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
          if (patientView) {
            // للمريض: المطلوب / المدفوع / الباقي — من غير أي زرار دفع.
            Widget cell(String label, String value, Color col) => Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(label, style: TextStyle(fontSize: 10.5, color: kMuted, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(value, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: col)),
                  ]),
                );
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                cell('المطلوب', money(fee), kInk),
                cell('المدفوع', money(got), const Color(0xFF16A34A)),
                cell('الباقي', money(vOwed(v) <= 0 ? 0 : vOwed(v)), vOwed(v) <= 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626)),
              ]),
            );
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              Icon(Icons.payments_outlined, size: 18, color: kMuted),
              const SizedBox(width: 6),
              Text('الكشف: ' + money(fee), style: TextStyle(color: kInk, fontWeight: FontWeight.w700)),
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
        if (!patientView && v['follow_up_date'] != null)
          Row(children: [
            Icon(Icons.update_rounded, size: 18, color: kMuted),
            const SizedBox(width: 6),
            // نفس الصيغة الكاملة (تاريخ + سنة + ساعة) — قبل كده كان بيطبع القيمة الخام
            Text('المتابعة: ' + fmtFullYear(v['follow_up_date']), style: TextStyle(color: kInk)),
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
  late final AnimationController run = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..forward();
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
            child: Icon(icons[i % icons.length], size: i % 3 == 0 ? 34 : 30, color: kPrimary.withAlpha(26)),
          ),
        ));
      }
    }
    return Stack(clipBehavior: Clip.hardEdge, children: kids);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    // Approved splash design is drawn on a 780-wide frame: logo 254 (32.5%),
    // lockup 530 (68%), lockup sits 118 (15%) above the bottom edge.
    // Everything scales off the frame width, capped at 780 so a desktop window
    // shows the design at 1:1 instead of blowing it up to full-bleed.
    // Also bounded by the frame height (780 x 1688) so a short, wide desktop
    // window keeps the same proportions instead of stacking logo on lockup.
    final ref = [size.width, 780.0, size.height * 0.462].reduce((x, y) => x < y ? x : y).clamp(200.0, 780.0);
    final logoW = ref * 0.325;
    final bottomGap = ref * 0.151;
    final ringBox = logoW * 1.38;
    // Material ancestor: without it Flutter paints debug red text with yellow
    // double underlines.
    return Material(
      color: const Color(0xFFF1F4FA),
      child: Stack(children: [
        Center(
          child: AnimatedBuilder(
            animation: run,
            builder: (context, _) {
              final t = Curves.easeInOutCubic.transform(run.value);
              final fade = Curves.easeOut.transform((run.value * 2.2).clamp(0.0, 1.0));
              return SizedBox(
                width: ringBox,
                height: ringBox,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                    width: logoW * 1.1,
                    height: logoW * 1.1,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: kSurface,
                      boxShadow: const [BoxShadow(color: Color(0x266C5CE7), blurRadius: 30, offset: Offset(0, 12))],
                    ),
                  ),
                  Opacity(
                    opacity: fade,
                    child: ClipOval(
                      child: SizedBox(
                        width: logoW,
                        height: logoW,
                        /* لوجو العيادة نفسها (اللي الدكتور رفعه) — مش ملف ثابت.
                           لو العيادة مالهاش لوجو، ClinicLogo بيرجع للشعار العام. */
                        child: ClinicLogo(size: logoW),
                      ),
                    ),
                  ),
                  CustomPaint(size: Size(ringBox, ringBox), painter: _RingPainter(t)),
                ]),
              );
            },
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: bottomGap,
          child: AnimatedBuilder(
            animation: run,
            builder: (context, _) {
              // 0.42-0.55: العلامة والاسم بيظهروا · 0.55-0.95: السطر بيتكتب حرف حرف
              // (~800ms) · 0.95-1.0: العلامة الصغيرة بتظهر. الكل بيخلص عند 2 ثانية.
              final o = Curves.easeOut.transform(((run.value - 0.42) / 0.13).clamp(0.0, 1.0));
              final typed = ((run.value - 0.55) / 0.40).clamp(0.0, 1.0);
              const credit = 'Developed by Automix';
              final shown = credit.substring(0, (credit.length * typed).round());
              return Opacity(
                opacity: o,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Image.asset(
                    'assets/automix-mark.png',
                    width: ref * 0.35,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                  SizedBox(height: ref * 0.03),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      shown,
                      style: TextStyle(
                        color: const Color(0xFFA0A7B2),
                        fontSize: (ref * 0.017).clamp(10.0, 13.0),
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}

// Full Voltix lockup (word + the swirl around it): a transparent PNG named
// voltix_lockup.png next to index.html (same place as logo.png, no pubspec change).
// Until the file exists it falls back to the animated wordmark.
// The swirl draws itself on: the image is revealed left to right, so the wire
// comes out of the V's leg and wraps around the word instead of popping in.
class VoltixLockup extends StatefulWidget {
  final double maxWidth;   // widest it may get (logical px)
  final double fraction;   // share of the screen width it takes
  final Duration delay;    // wait before the draw-on starts
  const VoltixLockup({super.key, this.maxWidth = 320, this.fraction = 0.7, this.delay = Duration.zero});
  @override
  State<VoltixLockup> createState() => _VoltixLockupState();
}

class _VoltixLockupState extends State<VoltixLockup> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
  Timer? _t;
  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      c.forward();
    } else {
      _t = Timer(widget.delay, () {
        if (mounted) c.forward();
      });
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = (MediaQuery.of(context).size.width * widget.fraction).clamp(60.0, widget.maxWidth);
    final img = Image.network(
      Uri.base.resolve('voltix_lockup.png').toString(),
      width: w,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const VoltixWordmark(),
    );
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(c.value);
        return Opacity(
          opacity: t <= 0 ? 0.0 : 1.0,
          child: ClipRect(clipper: _RevealClipper(0.04 + 0.96 * t), child: img),
        );
      },
    );
  }
}

class _RevealClipper extends CustomClipper<Rect> {
  final double p;
  _RevealClipper(this.p);
  @override
  Rect getClip(Size s) => Rect.fromLTWH(0, 0, s.width * p.clamp(0.0, 1.0), s.height);
  @override
  bool shouldReclip(_RevealClipper o) => o.p != p;
}

// "Voltix" wordmark: letters appear one after another.
class VoltixWordmark extends StatefulWidget {
  final double size;
  const VoltixWordmark({super.key, this.size = 26});
  @override
  State<VoltixWordmark> createState() => _VoltixWordmarkState();
}

class _VoltixWordmarkState extends State<VoltixWordmark> {
  static const _word = 'Voltix';
  int shown = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 150), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => shown++);
      if (shown >= _word.length) t.cancel();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.ltr,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (int i = 0; i < _word.length; i++)
            AnimatedOpacity(
              duration: const Duration(milliseconds: 220),
              opacity: i < shown ? 1 : 0,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 220),
                offset: i < shown ? Offset.zero : const Offset(0, 0.25),
                child: Text(
                  _word[i],
                  style: TextStyle(fontSize: widget.size, fontWeight: FontWeight.w900, color: const Color(0xFF22D3EE), letterSpacing: 1.5),
                ),
              ),
            ),
        ]),
      );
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
        colors: [Color(0xFF6C5CE7), Color(0xFF2DD4BF), Color(0xFF6C5CE7)],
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
  bool? installIOS;   // null = لسه محددناش، بنختار حسب الجهاز
  @override
  void initState() {
    super.initState();
    // شاشة الدخول بتجيب اسم العيادة ولوجوها من السيرفر قبل أي تسجيل دخول.
    loadClinicBranding().then((_) {
      if (mounted) setState(() {});
    });
  }

  bool signup = false, busy = false, hide = true;
  // تسجيل دكتور جديد: بيعمل عيادته بنفسه من غير أي مساعدة.
  bool doctorSignup = false;
  final clinicName = TextEditingController();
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
      if (doctorSignup) {
        // دكتور جديد: حساب + عيادة + عضوية دكتور، وبعدها بيدخل على طول.
        if (name.text.trim().length < 3) {
          toast(context, 'اكتب اسمك بالكامل');
          return;
        }
        if (clinicName.text.trim().length < 2) {
          toast(context, 'اكتب اسم العيادة');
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
          data: {'full_name': name.text.trim(), 'phone': ph, 'role': 'doctor'},
        );
        if (sb.auth.currentSession != null) {
          await sb.rpc('register_clinic_owner', params: {
            'p_doctor_name': name.text.trim(),
            'p_clinic_name': clinicName.text.trim(),
            'p_phone': ph,
          });
          gLinkClinic = '';
          lsDel(kClinicLinkKey);
        } else if (mounted) {
          toast(context, 'الحساب اتعمل، سجل دخول');
        }
        return;
      }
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
        // مريض جديد بيسجل: لو جاي من لينك عيادة، بيدخل العيادة دي وملفه بيتعمل لو مش موجود.
        if (sb.auth.currentSession != null) {
          try {
            if (gLinkClinic.isNotEmpty) {
              await joinClinicFromLink(gLinkClinic, name.text.trim(), ph);
            } else {
              await sb.rpc('link_me_as_patient');
            }
          } catch (_) {}
        }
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
                ClinicLogo(size: 96),
                const SizedBox(height: 16),
                Text(gClinicName.isNotEmpty ? gClinicName : 'د/ محمد العزب',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: kInk)),
                const SizedBox(height: 4),
                Text('احجز كشفك وتابع سجلك الطبي', style: TextStyle(color: kMuted)),
                const SizedBox(height: 24),
                Panel(
                  padding: const EdgeInsets.all(20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(doctorSignup ? 'عيادة جديدة' : (signup ? 'حساب جديد' : 'تسجيل الدخول'),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    if (doctorSignup) ...[
                      TextField(controller: name, textInputAction: TextInputAction.next, decoration: deco('اسم الدكتور بالكامل', Icons.person_outline)),
                      const SizedBox(height: 12),
                      TextField(controller: clinicName, textInputAction: TextInputAction.next, decoration: deco('اسم العيادة', Icons.local_hospital_outlined)),
                      const SizedBox(height: 12),
                      TextField(
                        controller: phone,
                        keyboardType: TextInputType.phone,
                        maxLength: 11,
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]'))],
                        decoration: deco('رقم الموبايل (11 رقم)', Icons.phone_outlined).copyWith(counterText: ''),
                      ),
                    ] else if (signup) ...[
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
                          : Text(doctorSignup ? 'اعمل عيادتي' : (signup ? 'إنشاء الحساب' : 'دخول'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => setState(() {
                    signup = !signup;
                    doctorSignup = false;
                  }),
                  child: Text(signup ? 'عندي حساب، تسجيل دخول' : 'مريض جديد؟ سجل هنا'),
                ),
                TextButton.icon(
                  onPressed: () => setState(() {
                    doctorSignup = !doctorSignup;
                    signup = false;
                  }),
                  icon: Icon(doctorSignup ? Icons.arrow_back_rounded : Icons.medical_services_outlined, size: 18),
                  label: Text(doctorSignup ? 'رجوع لتسجيل الدخول' : 'دكتور؟ اعمل عيادتك من هنا'),
                ),
                const SizedBox(height: 14),
                _InstallGuide(
                  ios: installIOS ?? (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS),
                  onPick: (v) => setState(() => installIOS = v),
                ),
              ]),
            ),
          ),
        ),
      );
}

// ---------------- states while loading the clinic ----------------
// ---------------- التثبيت والتعليمات ----------------
// تاب على شاشة الدخول: خطوات تثبيت التطبيق على الأندرويد والآيفون، بكلام بسيط
// وبنفس التفصيل للاتنين. بيفتح على نوع الجهاز اللي فاتح منه تلقائيًا.
class _InstallGuide extends StatelessWidget {
  final bool ios;
  final ValueChanged<bool> onPick;
  const _InstallGuide({required this.ios, required this.onPick});

  Widget _step(int n, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: kPrimary.withAlpha(30), shape: BoxShape.circle),
            child: Text('$n', style: const TextStyle(color: kPrimary, fontSize: 12, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: TextStyle(color: kInk, height: 1.5, fontSize: 13))),
        ]),
      );

  Widget _tab(String label, bool active, VoidCallback onTap) => Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: active ? kPrimary : kChip,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(label,
                  style: TextStyle(color: active ? Colors.white : kMuted, fontWeight: FontWeight.w800, fontSize: 13)),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('التثبيت والتعليمات', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: kInk)),
          const SizedBox(height: 4),
          Text('ثبّت التطبيق على شاشة موبايلك عشان يفتح بضغطة واحدة وتوصلك التذكيرات.',
              style: TextStyle(color: kMuted, fontSize: 12, height: 1.4)),
          const SizedBox(height: 12),
          Row(children: [
            _tab('آيفون', ios, () => onPick(true)),
            const SizedBox(width: 8),
            _tab('أندرويد', !ios, () => onPick(false)),
          ]),
          const SizedBox(height: 14),
          if (ios) ...[
            _step(1, 'افتح موقع العيادة من متصفح Safari — مش كروم.'),
            _step(2, 'دوس زر المشاركة: المربع اللي فيه سهم طالع لفوق، تحت في وسط الشاشة.'),
            _step(3, 'انزل في القايمة اللي ظهرت واختار «إضافة إلى الشاشة الرئيسية».'),
            _step(4, 'دوس «إضافة» فوق على اليمين.'),
            _step(5, 'اقفل Safari وافتح التطبيق من الأيقونة الجديدة اللي على شاشتك.'),
            _step(6, 'دوس «تفعيل الإشعارات» مرة واحدة، ووافق على الإشعارات.'),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(10)),
              child: Text('الإشعارات على الآيفون محتاجة iOS 16.4 أو أحدث.',
                  style: TextStyle(color: kAmber, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ] else ...[
            _step(1, 'افتح موقع العيادة من متصفح كروم.'),
            _step(2, 'دوس النقط التلاتة فوق على اليمين.'),
            _step(3, 'اختار «تثبيت التطبيق» — أو «إضافة إلى الشاشة الرئيسية» لو ظهرت بالاسم ده.'),
            _step(4, 'دوس «تثبيت».'),
            _step(5, 'افتح التطبيق من الأيقونة اللي اتضافت على شاشتك.'),
            _step(6, 'دوس «تفعيل الإشعارات» مرة واحدة، ووافق على الإشعارات.'),
          ],
        ]),
      );
}

class _NoSessionError implements Exception {
  const _NoSessionError();
}

class _NoClinicError implements Exception {
  const _NoClinicError();
}

class _LoadFailedError implements Exception {
  const _LoadFailedError();
}

// أسباب فشل الربط التلقائي (بترجع من link_me_as_patient على السيرفر)
class _StaffNoClinicError implements Exception {
  const _StaffNoClinicError();
}

class _OtherClinicError implements Exception {
  const _OtherClinicError();
}

class _NoFileError implements Exception {
  const _NoFileError();
}

class _NoPhoneError implements Exception {
  const _NoPhoneError();
}

// الحساب موجود بس مش مربوط بأي عيادة (مش عضو ولا مريض مربوط).
// المريض يقدر يعمل ملف لنفسه هنا (مش بياخد ملف حد تاني: الملف بيتعمل باسمه هو).
class _NoClinicScreen extends StatefulWidget {
  final VoidCallback onRetry;
  final String reason; // '' مؤقت | staff | other_clinic | no_phone
  const _NoClinicScreen({super.key, required this.onRetry, this.reason = ''});
  @override
  State<_NoClinicScreen> createState() => _NoClinicScreenState();
}

class _NoClinicScreenState extends State<_NoClinicScreen> {
  bool busy = false;

  String get _msg {
    switch (widget.reason) {
      case 'staff':
        return L('الحساب ده حساب من فريق العيادة ومش مربوط بعضوية عيادة.\nسجّل خروج وادخل بحساب العيادة، أو كلّم مدير النظام.',
            'This is a staff account with no clinic membership.\nSign out and use the clinic account, or contact the admin.');
      case 'other_clinic':
        return L('حسابك مربوط بعيادة تانية، ومينفعش ينقل من هنا.\nسجّل خروج وادخل بحساب العيادة الصح.',
            "Your account is linked to another clinic and can't be moved here.\nSign out and use the right clinic account.");
      case 'no_phone':
        return L('مفيش رقم موبايل على حسابك، فمقدرناش نعملك ملف في العيادة.\nسجّل حساب جديد برقم موبايلك، أو كلّم العيادة.',
            "Your account has no phone number, so a clinic file couldn't be created.\nSign up again with your phone number, or contact the clinic.");
      case 'no_file':
        return L('مفيش ملف ليك في العيادة بالرقم ده.\nكلّم العيادة عشان يعملولك ملف برقمك، وبعدها ادخل تاني.',
            'There is no clinic file with your number yet.\nAsk the clinic to create your file, then sign in again.');
      case 'phone_taken':
        return L('رقمك مربوط بحساب تاني في العيادة.\nكلّم العيادة عشان يظبطوا الموضوع.',
            'Your number is linked to another account in the clinic.\nPlease contact the clinic.');
      default:
        return L('مقدرناش نربط حسابك بالعيادة دلوقتي.\nجرّب تاني، ولو المشكلة كملت كلّم العيادة.',
            "We couldn't link your account to the clinic right now.\nTry again, and contact the clinic if it keeps happening.");
    }
  }

  Future<void> linkMe() async {
    setState(() => busy = true);
    try {
      await sb.rpc('link_me_as_patient');
      if (!mounted) return;
      widget.onRetry();
    } catch (e) {
      if (!mounted) return;
      final s = e.toString();
      String m;
      if (s.contains('staff_account')) {
        m = L('الحساب ده حساب فريق عيادة ومش مربوط بعضوية. كلّم مدير النظام.',
            'This is a staff account with no clinic membership. Contact the admin.');
      } else if (s.contains('other_clinic')) {
        m = L('حسابك مربوط بعيادة تانية، ومينفعش ينقل من هنا.',
            "Your account is linked to another clinic and can't be moved here.");
      } else if (s.contains('no_file')) {
        m = L('مفيش ملف ليك في العيادة بالرقم ده. كلّم العيادة عشان يعملولك ملف.',
            'There is no clinic file with your number yet. Ask the clinic to create your file.');
      } else if (s.contains('phone_taken')) {
        m = L('رقمك مربوط بحساب تاني في العيادة. كلّم العيادة.',
            'Your number is linked to another account in the clinic. Please contact the clinic.');
      } else if (s.contains('not_signed_in')) {
        m = L('سجّل دخول تاني.', 'Please sign in again.');
      } else {
        m = L('الربط مش متاح دلوقتي. جرّب تاني أو كلّم العيادة.',
            "Linking isn't available right now. Try again or contact the clinic.");
      }
      toast(context, m);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'العيادة'),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.link_off_rounded, size: 44, color: Color(0xFF9AA3AE)),
              const SizedBox(height: 12),
              Text(_msg, textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 13.5, height: 1.6)),
              const SizedBox(height: 16),
              if (widget.reason.isEmpty) FilledButton.icon(
                onPressed: busy ? null : linkMe,
                icon: busy
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: Text(L('أنا مريض في العيادة دي — اربط حسابي', "I'm a patient here — link my account")),
                style: FilledButton.styleFrom(backgroundColor: kPrimary, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14)),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: busy ? null : widget.onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(L('إعادة المحاولة', 'Retry')),
              ),
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: () => sb.auth.signOut(),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text(L('تسجيل الخروج', 'Sign out')),
              ),
            ]),
          ),
        ),
      );
}

// فشل فحص الاشتراك: الشاشة دي بدل الداشبورد. مفيش فتح، مفيش قفل من غير دليل — بس محاولة تانية.
class SubCheckFailedScreen extends StatelessWidget {
  final VoidCallback onRetry;
  const SubCheckFailedScreen({super.key, required this.onRetry});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'العيادة'),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Panel(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.wifi_off_rounded, size: 46, color: Color(0xFF92400E)),
                  const SizedBox(height: 12),
                  mat.Text(L('مش قادرين نتأكد من حالة الاشتراك', "Couldn't confirm the subscription"),
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kInk), textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  mat.Text(
                      L('القراءة من السيرفر فشلت دلوقتي، فمش هنفتح الشاشة قبل ما نتأكد. جرّب تاني بعد شوية.',
                          "The server read failed, so the screen stays closed until we can confirm it. Try again in a moment."),
                      style: TextStyle(color: kMuted, fontSize: 13, height: 1.6), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: mat.Text(L('جرّب تاني', 'Try again')),
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextButton.icon(
                    onPressed: () => sb.auth.signOut(),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: mat.Text(L('تسجيل الخروج', 'Sign out'), style: TextStyle(color: kMuted)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}

// ---------------- doctor or patient ----------------
class RoleRouter extends StatefulWidget {
  const RoleRouter({super.key});
  @override
  State<RoleRouter> createState() => _RoleRouterState();
}

class _RoleRouterState extends State<RoleRouter> {
  Future<Map<String, dynamic>>? _f;
  AppLifecycleListener? _life;
  Timer? _subTimer;
  String _clinicId = '';
  // آخر قراءة لـ paid_until فشلت (شبكة/صلاحيات). فشل الفحص مش دليل إن الاشتراك سليم.
  bool subCheckFailed = false;

  @override
  void initState() {
    super.initState();
    _f = load();
    // تبديل العيادة من شاشة المريض: بنعيد التوجيه كله بالعيادة الجديدة.
    gClinicSwitch.addListener(_reload);
    // رجوع التطبيق للشاشة (من تاب تاني أو من الخلفية): بنعيد قراءة paid_until،
    // عشان القفل من لوحة المالك يبان من غير ما حد يقفل التطبيق ويفتحه.
    _life = AppLifecycleListener(onResume: _recheckOnResume);
    // شبكة أمان لو التطبيق فضل مفتوح ومحصلش resume (تاب على الويب مثلاً):
    // بنقرا paid_until لوحدها كل 3 دقايق، ومن غير ما نعيد بناء الشاشة إلا لو القفل اتغير.
    _subTimer = Timer.periodic(const Duration(minutes: 3), (_) => _lightSubCheck());
  }

  @override
  void dispose() {
    gClinicSwitch.removeListener(_reload);
    _subTimer?.cancel();
    _life?.dispose();
    super.dispose();
  }

  Future<void> _lightSubCheck() async {
    if (!mounted || sb.auth.currentUser == null || _clinicId.isEmpty) return;
    try {
      final sub = await sb.from('clinic_subscription').select('paid_until').eq('clinic_id', _clinicId).maybeSingle();
      final until = sub == null ? null : DateTime.tryParse(txt(sub['paid_until']));
      if (!mounted) return;
      final wasLocked = gSubPriceSet && gPaidUntil != null && gPaidUntil!.isBefore(DateTime.now());
      final nowLocked = gSubPriceSet && until != null && until.isBefore(DateTime.now());
      gPaidUntil = until;
      gPaidUntilClinic = _clinicId;
      if (wasLocked != nowLocked) setState(() {});
    } catch (_) {
      // فشل القراءة الخفيفة مش بيغيّر حاجة: القفل بيفضل على آخر حالة معروفة.
    }
  }

  void _recheckOnResume() {
    if (!mounted || sb.auth.currentUser == null) return;
    _reload();
  }

  void _reload() => setState(() { _f = load(); });

  /* عيادات الحساب. الأول من دالة السيرفر (بترجّع كل عيادة للحساب حتى لو
     المريض عنده ملف في أكتر من عيادة)، ولو الدالة لسه مش متشغّلة بنرجع للجدول. */
  Future<List<Map<String, dynamic>>> fetchMyClinics() async {
    try {
      final r = await sb.rpc('patient_my_clinics');
      final rows = List<dynamic>.from(r as List);
      final out = [for (final x in rows) if (x is Map) Map<String, dynamic>.from(x)];
      if (out.isNotEmpty) return out;
    } catch (_) {}
    return [for (final r in List<dynamic>.from(await sb.from('clinics').select().order('name'))) Map<String, dynamic>.from(r as Map)];
  }

  Future<Map<String, dynamic>> load() async {
    if (sb.auth.currentUser == null) throw const _NoSessionError();
    // بنصفّر حالة الدور قبل أي قراءة. من غير ده، لو حد سجّل دخول بحساب سكرتيرة
    // وبعدين خرج ودخل بحساب الدكتور من غير ما يعمل ريفريش للصفحة، gStaffMode
    // بيفضل true من الجلسة القديمة والدكتور بيتحسب سكرتيرة (شاشات الكشف والشارت بتتقفل).
    gStaffMode = false;
    gStaffRole = null;
    gIsPlatformAdmin = false;
    gVoltixBlockedNew = false;
    // ملاحظة: gPaidUntil مش بيتصفّر هنا. لو قراءة الاشتراك فشلت، بنسيب آخر قيمة معروفة
    // (بتاعة نفس العيادة) بدل ما نصفّرها — لأن الصفر معناه «مفيش انتهاء» وده بيفتح التطبيق.
    Map<String, dynamic>? clinic;
    var all = <Map<String, dynamic>>[];
    try {
      all = await fetchMyClinics();
    } catch (_) {
      throw const _LoadFailedError();
    }
    gMyClinics = all;
    /* جاي من لينك عيادة مش مربوطة بالحساب؟ بنربطها بالحساب قبل ما نختار،
       بدل ما اللينك يتجاهل والملف يفتح على عيادة تانية. */
    final linkClinic = gLinkClinic.trim();
    if (linkClinic.isNotEmpty && !all.any((c) => txt(c['id']) == linkClinic)) {
      try {
        final meta = sb.auth.currentUser?.userMetadata ?? const <String, dynamic>{};
        try {
          await sb.rpc('patient_link_clinic', params: {
            'p_clinic': linkClinic,
            'p_name': txt(meta['full_name']),
            'p_phone': txt(meta['phone']),
          });
        } catch (_) {
          // الدالة الجديدة لسه مش متشغّلة: بنرجع للطريق القديم (شغال لأول عيادة بس).
          await joinClinicFromLink(linkClinic, txt(meta['full_name']), txt(meta['phone']));
        }
        all = await fetchMyClinics();
        gMyClinics = all;
      } catch (_) {}
    }
    if (all.isNotEmpty) {
      // الترتيب: اللي المريض اختاره بنفسه، وبعده العيادة اللي في اللينك، وبعده الأولى.
      final saved = gSavedClinic;
      Map<String, dynamic>? pick;
      for (final c in all) {
        if (saved.isNotEmpty && txt(c['id']) == saved) pick = c;
      }
      if (pick == null) {
        for (final c in all) {
          if (linkClinic.isNotEmpty && txt(c['id']) == linkClinic) pick = c;
        }
      }
      pick ??= all.first;
      clinic = pick;
    }
    if (clinic == null) {
      // مفيش عيادة ظاهرة للحساب ده: بنحاول نربطه أوتوماتيك (المريض اللي لسه مسجل).
      // لو الحساب حساب فريق أو مربوط بعيادة تانية، السيرفر بيرفض وبينزل على شاشة بالسبب.
      try {
        if (gLinkClinic.isNotEmpty) {
          // جاي من لينك عيادة: بندخله العيادة دي بالتحديد (وبنعمل ملفه لو مش موجود).
          final meta = sb.auth.currentUser?.userMetadata ?? const <String, dynamic>{};
          await joinClinicFromLink(gLinkClinic, txt(meta['full_name']), txt(meta['phone']));
        } else {
          await sb.rpc('link_me_as_patient');
        }
      } catch (e) {
        final s = e.toString();
        if (s.contains('staff_account')) throw const _StaffNoClinicError();
        if (s.contains('other_clinic')) throw const _OtherClinicError();
        if (s.contains('no_phone') || s.contains('bad_phone')) throw const _NoPhoneError();
        if (s.contains('no_file')) throw const _NoFileError();
        if (s.contains('phone_taken')) throw const _NoFileError();
        if (s.contains('clinic_not_found')) {
          gLinkClinic = '';
          lsDel(kClinicLinkKey);
        }
        throw const _NoClinicError(); // خطأ مؤقت: الشاشة بتدي زرار محاولة تاني
      }
      try {
        clinic = await sb.from('clinics').select().limit(1).maybeSingle();
      } catch (_) {
        throw const _LoadFailedError();
      }
      if (clinic == null) throw const _NoClinicError();
    }
    gClinicName = txt(clinic['name']);
    // اللوجو من عمود اللوجو بس. صورة الدكتور مش بديل للوجو أبداً.
    gClinicLogo = txt(clinic['logo_url']);
    gClinicAddress = txt(clinic['address']);
    gClinicPhone = txt(clinic['phone']);
    gDefaultFee = amt(clinic['default_fee']);
    gSubPriceSet = amt(clinic['subscription_price']) > 0;
    gSubMonths = int.tryParse(txt(clinic['subscription_months'])) ?? 1;
    if (gSubMonths < 1) gSubMonths = 1;
    final me = sb.auth.currentUser!.id;
    final member = await sb.from('clinic_members').select().eq('clinic_id', clinic['id']).eq('user_id', me).maybeSingle();
    // نقل اللوجو العام يتم للدكتور العضو فقط، وليس للمريض أو السكرتير.
    if (member != null && member['role'] == 'doctor' &&
        txt(clinic['logo_url']).isNotEmpty && isClinicPhoto(txt(clinic['logo_url']))) {
      try {
        await ensurePublicLogo(clinic);
      } catch (_) {}
    }
    // الدكتور بنقراه من دالة clinic_doctor (مش من الجدول) عشان الجدول يتقفل على الأعضاء بس.
    Map? doc;
    try {
      final r = await sb.rpc('clinic_doctor', params: {'p_clinic': clinic['id']});
      final list = r is List ? r : (r is Map ? [r] : const []);
      if (list.isNotEmpty && list.first is Map) doc = Map<String, dynamic>.from(list.first as Map);
    } catch (_) {
      try {
        doc = await sb.from('clinic_members').select().eq('clinic_id', clinic['id']).eq('role', 'doctor').limit(1).maybeSingle();
      } catch (_) {}
    }
    try {
      final pa = await sb.from('platform_admins').select('user_id').eq('user_id', me).maybeSingle();
      gIsPlatformAdmin = pa != null;
    } catch (_) {
      gIsPlatformAdmin = false;
    }
    subCheckFailed = false;
    _clinicId = txt(clinic['id']);
    // نهاية التجربة = تاريخ إنشاء العيادة + ١٤ يوم (لو التاريخ موجود).
    final createdRaw = txt(clinic['created_at']);
    final created = createdRaw.isEmpty ? null : DateTime.tryParse(createdRaw);
    gTrialEnd = created == null ? null : DateTime(created.year, created.month, created.day).add(const Duration(days: kTrialDays));
    try {
      final sub = await sb.from('clinic_subscription').select('paid_until').eq('clinic_id', clinic['id']).maybeSingle();
      gPaidUntil = sub == null ? null : DateTime.tryParse(txt(sub['paid_until']));
      gPaidUntilClinic = txt(clinic['id']);
    } catch (e) {
      /* القراءة فشلت. فشل الفحص ميفتحش التطبيق أبداً:
         بنسيب آخر قيمة معروفة (لو بتاعة نفس العيادة) وبنعلّم إن الفحص فشل،
         والشاشة بتعرض «جرّب تاني» بدل الداشبورد.
         الاستثناء الوحيد: جدول الاشتراك نفسه مش موجود (تركيب قديم) — مفيش نظام اشتراك أصلاً. */
      final low = e.toString().toLowerCase();
      final missingTable = low.contains('42p01') || low.contains('does not exist') || low.contains('pgrst205');
      if (!missingTable) {
        subCheckFailed = true;
        if (gPaidUntilClinic != txt(clinic['id'])) gPaidUntil = null; // قيمة عيادة تانية: مش دليل
      }
    }
    // تنبيه الدكتور قبل انتهاء الاشتراك (أندرويد: إشعار محلي، الويب: صفر).
    if (member != null && member['role'] == 'doctor') {
      try {
        await localNotifySubscription(jsonEncode({
          'clinic': txt(clinic['name']),
          'paid_until': gPaidActive ? gPaidUntil?.toIso8601String() : null,
          'trial_end': gTrialEnd?.toIso8601String(),
        }));
      } catch (_) {}
    }
    return {'clinic': clinic, 'member': member, 'doctor': doc};
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: _f,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (s.hasError) {
            final e = s.error;
            if (e is _NoSessionError) return const AuthPage();
            if (e is _StaffNoClinicError) return _NoClinicScreen(onRetry: _reload, reason: 'staff');
            if (e is _OtherClinicError) return _NoClinicScreen(onRetry: _reload, reason: 'other_clinic');
            if (e is _NoPhoneError) return _NoClinicScreen(onRetry: _reload, reason: 'no_phone');
            if (e is _NoFileError) return _NoClinicScreen(onRetry: _reload, reason: 'no_file');
            if (e is _NoClinicError) return _NoClinicScreen(onRetry: _reload);
            return Scaffold(
              appBar: pageBar(context, 'العيادة'),
              body: LoadError(onRetry: _reload),
            );
          }
          final d = s.data!;
          if (d['member'] != null && d['member']['role'] == 'staff') {
            gStaffMode = true;
            gStaffRole = true;
            // فحص الاشتراك فشل: مش بنفتح الشاشة ومش بنقفل من غير دليل — بنطلب محاولة تانية.
            if (subCheckFailed) return SubCheckFailedScreen(onRetry: _reload);
            return VoltixGuard(clinic: d['clinic'], child: StaffShell(clinic: d['clinic']));
          }
          if (d['member'] != null) {
            gStaffMode = false;
            gStaffRole = false;
            /* القفل:
               ١) فيه سعر متحدد وتاريخه عدّى -> مقفول.
               ٢) مفيش سعر متحدد (0) -> «مش متظبّط»، مش «مجاني للأبد»: العيادة القديمة
                  بتتقفل برضه، والجديدة عندها ١٤ يوم سماح عشان تقدر تبدأ.
               (فشل قراءة الاشتراك ليه مساره لوحده تحت — مابيفتحش ولا بيقفل بالغلط.) */
            /* القفل: مفيش اشتراك مدفوع ساري، و(الاشتراك عدّى أو التجربة خلصت).
               التجربة ١٤ يوم من إنشاء العيادة — اليوم ال١٥ بيتقفل لو مفيش دفع. */
            final paidExpired = gPaidUntil != null && gPaidUntil!.isBefore(DateTime.now());
            final trialOver = gTrialEnd != null && !DateTime.now().isBefore(gTrialEnd!);
            if (!gPaidActive && (paidExpired || trialOver)) {
              return SubscriptionLock(clinic: d['clinic'], onPaid: _reload);
            }
            // معروف إنه منتهي؟ فوق. مش معروف؟ (فشل الفحص) مفيش داشبورد.
            if (subCheckFailed) return SubCheckFailedScreen(onRetry: _reload);
            return VoltixGuard(clinic: d['clinic'], child: DoctorShell(clinic: d['clinic']));
          }
          gStaffMode = false;
          gStaffRole = false;
          // مفتاح بالعيادة: لو المريض بدّل العيادة، الحالة القديمة (تقويم/ملف) تتبني من الأول.
          return PatientShell(key: ValueKey('ps' + txt(d['clinic']['id'])), clinic: d['clinic'], doctor: d['doctor']);
        },
      );
}

/* عيادة أقدم من عدد أيام؟ بنستخدمه لسماح الاشتراك اللي لسه ماتظبّطش.
   لو تاريخ الإنشاء مش موجود، مابنقفلش — أحسن من قفل عيادة بالغلط. */
bool clinicOlderThan(Map clinic, int days) {
  final raw = txt(clinic['created_at']);
  if (raw.isEmpty) return false;
  final d = DateTime.tryParse(raw);
  if (d == null) return false;
  return DateTime.now().difference(d).inDays >= days;
}

double gDefaultFee = 0;
// السعر والمدة اللي صاحب العيادة حاططهم للاشتراك. لو مفيش سعر متحدد، مفيش قفل خالص.
bool gSubPriceSet = false;
int gSubMonths = 1;

String subPriceLine(Map clinic) {
  final price = amt(clinic['subscription_price']);
  final months = int.tryParse(txt(clinic['subscription_months'])) ?? 1;
  if (price <= 0) return L('الاشتراك مفتوح من غير سعر متحدد.', 'This subscription has no price set.');
  return L('السعر: ' + money(price) + ' لمدة ' + '$months' + ' شهر',
      'Price: ' + money(price) + ' for $months month(s)');
}
String subDaysLeftTxt(int d) => d == 1
    ? L('باقي يوم واحد', '1 day left')
    : (d == 2 ? L('باقي يومين', '2 days left') : L('باقي ' + '$d' + ' أيام', '$d days left'));
// Subscription: the clinic's paid-until date (null = not set up / no lock).
DateTime? gPaidUntil;
// العيادة اللي القيمة دي بتاعتها. لو قراءة الاشتراك فشلت، مش بنستخدم قيمة عيادة تانية.
String gPaidUntilClinic = '';
// Platform owner: the only role that confirms subscription payments.
bool gIsPlatformAdmin = false;
// Secretary mode: the same screens, without the exam/chart buttons.
bool gStaffMode = false;
// دور المستخدم الحالي: null = لسه مش معروف، true = سكرتيرة، false = دكتور.
// أي widget بيرسم حاجة للدكتور بس بيستنى الإجابة (مش بيفترض دكتور).
bool? gStaffRole;

/* ===== المريض اللي عنده ملف في أكتر من عيادة =====
   الحساب واحد بالرقم، والملف لكل عيادة. لو الحساب مربوط بأكتر من عيادة،
   المريض بيختار العيادة اللي بيتصفحها، والاختيار بيتحفظ على الجهاز. */
List<Map<String, dynamic>> gMyClinics = const <Map<String, dynamic>>[];
const kViewClinicKey = 'view_clinic_v1';
final ValueNotifier<int> gClinicSwitch = ValueNotifier<int>(0);
String get gSavedClinic => (lsGet(kViewClinicKey) ?? '').trim();
void setViewClinic(String id) {
  final v = id.trim();
  if (v.isEmpty) return;
  lsSet(kViewClinicKey, v);
}

// ===================== Voltix: بوابة الاشتراك المركزية =====================
// كل حاجة في مكان واحد: لما مشروع فولتكس يتعمل بنحط الرابط والمفتاح هنا وخلاص.
const kVoltixUrl = vx.voltixUrl;
const kVoltixKey = vx.voltixKey;
// كود العيادة: بيتولّد أول تشغيل ويتحفظ، وبيفضل ثابت بعد كده.
String gVoltixClinicCode = '';
String get kVoltixClinicCode => gVoltixClinicCode;
const kVoltixStatusRpc = '/rest/v1/rpc/voltix_clinic_status';
const kVoltixPaymentRpc = '/rest/v1/rpc/voltix_submit_payment_request';
const kVoltixProofBucket = 'subscription-proofs'; // قديم/مش مستخدم — الرفع بقى على bucket مشروع العيادة نفسه
const kVoltixPaymentsTable = 'voltix_payments'; // للمرجع بس — بنكتب من خلال الـRPC
const kVoltixGraceHours = 72; // مدة السماح للشغل بدون تأكيد (بنسجّل بيها بس، مش بنقفل بيها)
const kVoltixLockAllWork = true; // true = القفل يمنع كل حاجة · false = يمنع الشغل الجديد بس
const kVoltixSupportPhone = '+201119595332';
const kVoltixCacheKey = 'voltix_status_v1';
const kVoltixPendingProof = 'voltix_proof_pending_v1';

class VoltixStatus {
  final String status; // active | trial | expired | suspended | unknown
  final DateTime? until;
  final DateTime checkedAt;
  final bool fresh; // true = جاية من فولتكس دلوقتي، false = من الكاش
  const VoltixStatus({required this.status, this.until, required this.checkedAt, this.fresh = false});
  bool get isActive => status == 'active' || status == 'trial';
  bool get blocked {
    if (isActive) return until != null && until!.isBefore(DateTime.now());
    // unknown = فولتكس ردّ ومش عارف العيادة -> مقفول.
    // (لو الشبكة قطعت مش بنوصل هنا أصلاً: بنرجع آخر حالة معروفة.)
    return status == 'expired' || status == 'suspended' || status == 'unknown';
  }
  bool get stale => DateTime.now().difference(checkedAt).inHours >= kVoltixGraceHours;
  Map<String, dynamic> toJson() => {'status': status, 'until': until?.toIso8601String(), 'at': checkedAt.toIso8601String()};
  static VoltixStatus? fromJson(String? raw, {bool fresh = false}) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final m = jsonDecode(raw);
      if (m is! Map) return null;
      return VoltixStatus(
        status: (m['status'] ?? 'unknown').toString(),
        until: DateTime.tryParse((m['until'] ?? '').toString()),
        checkedAt: DateTime.tryParse((m['at'] ?? '').toString()) ?? DateTime.now(),
        fresh: fresh,
      );
    } catch (_) {
      return null;
    }
  }
}

// الشغل الجديد بيتقفل لما الاشتراك متوقف و kVoltixLockAllWork = false.
bool gVoltixBlockedNew = false;

String get _voltixBase => kVoltixUrl.replaceAll(RegExp(r'/+$'), '');
bool get voltixConfigured => _voltixBase.isNotEmpty;

Future<VoltixStatus?> voltixCheck() async {
  if (gVoltixClinicCode.isEmpty) gVoltixClinicCode = await vx.voltixClinicCode();
  final st = await vx.voltixClinicStatus(gVoltixClinicCode);
  if (st == null) return VoltixStatus.fromJson(lsGet(kVoltixCacheKey));
  final v = VoltixStatus(status: st.status, until: st.renewsOn, checkedAt: st.checkedAt, fresh: st.fresh);
  lsSet(kVoltixCacheKey, jsonEncode(v.toJson()));
  return v;
}

// أول تشغيل: نسجّل العيادة في فولتكس (كود جديد = تجربة ١٤ يوم).
Future<void> voltixEnsureRegistered(Map clinic) async {
  if (gVoltixClinicCode.isEmpty) gVoltixClinicCode = await vx.voltixClinicCode();
  if (lsGet(kVoltixCacheKey) != null) return;
  try {
    await vx.clinicRegister(
      code: gVoltixClinicCode,
      doctorName: doctorName(clinic),
      phone: txt(clinic['phone']).isEmpty ? null : txt(clinic['phone']),
    );
  } catch (_) {}
}

String voltixSupportWa() {
  final p = kVoltixSupportPhone.replaceAll('+', '').replaceAll(' ', '');
  return 'https://wa.me/' + p + '?text=' + Uri.encodeComponent('السلام عليكم، بخصوص اشتراك العيادة (' + kVoltixClinicCode + ')');
}
/* فترة تجربة ١٤ يوم من تاريخ إنشاء العيادة. في آخر ٣ أيام تنبيه كل يوم،
   وفي اليوم ال١٥ لو مفيش اشتراك مدفوع بتتقفل. */
const kTrialDays = 14;
DateTime? gTrialEnd;
bool get gPaidActive => gPaidUntil != null && gPaidUntil!.isAfter(DateTime.now());
bool get gOnTrial => !gPaidActive && gTrialEnd != null;
int get gTrialLeft {
  final e = gTrialEnd;
  if (e == null) return 999;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final end = DateTime(e.year, e.month, e.day);
  return end.difference(today).inDays;
}
String get gSubWarnLine {
  if (gPaidUntil != null) {
    if (gDaysLeft <= 0) return L('الاشتراك خلص', 'Subscription expired');
    return L('باقي $gDaysLeft أيام على الاشتراك', 'Subscription ends in $gDaysLeft days');
  }
  if (gTrialLeft <= 0) return L('التجربة خلصت', 'Trial ended');
  if (gTrialLeft == 1) return L('فاضل يوم في التجربة', '1 day left in the trial');
  if (gTrialLeft == 2) return L('فاضل يومين في التجربة', '2 days left in the trial');
  return L('فاضل $gTrialLeft أيام في التجربة', '$gTrialLeft days left in the trial');
}

int get gDaysLeft {
  if (gPaidUntil == null) return 999;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final end = DateTime(gPaidUntil!.year, gPaidUntil!.month, gPaidUntil!.day);
  return end.difference(today).inDays;
}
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
    backgroundColor: kSurface,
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
            mat.Text(L('تحصيل جديد', 'New payment'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kInk)),
            const SizedBox(height: 4),
            mat.Text(widget.patientName, style: TextStyle(color: kMuted)),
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
// التشخيص من الشارت: بيتحسب مرة وبيتخزن، عشان شاشة الزيارة تفتح والتشخيص جاهز.
final Map<String, String> gDiagCache = {};

Future<String> chartDiagnosis(String patientId) async {
  final rows = List<dynamic>.from(await sb.from('tooth_status').select('tooth, status, surfaces').eq('patient_id', patientId));
  final byStatus = <String, Set<String>>{};
  void add(String st, String tooth) {
    if (st.isEmpty || st == 'healthy' || tooth.isEmpty) return;
    byStatus.putIfAbsent(st, () => <String>{}).add(tooth);
  }

  for (final r in rows) {
    final tooth = txt(r['tooth']);
    final sf = r['surfaces'];
    Map? sm;
    if (sf is Map) {
      sm = sf;
    } else if (sf is String && sf.trim().startsWith('{')) {
      try {
        final d = jsonDecode(sf);
        if (d is Map) sm = d;
      } catch (_) {}
    }
    // المرض المخصص: حالته other والنص في surfaces._cond، فبنعرض النص نفسه
    var st0 = txt(r['status']);
    if (st0 == 'other') {
      final c = sm != null ? txt(sm['_cond']) : '';
      if (c.isNotEmpty) st0 = c;
    }
    add(st0, tooth);
    sm?.forEach((k, v) {
      if (v is String && kToothStatus.containsKey(v)) add(v, tooth);
    });
  }
  if (byStatus.isEmpty) return '';
  const order = ['cavity', 'root_canal', 'extraction', 'filling', 'crown', 'implant', 'missing'];
  final keys = byStatus.keys.toList()
    ..sort((a, b) {
      final ia = order.indexOf(a), ib = order.indexOf(b);
      return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
    });
  final parts = <String>[];
  for (final k in keys) {
    final teeth = byStatus[k]!.toList()..sort((a, b) => (int.tryParse(a) ?? 0).compareTo(int.tryParse(b) ?? 0));
    final label = L(kToothStatus[k]?[0] as String? ?? k, kToothStatus[k]?[1] as String? ?? k);
    parts.add(label + ': ' + teeth.join('، '));
  }
  return parts.join('  ·  ');
}

// =================== داشبورد السكرتيرة (بند ١٤) ===================
/* مصدر واحد لفلوس السكرتيرة: نفس الاستعلام بيغذي الرقم اللي بره والقايمة اللي جوه
   وكشف الحساب. الفلترة: اللي استلمته هي (received_by) وغير ملغي. */
Future<List<dynamic>> secretaryPayments(DateTime from, {DateTime? to}) async {
  var q = sb
      .from('payments')
      .select('*, patients(full_name)')
      .eq('received_by', sb.auth.currentUser!.id)
      .gte('created_at', from.toUtc().toIso8601String());
  if (to != null) q = q.lt('created_at', to.toUtc().toIso8601String());
  final rows = List<dynamic>.from(await q.order('created_at', ascending: false).limit(2000));
  return [for (final r in rows) if (r['voided'] != true) r];
}

double sumAmounts(List<dynamic> rows) {
  var t = 0.0;
  for (final r in rows) {
    t += amt(r['amount']);
  }
  return t;
}

class SecretaryHome extends StatefulWidget {
  final Map clinic;
  const SecretaryHome({super.key, required this.clinic});
  @override
  State<SecretaryHome> createState() => _SecretaryHomeState();
}

class _SecretaryHomeState extends State<SecretaryHome> {

  /* التحديث التلقائي - الشاشة بتعيد تحميل نفسها لوحدها:
     أول ما ترجع للتركيز (تبويب أو نافذة تانية وترجع)، وكل ١٥ ثانية.
     الهدف: أي حاجة السكرتيرة بتسجّلها تظهر عند الدكتور، وأي حاجة الدكتور
     بيسجّلها تظهر عند السكرتيرة، من غير ما حد يدوس ريفريش. */
  Timer? _auto;
  AppLifecycleListener? _life;

  void _autoStart() {
    _auto?.cancel();
    _auto = Timer.periodic(const Duration(seconds: 60), (_) {
      if (autoAllowed('secretary')) _autoReload();
    });
    _life?.dispose();
    _life = AppLifecycleListener(onResume: _autoReload);
  }

  void _autoReload() {
    if (!mounted) return;
    setState(() {
      f = load();
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
    _life?.dispose();
    super.dispose();
  }

  late Future<Map<String, dynamic>> f;
  bool busy = false;
  String get cid => widget.clinic['id'].toString();

  @override
  void initState() {
    super.initState();
    f = load();
    _autoStart();
  }

  Future<Map<String, dynamic>> load() async {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final yest = DateTime(n.year, n.month, n.day - 1);
    final appts = await loadTodayAppts();
    final pats = await sb.from('patients').select('id').eq('clinic_id', cid);
    final vis = await sb.from('visits').select('id').eq('clinic_id', cid).gte('visit_date', DateTime(n.year, n.month, 1).toUtc().toIso8601String());
    final s0 = DateTime(n.year, n.month, n.day - 29);
    List<dynamic> wv = [], wp = [], wc = [];
    try {
      wv = List<dynamic>.from(await sb.from('visits').select('visit_date, appointment_id, fee, paid, paid_amount').eq('clinic_id', cid).gte('visit_date', s0.toUtc().toIso8601String()));
      wp = List<dynamic>.from(await sb.from('payments').select('created_at, amount, voided, appointment_id').eq('clinic_id', cid).gte('created_at', s0.toUtc().toIso8601String()));
      wc = List<dynamic>.from(await sb.from('patient_charges').select('created_at, title, amount, paid_amount').eq('clinic_id', cid).gte('created_at', s0.toUtc().toIso8601String()));
    } catch (_) {}
    final payAppts = {for (final x in wp) if (x['voided'] != true && x['appointment_id'] != null) txt(x['appointment_id'])};
    final days = List<double>.filled(7, 0);
    final start = DateTime(n.year, n.month, n.day - 6);
    double collected = 0;
    /* «تحصيل النهاردة» بقى من نفس `add()` تحت — نفس دالة الإيراد اللي شاشة
       الحسابات بتستخدمها، عشان مايبقاش عندنا أكتر من رقم لمعنى واحد. */
    void add(dynamic ts, double a) {
      if (ts == null) return;
      final d = dt(ts);
      final dd = DateTime(d.year, d.month, d.day);
      final idx = dd.difference(start).inDays;
      if (idx >= 0 && idx < 7) days[idx] += a;
      if (dd == today) collected += a;
    }

    final svc = <String, double>{};
    for (final v in wv) {
      if (!payAppts.contains(txt(v['appointment_id']))) add(v['visit_date'], vPaid(v));
    }
    for (final x in wp) {
      if (x['voided'] != true) add(x['created_at'], amt(x['amount']));
    }
    for (final x in wc) {
      add(x['created_at'], amt(x['paid_amount']));
      final t = txt(x['title']).split(' - ').first.trim();
      if (t.isNotEmpty) svc[t] = (svc[t] ?? 0) + amt(x['amount']);
    }
    final top = svc.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    double expToday = 0;
    try {
      final ex = List<dynamic>.from(await sb.from('clinic_expenses').select('amount, spent_on').eq('clinic_id', cid).gte('spent_on', isoDate(start)));
      for (final e in ex) {
        if (txt(e['spent_on']).startsWith(isoDate(today))) expToday += amt(e['amount']);
      }
    } catch (_) {}

    Map? dr, prev;
    try {
      final rows = List<dynamic>.from(await sb.from('cash_drawer').select('*').eq('clinic_id', cid).gte('day', isoDate(yest)));
      for (final r in rows) {
        if (txt(r['day']).startsWith(isoDate(today))) dr = r as Map;
        if (txt(r['day']).startsWith(isoDate(yest))) prev = r as Map;
      }
    } catch (_) {}
    final opening = dr != null ? amt(dr['opening']) : (prev != null && prev['closing'] != null ? amt(prev['closing']) : 0.0);

    double debt = 0;
    int debtN = 0;
    try {
      final ch = List<dynamic>.from(await sb.from('patient_charges').select('patient_id, amount, paid_amount').eq('clinic_id', cid).limit(5000));
      final per = <String, double>{};
      for (final x in ch) {
        final k = txt(x['patient_id']);
        per[k] = (per[k] ?? 0) + amt(x['amount']) - amt(x['paid_amount']);
      }
      for (final e in per.entries) {
        if (e.value > 0.5) {
          debt += e.value;
          debtN++;
        }
      }
    } catch (_) {}

    int procs = 0;
    double chair = 0;
    try {
      final pr = List<dynamic>.from(await sb.from('procedures').select('price').eq('clinic_id', cid));
      procs = pr.length;
      final c = await sb.from('clinics').select('chair_minute_cost').eq('id', cid).maybeSingle();
      chair = c == null ? 0 : amt(c['chair_minute_cost']);
    } catch (_) {}

    /* الرقم الواحد بتاع «إيراد النهاردة»: من السيرفر (clinic_period_totals) — نفس
       الدالة اللي شاشة الإقفال والحسابات بتستخدمها. مش بنجمع في الواجهة تاني. */
    Map<String, dynamic> period = {};
    try {
      final pr = await sb.rpc('clinic_period_totals', params: {'p_clinic': cid});
      if (pr is Map) period = Map<String, dynamic>.from(pr);
    } catch (_) {}
    if (period['total'] != null) collected = amt(period['total']);

    return {
      'appts': appts,
      'patients': (pats as List).length,
      'monthVisits': (vis as List).length,
      'days': days,
      'collected': collected,
      'periodStart': txt(period['period_start']),
      'legacyMoney': amt(period['legacy_visits']) + amt(period['legacy_charges']),
      'top': top.take(4).toList(),
      'expToday': expToday,
      'opening': opening,
      'closed': dr != null && dr['closed_at'] != null,
      'debt': debt,
      'debtN': debtN,
      'procs': procs,
      'chair': chair,
    };
  }

  void reload() => setState(() => f = load());

  Future<void> go(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    reload();
  }

  Future<void> setOpening(num v) async {
    setState(() => busy = true);
    try {
      final today = isoDate(DateTime.now());
      final ex = List<dynamic>.from(await sb.from('cash_drawer').select('id').eq('clinic_id', cid).eq('day', today));
      if (ex.isEmpty) {
        await sb.from('cash_drawer').insert({'clinic_id': cid, 'day': today, 'opening': v, 'created_by': sb.auth.currentUser?.id});
      } else {
        await sb.from('cash_drawer').update({'opening': v}).eq('id', ex.first['id']);
      }
      if (mounted) toast(context, L('اتحفظ رصيد الافتتاح', 'Opening balance saved'));
    } catch (e) {
      if (mounted) toast(context, L('مش قادر أحفظ: ', "Couldn't save: ") + e.toString());
    }
    if (mounted) {
      setState(() => busy = false);
      f = load();
    }
  }

  Future<void> askOpening(num current) async {
    final c = TextEditingController(text: current == 0 ? '' : current.toStringAsFixed(0));
    final v = await showDialog<num>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: mat.Text(L('رصيد افتتاحي للدرج', 'Drawer opening balance'), style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(controller: c, keyboardType: TextInputType.number, decoration: deco(L('المبلغ', 'Amount'), Icons.payments_outlined)),
          const SizedBox(height: 8),
          Text(L('ده اللي في الدرج أول اليوم. سايبه فاضي = صفر.', 'Cash in the drawer at the start of the day. Empty = zero.'), style: TextStyle(color: kMuted, fontSize: 12)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: mat.Text(L('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, amt(c.text)), child: mat.Text(L('حفظ', 'Save'))),
        ],
      ),
    );
    if (v != null) await setOpening(v);
  }

  Future<void> closeDay(Map<String, dynamic> d) async {
    final opening = amt(d['opening']);
    final closing = opening + amt(d['collected']) - amt(d['expToday']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: mat.Text(L('إقفال اليوم؟', 'Close the day?'), style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(L('الدرج فيه دلوقتي ', 'The drawer holds ') + money(closing) + L(' ج', ' EGP'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 8),
          Text(L('بعد الإقفال اليوم ميتعدلش تاني، والرصيد ده هو الافتتاحي لبكرة.', "After closing, the day cannot be edited, and this becomes tomorrow's opening balance."), style: TextStyle(color: kMuted, fontSize: 12, height: 1.5)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('لا', 'No'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('أيوه، إقفال', 'Close it'))),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => busy = true);
    try {
      final n = DateTime.now();
      final today = isoDate(n);
      final tomorrow = isoDate(DateTime(n.year, n.month, n.day + 1));
      final rows = List<dynamic>.from(await sb.from('cash_drawer').select('id').eq('clinic_id', cid).eq('day', today));
      final payload = {'closed_at': DateTime.now().toUtc().toIso8601String(), 'closing': closing, 'closed_by': sb.auth.currentUser?.id};
      if (rows.isEmpty) {
        await sb.from('cash_drawer').insert({'clinic_id': cid, 'day': today, 'opening': opening, 'created_by': sb.auth.currentUser?.id, ...payload});
      } else {
        await sb.from('cash_drawer').update(payload).eq('id', rows.first['id']);
      }
      final nxt = List<dynamic>.from(await sb.from('cash_drawer').select('id').eq('clinic_id', cid).eq('day', tomorrow));
      if (nxt.isEmpty) {
        await sb.from('cash_drawer').insert({'clinic_id': cid, 'day': tomorrow, 'opening': closing, 'created_by': sb.auth.currentUser?.id});
      } else {
        await sb.from('cash_drawer').update({'opening': closing}).eq('id', nxt.first['id']);
      }
      if (mounted) toast(context, L('اتقفل اليوم ✅', 'Day closed ✅'));
    } catch (e) {
      if (mounted) toast(context, L('مش قادر أقفل: ', "Couldn't close: ") + e.toString());
    }
    if (mounted) {
      setState(() => busy = false);
      f = load();
    }
  }

  Widget tile(String label, String value, IconData icon, Color color, VoidCallback onTap) => Expanded(
        child: Panel(
          onTap: onTap,
          padding: const EdgeInsets.all(13),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(value, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: kInk))),
              ]),
            ),
          ]),
        ),
      );

  Widget pair(Widget a, Widget b) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(width: 10), b])),
      );

  Widget drawerCard(Map<String, dynamic> d) {
    final opening = amt(d['opening']);
    final collected = amt(d['collected']);
    final exp = amt(d['expToday']);
    final now = opening + collected - exp;
    final closed = d['closed'] == true;
    return Panel(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(L('درج النقدية', 'Cash drawer'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: closed ? const Color(0xFFDCFCE7) : kPrimary.withAlpha(24), borderRadius: BorderRadius.circular(10)),
            child: Text(closed ? L('مقفول', 'Closed') : L('النهاردة', 'Today'), style: TextStyle(color: closed ? const Color(0xFF15803D) : kPrimary, fontSize: 11.5, fontWeight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 10),
        InkWell(
          onTap: closed || busy ? null : () => askOpening(opening),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Expanded(child: Text(L('رصيد افتتاحي', 'Opening balance'), style: TextStyle(color: kMuted, fontSize: 12.5, fontWeight: FontWeight.w700))),
              Text(money(opening) + L(' ج', ' EGP'), style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 13.5)),
              if (!closed) ...[
                const SizedBox(width: 8),
                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: kSurface, borderRadius: BorderRadius.circular(9), border: Border.all(color: kLine)), child: Text(L('تعديل', 'Edit'), style: TextStyle(color: kPrimary, fontSize: 10.5, fontWeight: FontWeight.w800))),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(L('مدفوعات النهاردة', "Today's payments"), style: TextStyle(color: kMuted, fontSize: 12.5, fontWeight: FontWeight.w600)),
          Text('+ ' + money(collected), style: const TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.w800, fontSize: 13)),
        ]),
        const SizedBox(height: 4),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(L('مصاريف النهاردة', "Today's expenses"), style: TextStyle(color: kMuted, fontSize: 12.5, fontWeight: FontWeight.w600)),
          Text('− ' + money(exp), style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w800, fontSize: 13)),
        ]),
        const SizedBox(height: 10),
        const Divider(height: 1),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(money(now) + L(' ج', ' EGP'), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: kInk)),
              Text(L('الرصيد الحالي في الدرج', 'Cash in the drawer now'), style: TextStyle(color: kMuted, fontSize: 11.5, fontWeight: FontWeight.w700)),
            ]),
          ),
          Icon(Icons.point_of_sale_rounded, color: kPrimary, size: 26),
        ]),
        const SizedBox(height: 10),
        if (!closed)
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(backgroundColor: kPrimary.withAlpha(24), foregroundColor: kPrimary, minimumSize: const Size.fromHeight(46)),
              onPressed: busy ? null : () => closeDay(d),
              child: Text(L('إقفال اليوم', 'Close the day'), style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          )
        else
          Text(L('اليوم ده مقفول ومينفعش يتعدل.', 'This day is closed and cannot be changed.'), style: TextStyle(color: kMuted, fontSize: 12)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: FutureBuilder<Map<String, dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            final d = s.data!;
            final all = d['appts'] as List<dynamic>;
            final live = all.where((a) => a['status'] != 'cancelled').toList();
            final waiting = live.where((a) => a['status'] == 'arrived').length;
            final days = List<double>.from(d['days'] as List);
            final top = List<MapEntry<String, double>>.from(d['top'] as List);
            // الرقم اللي برا = إيراد النهاردة بس (آخر خانة في `days`)، مش مجموع الأسبوع.
            final revTotal = days.isEmpty ? 0.0 : days.last;
            final n = DateTime.now();
            final labels = [for (int i = 0; i < 7; i++) DateFormat('d/M', loc).format(DateTime(n.year, n.month, n.day - 6 + i))];
            const cols = [Color(0xFF8B7CF6), Color(0xFF93C5FD), Color(0xFFF5C98B), Color(0xFF86D9B5)];
            return RefreshIndicator(
              onRefresh: () async => reload(),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 116), children: [
                mat.Text(L('لوحة التحكم', 'Dashboard'), style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, color: kInk)),
                mat.Text(L('أهلاً 👋  ', 'Hello 👋  ') + DateFormat('EEEE d MMMM', loc).format(DateTime.now()), style: TextStyle(color: kMuted, fontSize: 13)),
                const SizedBox(height: 12),
                pair(
                  tile(L('حجوزات النهاردة', 'Appointments today'), live.length.toString(), Icons.event_available_rounded, const Color(0xFF3B82F6),
                      () => go(TodayApptsPage(clinic: widget.clinic, title: 'حجوزات النهاردة'))),
                  tile(L('انتظار عند الدكتور', 'Waiting for the doctor'), waiting.toString(), Icons.hourglass_bottom_rounded, const Color(0xFFD97706),
                      () => go(TodayApptsPage(clinic: widget.clinic, title: 'منتظر الكشف', status: 'booked'))),
                ),
                pair(
                  tile(L('كل المرضى', 'Total patients'), d['patients'].toString(), Icons.groups_rounded, kPrimary,
                      () => go(Scaffold(body: PatientsTab(clinicId: cid)))),
                  tile(L('إيراد النهاردة', 'Revenue today'), money(d['collected']), Icons.account_balance_wallet_rounded, const Color(0xFF16A34A),
                      () => go(DayClosingPage(clinicId: cid))),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 6, right: 4),
                  child: Text(
                    L('من آخر إقفال', 'Since last closing') +
                        (DateTime.tryParse(txt(d['periodStart'])) == null
                            ? ''
                            : ' — ' + DateFormat('d MMMM, h:mm a', loc).format(DateTime.parse(txt(d['periodStart'])).toLocal())) +
                        (amt(d['legacyMoney']) > 0 ? L('  •  منها ${money(d['legacyMoney'])} كشوف وبنود قديمة', '') : ''),
                    style: TextStyle(color: kMuted, fontSize: 11.5),
                  ),
                ),
                drawerCard(d),
                const SizedBox(height: 12),
                Panel(
                  padding: const EdgeInsets.all(16),
                  onTap: () => go(RevenuePage(clinicId: cid)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(L('الإيراد', 'Revenue'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: kPrimary.withAlpha(24), borderRadius: BorderRadius.circular(10)),
                        child: Text(L('النهاردة', 'Today'), style: const TextStyle(color: kPrimary, fontSize: 11.5, fontWeight: FontWeight.w800)),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(money(revTotal), style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: kInk)),
                      const SizedBox(width: 6),
                      Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(L('جنيه', 'EGP'), style: TextStyle(color: kMuted, fontSize: 12.5))),
                    ]),
                    const SizedBox(height: 10),
                    SizedBox(height: 104, width: double.infinity, child: Directionality(textDirection: TextDirection.ltr, child: CustomPaint(painter: _AreaPainter(days)))),
                    const SizedBox(height: 6),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (final l in labels) Text(l, style: TextStyle(color: kMuted, fontSize: 10.5))]),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                Panel(
                  padding: const EdgeInsets.all(16),
                  onTap: () => go(ServicesPage(clinicId: cid)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(L('أكتر الخدمات', 'Top services'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk))),
                      Text(L('آخر 30 يوم', 'Last 30 days'), style: TextStyle(color: kMuted, fontSize: 11.5)),
                    ]),
                    const SizedBox(height: 10),
                    Center(
                      child: SizedBox(
                        width: 132,
                        height: 132,
                        child: Stack(alignment: Alignment.center, children: [
                          CustomPaint(size: const Size(132, 132), painter: _DonutPainter([for (final e in top) e.value], cols)),
                          Column(mainAxisSize: MainAxisSize.min, children: [
                            Text(top.length.toString(), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: kInk)),
                            Text(L('خدمات', 'services'), style: TextStyle(color: kMuted, fontSize: 11)),
                          ]),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (top.isEmpty) Center(child: Text(L('لسه مفيش بيانات', 'No data yet'), style: TextStyle(color: kMuted, fontSize: 12.5))),
                    Wrap(spacing: 12, runSpacing: 6, children: [
                      for (int i = 0; i < top.length; i++)
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Container(width: 8, height: 8, decoration: BoxDecoration(color: cols[i % cols.length], shape: BoxShape.circle)),
                          const SizedBox(width: 6),
                          ConstrainedBox(constraints: const BoxConstraints(maxWidth: 130), child: Text(top[i].key, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: kMuted))),
                        ]),
                    ]),
                  ]),
                ),
                const SizedBox(height: 12),
                pair(
                  tile(L('زيارات الشهر', 'Visits this month'), d['monthVisits'].toString(), Icons.medical_services_outlined, kPrimary,
                      () => go(MonthVisitsPage(clinic: widget.clinic, title: 'زيارات الشهر', mode: 'all'))),
                  tile(L('متابعات', 'Follow-ups'), L('عرض', 'View'), Icons.update_rounded, kCoral, () => go(const FollowUps())),
                ),
                InstallmentsCard(clinicId: cid),
                Panel(
                  padding: const EdgeInsets.all(16),
                  onTap: () => go(ProceduresPage(clinic: widget.clinic)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(L('قائمة الأسعار ووقت الكرسي', 'Price list & chair time'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: kPrimary.withAlpha(24), borderRadius: BorderRadius.circular(10)),
                        child: Text(L('${d['procs']} خدمة', "${d['procs']} services"), style: const TextStyle(color: kPrimary, fontSize: 11.5, fontWeight: FontWeight.w800)),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(L('تكلفة دقيقة الكرسي', 'Chair minute cost'), style: TextStyle(color: kMuted, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      Text(d['chair'] == 0 ? L('مش متحددة', 'Not set') : money(d['chair']) + L(' ج / دقيقة', ' EGP / min'), style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 13)),
                    ]),
                  ]),
                ),
                const SizedBox(height: 12),
                Panel(
                  padding: const EdgeInsets.all(16),
                  onTap: () => go(RouteScaffold(child: DebtsPage(clinicId: cid))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(L('الأقساط والمتأخرات', 'Instalments & debts'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: kCoral.withAlpha(28), borderRadius: BorderRadius.circular(10)),
                        child: Text(L('${d['debtN']} مرضى', "${d['debtN']} patients"), style: const TextStyle(color: kCoral, fontSize: 11.5, fontWeight: FontWeight.w800)),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text(L('إجمالي المتأخر', 'Total outstanding'), style: TextStyle(color: kMuted, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      Text(money(d['debt']) + L(' ج', ' EGP'), style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w900, fontSize: 15)),
                    ]),
                  ]),
                ),
                UpcomingCard(clinic: widget.clinic),
                const SizedBox(height: 4),
                Panel(
                  onTap: () => go(MyPayments(clinicId: cid)),
                  child: Row(children: [
                    const Icon(Icons.receipt_long_rounded, color: kPrimary),
                    const SizedBox(width: 10),
                    Expanded(child: Text(L('آخر تحصيلاتي', 'My latest collections'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk))),
                    Icon(Icons.chevron_left_rounded, color: kMuted),
                  ]),
                ),
              ]),
            );
          },
        ),
      );
}

class StaffShell extends StatefulWidget {
  final Map clinic;
  const StaffShell({super.key, required this.clinic});
  @override
  State<StaffShell> createState() => _StaffShellState();
}

class _StaffShellState extends State<StaffShell> {
  int i = 0;

  // Secretary adds a patient (name + phone). Patients are the only record a
  // secretary may create; medical files stay doctor-only by RLS.
  Future<void> addPatient() async {
    if (gVoltixBlockedNew) {
      toast(context, L('الاشتراك متوقف — مفيش إضافة جديدة لحد التجديد.', 'Subscription paused — no new entries until renewal.'));
      return;
    }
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
    if (ok != true || name.text.trim().isEmpty) return;
    if (!isValidPhone(phone.text)) {
      if (mounted) toast(context, 'رقم الموبايل لازم 11 رقم ويبدأ بـ 01');
      return;
    }
    Map? dup;
    try {
      dup = await findDuplicatePatient(widget.clinic['id'].toString(), name: name.text, phone: phone.text);
    } catch (_) {
      if (mounted) toast(context, L('فشل التحقق من تكرار الاسم أو الرقم. ما ضفتش المريض. جرّب تاني.', 'Could not check for a duplicate name or phone. The patient was not added. Please try again.'));
      return;
    }
    if (dup != null) {
      if (mounted) toast(context, duplicatePatientMsg(dup));
      return;
    }
    try {
      final row = await sb.from('patients').insert({
        'clinic_id': widget.clinic['id'].toString(),
        'full_name': name.text.trim(),
        'phone': normPhone(phone.text),
      }).select('id').single();
      final pid = txt((row as Map)['id']);
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) => PatientLoginResult(patientId: pid, name: name.text.trim(), phone: normPhone(phone.text), clinicId: widget.clinic['id'].toString()),
      );
    } catch (e) {
      if (mounted) {
        toast(context, isDupErr(e)
            ? L('فيه ملف بالرقم ده بالفعل في العيادة. افتحه بدل ما تضيف واحد جديد.', 'A file with this number already exists in this clinic. Open it instead.')
            : 'مش قادر أضيف المريض: $e');
      }
    }
    if (mounted) setState(() {});
  }

  void openMenu() {
    final cid = widget.clinic['id'].toString();
    showModalBottomSheet(
      context: context,
      backgroundColor: kSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) {
        Widget it(IconData ic, String ar, String en, Widget page) => ListTile(
              leading: Icon(ic, color: kPrimary),
              title: mat.Text(L(ar, en), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => page));
              },
            );
        return SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 4),
            Align(alignment: AlignmentDirectional.centerStart, child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ShellBackBar(onTap: () => Navigator.pop(ctx)),
            )),
            it(Icons.lock_clock_rounded, 'إقفال اليوم', 'Day closing', DayClosingPage(clinicId: cid)),
            it(Icons.add_card_rounded, 'تحصيل جديد', 'New payment', StaffNewPayment(clinicId: cid)),
            it(Icons.account_balance_wallet_rounded, 'المديونيات والأقساط', 'Debts', RouteScaffold(child: DebtsPage(clinicId: cid))),
            it(Icons.receipt_long_rounded, 'قائمة الأسعار', 'Price list', RouteScaffold(child: ProceduresPage(clinic: widget.clinic))),
            it(Icons.inventory_2_outlined, 'المخزون', 'Inventory', StockPage(clinicId: cid)),
            const Divider(height: 1),
            Padding(padding: const EdgeInsets.all(8), child: Row(children: [const LangToggle(), const Spacer(), logoutButton(context)])),
            const AutomexFooter(dense: true),
          ]),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cid = widget.clinic['id'].toString();
    // الحسابات (النظرة المالية الواسعة) بتاعة الدكتور لوحده. السكرتيرة بتحصّل من قائمتها.
    final pages = <Widget>[
      SecretaryHome(clinic: widget.clinic),
      DoctorAppointments(clinic: widget.clinic),
      OrthoDuesPage(clinicId: cid),
      PatientsTab(clinicId: cid),
    ];
    return PopScope(
      // زرار الرجوع بتاع الموبايل: من أي تاب بيرجع للوحة التحكم، ومن اللوحة بيخرج عادي.
      canPop: i == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && i != 0) setState(() => i = 0);
      },
      child: Scaffold(
      body: KeyedSubtree(key: ValueKey(i), child: pages[i]),
      bottomNavigationBar: NotchNav(
        index: i,
        onTap: (v) {
          if (v == 4) {
            openMenu();
          } else {
            setState(() => i = v);
          }
        },
        items: [
          NavItem(Icons.dashboard_rounded, L('لوحة التحكم', 'Dashboard')),
          NavItem(Icons.calendar_month_rounded, L('المواعيد', 'Appts')),
          NavItem(Icons.event_repeat_rounded, L('الأقساط', 'Installs')),
          NavItem(Icons.groups_rounded, L('المرضى', 'Patients')),
          NavItem(Icons.menu_rounded, L('القائمة', 'Menu')),
        ],
      ),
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
    final list = waitingFirst(List<dynamic>.from(appts));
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
          mat.Text(L('ابحث عن المريض بالاسم أو التليفون، واضغط عليه.', 'Search the patient by name or phone, then tap.'), style: TextStyle(color: kMuted)),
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
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [mat.Text(txt(p['full_name']), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)), mat.Text(txt(p['phone']), style: TextStyle(color: kMuted, fontSize: 12.5))])),
                          Icon(Icons.chevron_left_rounded, color: kMuted),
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

  /* التحديث التلقائي - الشاشة بتعيد تحميل نفسها لوحدها:
     أول ما ترجع للتركيز (تبويب أو نافذة تانية وترجع)، وكل ١٥ ثانية.
     الهدف: أي حاجة السكرتيرة بتسجّلها تظهر عند الدكتور، وأي حاجة الدكتور
     بيسجّلها تظهر عند السكرتيرة، من غير ما حد يدوس ريفريش. */
  Timer? _auto;
  AppLifecycleListener? _life;

  void _autoStart() {
    _auto?.cancel();
    _auto = Timer.periodic(const Duration(seconds: 120), (_) {
      if (autoAllowed('payments')) _autoReload();
    });
    _life?.dispose();
    _life = AppLifecycleListener(onResume: _autoReload);
  }

  void _autoReload() {
    if (!mounted) return;
    setState(() {
      f = load();
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
    _life?.dispose();
    super.dispose();
  }

  late Future<List<dynamic>> f;
  String period = 'month'; // month | q3 | all
  @override
  void initState() {
    super.initState();
    f = load();
    _autoStart();
  }

  Future<List<dynamic>> load() async {
    final n = DateTime.now();
    final from = period == 'month'
        ? DateTime(n.year, n.month, 1)
        : period == 'q3'
            ? DateTime(n.year, n.month - 2, 1)
            : DateTime(2020, 1, 1);
    try {
      final to = DateTime(n.year, n.month, n.day);
      final r = await sb.rpc('clinic_range_totals', params: {
        'p_clinic': widget.clinicId,
        'p_from': isoDate(from),
        'p_to': isoDate(to),
      });
      _clinicTotal = r is Map ? amt(r['total']) : 0;
    } catch (_) {
      _clinicTotal = 0;
    }
    return secretaryPayments(from);
  }

  double _clinicTotal = 0;

  String get periodName => period == 'month' ? L('الشهر', 'This month') : period == 'q3' ? L('آخر ٣ شهور', 'Last 3 months') : L('الكل', 'All');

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
                Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      mat.Text(L('تحصيلاتي — اللي سجلته أنا', 'Mine - recorded by me'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      const Spacer(),
                      mat.Text(periodName, style: TextStyle(color: kMuted, fontSize: 11.5)),
                    ]),
                    const SizedBox(height: 4),
                    mat.Text(money(total), style: const TextStyle(fontWeight: FontWeight.w900, color: kPrimary, fontSize: 22)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(12)),
                      child: Row(children: [
                        Expanded(
                          child: mat.Text(L('إيراد العيادة (كل الفلوس)', 'Clinic revenue (everything)'),
                              style: TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                        mat.Text(money(_clinicTotal), style: TextStyle(color: kInk, fontWeight: FontWeight.w800, fontSize: 15)),
                      ]),
                    ),
                    const SizedBox(height: 4),
                    mat.Text(L('الرقمين مقصودين يختلفوا: «تحصيلاتي» اللي سجلته أنت، و«إيراد العيادة» كل الفلوس.', 'The two differ on purpose: mine is what you recorded, clinic revenue is everything.'),
                        style: TextStyle(color: kMuted, fontSize: 11)),
                  ]),
                ),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final k in const ['month', 'q3', 'all'])
                    ChoiceChip(
                      label: mat.Text(k == 'month' ? L('الشهر', 'This month') : k == 'q3' ? L('آخر ٣ شهور', 'Last 3 months') : L('الكل', 'All')),
                      selected: period == k,
                      onSelected: (_) {
                        setState(() {
                          period = k;
                          f = load();
                        });
                      },
                    ),
                ]),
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
            mat.Text(fmtDay(p['created_at']) + '  •  ' + fmtTime(p['created_at']) + '  •  ' + methodLabel(txt(p['method'])), style: TextStyle(color: kMuted, fontSize: 12.5)),
            if (txt(p['note']).isNotEmpty) mat.Text(txt(p['note']), style: TextStyle(color: kMuted, fontSize: 12.5)),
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

  DateTime get pStart => mode == 'day' ? DateTime(month.year, month.month, month.day) : mode == 'week' ? DateTime(month.year, month.month, month.day - 6) : mode == 'year' ? DateTime(month.year, 1, 1) : DateTime(month.year, month.month, 1);
  DateTime get pEnd => mode == 'day' ? DateTime(month.year, month.month, month.day + 1) : mode == 'week' ? DateTime(month.year, month.month, month.day + 1) : mode == 'year' ? DateTime(month.year + 1, 1, 1) : DateTime(month.year, month.month + 1, 1);
  String get pLabel => mode == 'day'
      ? DateFormat('EEEE d MMMM yyyy', loc).format(month)
      : mode == 'week'
          ? DateFormat('d/M', loc).format(DateTime(month.year, month.month, month.day - 6)) + '  →  ' + DateFormat('d/M', loc).format(month)
          : mode == 'year'
              ? DateFormat('yyyy', loc).format(month)
              : DateFormat('MMMM yyyy', loc).format(month);
  String get pName => mode == 'day' ? L('اليوم ده', 'this day') : mode == 'week' ? L('الأسبوع ده', 'this week') : mode == 'year' ? L('السنة دي', 'this year') : L('الشهر ده', 'this month');
  @override
  void initState() {
    super.initState();
    f = load();
  }

  String get cid => widget.clinic['id'].toString();

  Future<Map<String, dynamic>> load() async {
    final p = AccPeriod(mode, month);
    final pays = <dynamic>[];
    final inc = await loadIncomeRange(cid, p.pstart, p.end, paysOut: pays);
    final exps = await loadExpensesRange(cid, p.pstart, p.end);
    final purch = await loadPurchasesRange(cid, p.pstart, p.end);
    var items = <dynamic>[];
    try {
      items = List<dynamic>.from(await sb.from('stock_items').select('qty, min_qty').eq('clinic_id', cid));
    } catch (_) {}
    var usage = <dynamic>[];
    try {
      usage = List<dynamic>.from(await sb.from('stock_usage').select('qty, used_on').eq('clinic_id', cid).gte('used_on', isoDate(p.start)).lt('used_on', isoDate(p.end)));
    } catch (_) {}
    return {'inc': inc, 'exps': exps, 'purch': purch, 'items': items, 'pays': pays, 'usage': usage};
  }

  Future<void> pickPeriod() async {
    final now = DateTime.now();
    if (mode == 'day' || mode == 'week') {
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
        month = mode == 'day'
            ? DateTime(month.year, month.month, month.day + d)
            : mode == 'week'
                ? DateTime(month.year, month.month, month.day + 7 * d)
                : mode == 'year'
                    ? DateTime(month.year + d, month.month, 1)
                    : DateTime(month.year, month.month + d, 1);
        f = load();
      });

  Widget stat(String label, String value, Color c) => Expanded(child: Column(children: [mat.Text(value, style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 15)), mat.Text(label, style: TextStyle(color: kMuted, fontSize: 11.5))]));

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
      backgroundColor: kSurface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            mat.Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: kInk)),
            const SizedBox(height: 10),
            Flexible(child: ListView(shrinkWrap: true, children: [for (final l in lines) Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: mat.Text(l, style: TextStyle(color: kInk, height: 1.4)))])),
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

  Widget accCard(String title, String value, String sub, IconData icon, Color col, VoidCallback onTap) => Expanded(
        child: Panel(
          onTap: onTap,
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: col.withAlpha(28), borderRadius: BorderRadius.circular(11)), child: Icon(icon, color: col, size: 19)),
            const SizedBox(height: 8),
            mat.Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: kMuted, fontSize: 12.5, fontWeight: FontWeight.w600)),
            FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: mat.Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: kInk))),
            mat.Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: kMuted, fontSize: 11)),
          ]),
        ),
      );

  Future<void> openPage(Widget w) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    reload();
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
            final p = AccPeriod(mode, month);
            final inc = d['inc'] as List<_Inc>;
            final cur = p.buckets(inc, p.start, p.end);
            final prev = p.buckets(inc, p.pstart, p.start);
            final income = cur.fold<double>(0, (a, b) => a + b);
            bool inP(dynamic v) {
              final x = DateTime.tryParse(txt(v));
              return x != null && !x.isBefore(p.start) && x.isBefore(p.end);
            }
            final expList = (d['exps'] as List).where((x) => inP(x['spent_on'])).toList();
            final purList = (d['purch'] as List).where((x) => inP(x['bought_on'])).toList();
            final expTotal = expList.fold<double>(0, (a, x) => a + amt(x['amount']));
            final purTotal = purList.fold<double>(0, (a, x) => a + amt(x['amount']));
            final items = d['items'] as List;
            final low = items.where((i) => amt(i['min_qty']) > 0 && amt(i['qty']) <= amt(i['min_qty'])).length;
            var wallets = 0.0;
            for (final x in d['pays'] as List) {
              final t0 = DateTime.tryParse(txt(x['created_at']));
              if (x['voided'] != true && txt(x['method']) != 'cash' && t0 != null && !t0.toLocal().isBefore(p.start) && t0.toLocal().isBefore(p.end)) wallets += amt(x['amount']);
            }
            final net = income - expTotal - purTotal;
            return RefreshIndicator(
              onRefresh: () async => reload(),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (final m in const ['day', 'week', 'month', 'year'])
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: mat.Text(m == 'day' ? L('يوم', 'Day') : m == 'week' ? L('أسبوع', 'Week') : m == 'month' ? L('شهر', 'Month') : L('سنة', 'Year')),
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
                        decoration: BoxDecoration(color: kSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: kLine)),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.calendar_month_rounded, color: kPrimary, size: 20),
                          const SizedBox(width: 8),
                          Flexible(child: mat.Text(pLabel, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk))),
                        ]),
                      ),
                    ),
                  ),
                  IconButton(onPressed: () => shift(1), icon: const Icon(Icons.chevron_left_rounded)),
                ]),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.topRight, end: Alignment.bottomLeft), boxShadow: const [BoxShadow(color: Color(0x336C5CE7), blurRadius: 18, offset: Offset(0, 8))]),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    mat.Text(L('إجمالي الإيرادات', 'Total revenue'), style: const TextStyle(color: Color(0xCCFFFFFF))),
                    mat.Text(money(income), style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    mat.Text(L('الصافي ${money(net)}  •  مصاريف ومشتريات ${money(expTotal + purTotal)}', 'Net ${money(net)}  •  expenses & purchases ${money(expTotal + purTotal)}'), style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 13)),
                  ]),
                ),
                const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    accCard(L('الإيرادات', 'Revenue'), money(income), L('تفاصيل', 'Details'), Icons.trending_up_rounded, const Color(0xFF16A34A), () => openPage(AccIncomePage(clinicId: cid, mode: mode, month: month))),
                    const SizedBox(width: 8),
                    accCard(L('المصاريف', 'Expenses'), money(expTotal), L('${expList.length} بند', '${expList.length} items'), Icons.receipt_long_rounded, const Color(0xFFB45309), () => openPage(AccExpensesPage(clinicId: cid, mode: mode, month: month))),
                  ]),
                ),
                const SizedBox(height: 8),
                IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    accCard(L('المشتريات', 'Purchases'), money(purTotal), L('${purList.length} عملية', '${purList.length} orders'), Icons.shopping_bag_rounded, kPrimary, () => openPage(StockPage(clinicId: cid, tab: 1))),
                    const SizedBox(width: 8),
                    accCard(L('المخزون', 'Inventory'), L('${items.length} صنف', '${items.length} items'), low > 0 ? L('$low قرّب يخلص', '$low running low') : L('كله تمام', 'All good'), Icons.inventory_2_rounded, low > 0 ? const Color(0xFFDC2626) : const Color(0xFF0F766E), () => openPage(StockPage(clinicId: cid))),
                  ]),
                ),
                const SizedBox(height: 8),
                IntrinsicHeight(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    accCard(L('الاستهلاك', 'Usage'), L('${(d['usage'] as List).length} تسجيل', '${(d['usage'] as List).length} records'), low > 0 ? L('⚠ $low صنف قرّب يخلص', '⚠ $low items low') : L('بيخصم من المخزون', 'Deducts from stock'), Icons.science_rounded, const Color(0xFF7C3AED), () => openPage(StockPage(clinicId: cid, tab: 2))),
                  ]),
                ),
                const SizedBox(height: 12),
                CmpChart(cur: cur, prev: prev, p: p, what: L('الإيراد', 'Revenue')),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: const Color(0xFFECFDF3), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF86EFAC))),
                  child: Row(children: [
                    const Icon(Icons.inventory_2_rounded, color: Color(0xFF16A34A), size: 30),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        mat.Text(L('الدرج فيه (كاش)', 'In the drawer (cash)'), style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 15)),
                        mat.Text(L('الإيراد ناقص المحافظ والمصاريف والمشتريات، للفترة المختارة', 'Revenue minus wallets, expenses and purchases, for the selected period'), style: TextStyle(color: kMuted, fontSize: 12)),
                      ]),
                    ),
                    mat.Text(money(income - wallets - expTotal - purTotal), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Color(0xFF16A34A))),
                  ]),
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
                Padding(padding: const EdgeInsets.only(bottom: 8), child: Panel(child: Row(children: [mat.Text(fmtDay(x['created_at']), style: const TextStyle(fontWeight: FontWeight.w600)), if (txt(x['note']).isNotEmpty) mat.Text('  •  ' + txt(x['note']), style: TextStyle(color: kMuted)), Spacer(), mat.Text('+' + money(x['amount']), style: TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.w800))]))),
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

  // زرار الباسورد: باسورد جديد للسكرتيرة، بيظهر مرة واحدة.
  Future<void> newStaffPassword(String userId, String name, String phone) async {
    setState(() => busy = true);
    try {
      final res = await sb.functions.invoke('create-patient-login', body: {'action': 'reset_staff', 'user_id': userId});
      final d = res.data;
      if (!mounted) return;
      if (d is Map && d['password'] != null) {
        await showDialog(context: context, builder: (_) => LoginDetailsDialog(name: name, phone: phone, password: txt(d['password'])));
      } else {
        final e = d is Map ? txt(d['error']) : 'unknown';
        toast(context, L('مش قادر أعمله باسورد جديد: ', "Couldn't reset the password: ") + e);
      }
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(L('السكرتارية', 'Secretaries'), style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          Panel(
            color: kSoft,
            child: mat.Text(L('السكرتيرة تسجل حساب في التطبيق الأول (زي أي مريض برقم تليفونها)، وبعدين اكتب رقمها هنا. هتشوف الحجوزات وتسجل التحصيل بس، ومش هتشوف الملفات الطبية.', 'The secretary first signs up in the app with her phone, then enter her number here. She sees bookings and records payments only, not medical records.'), style: TextStyle(color: kInk, height: 1.5)),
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
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [mat.Text(txt(x['o_name']), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)), mat.Text(txt(x['o_phone']), style: TextStyle(color: kMuted, fontSize: 12.5))])),
                      IconButton(
                        tooltip: L('باسورد جديد', 'New password'),
                        icon: const Icon(Icons.key_rounded, color: kPrimary),
                        onPressed: busy ? null : () => newStaffPassword(txt(x['o_user']), txt(x['o_name']), txt(x['o_phone'])),
                      ),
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
// =================== NEW IN v18: tooth chart + treatment plans ===================
const kToothStatus = <String, List<dynamic>>{
  'healthy': ['سليم', 'Healthy', Color(0xFFE2E8F0)],
  'cavity': ['تسوس', 'Cavity', Color(0xFFF59E0B)],
  'filling': ['حشو', 'Filling', Color(0xFF3B82F6)],
  'root_canal': ['علاج عصب', 'Root canal', Color(0xFF8B5CF6)],
  'crown': ['تاج', 'Crown', Color(0xFF14B8A6)],
  'implant': ['زرعة', 'Implant', Color(0xFF0F766E)],
  'extraction': ['يحتاج خلع', 'Needs extraction', Color(0xFFEF4444)],
  'missing': ['مفقود', 'Missing', Color(0xFF94A3B8)],
  // حالة السن لما الدكتور يكتب مرض مش في اللستة. النص نفسه بيتخزن في
  // surfaces._cond، والقيمة دي هي اللي بتوصل للشارت زي أي مرض تاني.
  'other': ['مرض تاني', 'Other', Color(0xFF8A94A6)],
};

const _upperTeeth = ['18', '17', '16', '15', '14', '13', '12', '11', '21', '22', '23', '24', '25', '26', '27', '28'];
const _lowerTeeth = ['48', '47', '46', '45', '44', '43', '42', '41', '31', '32', '33', '34', '35', '36', '37', '38'];

class _ToothPainter extends CustomPainter {
  final Color fill;
  final bool upper, missing;
  _ToothPainter(this.fill, this.upper, this.missing);
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    // crown (top part) and two roots, flipped for the lower jaw
    final p = Path();
    if (upper) {
      p.moveTo(w * .15, h * .50);
      p.cubicTo(w * .05, h * .15, w * .30, h * .02, w * .5, h * .12);
      p.cubicTo(w * .70, h * .02, w * .95, h * .15, w * .85, h * .50);
      p.cubicTo(w * .82, h * .70, w * .78, h * .98, w * .66, h * .98);
      p.cubicTo(w * .56, h * .98, w * .54, h * .72, w * .5, h * .72);
      p.cubicTo(w * .46, h * .72, w * .44, h * .98, w * .34, h * .98);
      p.cubicTo(w * .22, h * .98, w * .18, h * .70, w * .15, h * .50);
    } else {
      p.moveTo(w * .15, h * .50);
      p.cubicTo(w * .05, h * .85, w * .30, h * .98, w * .5, h * .88);
      p.cubicTo(w * .70, h * .98, w * .95, h * .85, w * .85, h * .50);
      p.cubicTo(w * .82, h * .30, w * .78, h * .02, w * .66, h * .02);
      p.cubicTo(w * .56, h * .02, w * .54, h * .28, w * .5, h * .28);
      p.cubicTo(w * .46, h * .28, w * .44, h * .02, w * .34, h * .02);
      p.cubicTo(w * .22, h * .02, w * .18, h * .30, w * .15, h * .50);
    }
    p.close();
    c.drawPath(p, Paint()..color = missing ? Colors.transparent : fill);
    c.drawPath(p, Paint()..style = PaintingStyle.stroke..strokeWidth = missing ? 1.4 : 1.2..color = missing ? const Color(0xFF94A3B8) : Colors.black26);
  }

  @override
  bool shouldRepaint(_ToothPainter o) => o.fill != fill || o.missing != missing;
}

// ---- v19: arch view, side view and surfaces ----
// FDI: 11-48 adult teeth, 51-85 children's (primary) teeth.
bool isPrimary(String t) => int.parse(t.substring(0, 1)) >= 5;
int qOf(String t) {
  final q = int.parse(t.substring(0, 1));
  return q > 4 ? q - 4 : q;
}

int toothKind(String t) {
  final d = int.tryParse(t.substring(1)) ?? 6;
  if (isPrimary(t)) return d <= 2 ? 0 : d == 3 ? 1 : 3; // primary: 4 and 5 are molars
  return d <= 2 ? 0 : d == 3 ? 1 : d <= 5 ? 2 : 3; // 0 incisor, 1 canine, 2 premolar, 3 molar
}

String toothName(String t) {
  final q = qOf(t);
  final k = toothKind(t);
  final kn = [L('قاطعة', 'Incisor'), L('ناب', 'Canine'), L('ضاحك', 'Premolar'), L('ضرس', 'Molar')][k];
  final jaw = q <= 2 ? L('علوي', 'upper') : L('سفلي', 'lower');
  final side = (q == 1 || q == 4) ? L('أيمن', 'right') : L('أيسر', 'left');
  return kn + (isPrimary(t) ? L(' لبني', ' (primary)') : '') + ' ' + jaw + ' ' + side;
}

// Side view with a real shape per tooth type: incisor, canine, premolar, molar (crown + roots, flipped for the upper jaw).
class _SidePainter extends CustomPainter {
  final int kind;
  final bool upper, missing;
  final Color fill;
  _SidePainter(this.kind, this.upper, this.fill, this.missing);

  Path crownPath(double w, double h) {
    final p = Path();
    if (kind == 0) {
      final ch = h * .40, l = w * .20, r = w * .80;
      p.moveTo(w * .30, ch);
      p.cubicTo(l - w * .08, h * .22, l - w * .04, h * .05, l + w * .06, h * .03);
      p.lineTo(r - w * .06, h * .03);
      p.cubicTo(r + w * .04, h * .05, r + w * .08, h * .22, w * .70, ch);
      p.quadraticBezierTo(w * .5, ch + h * .03, w * .30, ch);
    } else if (kind == 1) {
      final ch = h * .40;
      p.moveTo(w * .28, ch);
      p.cubicTo(w * .12, h * .24, w * .30, h * .10, w * .5, h * .0);
      p.cubicTo(w * .70, h * .10, w * .88, h * .24, w * .72, ch);
      p.quadraticBezierTo(w * .5, ch + h * .03, w * .28, ch);
    } else if (kind == 2) {
      final ch = h * .36;
      p.moveTo(w * .22, ch);
      p.cubicTo(w * .10, h * .20, w * .16, h * .06, w * .28, h * .04);
      p.cubicTo(w * .36, h * .03, w * .42, h * .10, w * .5, h * .13);
      p.cubicTo(w * .58, h * .10, w * .64, h * .03, w * .72, h * .04);
      p.cubicTo(w * .84, h * .06, w * .90, h * .20, w * .78, ch);
      p.quadraticBezierTo(w * .5, ch + h * .04, w * .22, ch);
    } else {
      final ch = h * .38;
      p.moveTo(w * .08, ch);
      p.cubicTo(w * .0, h * .18, w * .04, h * .06, w * .15, h * .05);
      p.cubicTo(w * .24, h * .04, w * .28, h * .12, w * .34, h * .13);
      p.cubicTo(w * .40, h * .14, w * .42, h * .06, w * .5, h * .05);
      p.cubicTo(w * .58, h * .06, w * .60, h * .14, w * .66, h * .13);
      p.cubicTo(w * .72, h * .12, w * .76, h * .04, w * .85, h * .05);
      p.cubicTo(w * .96, h * .06, w * 1.0, h * .18, w * .92, ch);
      p.quadraticBezierTo(w * .5, ch + h * .05, w * .08, ch);
    }
    p.close();
    return p;
  }

  double crownBottom(double h) => h * (kind == 3 ? .38 : kind == 2 ? .36 : .40);

  Path rootsPath(double w, double h) {
    final p = Path();
    final ch = crownBottom(h);
    final len = h - ch;
    void root(double xn0, double xn1, double tipX, double tipY, double bulge) {
      p.moveTo(xn0, ch - 3);
      p.cubicTo(xn0 - bulge, ch + (tipY - ch) * .45, tipX - w * .03, tipY - (tipY - ch) * .2, tipX, tipY);
      p.cubicTo(tipX + w * .03, tipY - (tipY - ch) * .2, xn1 + bulge, ch + (tipY - ch) * .45, xn1, ch - 3);
      p.close();
    }
    if (kind == 0) {
      root(w * .34, w * .66, w * .50, h * .99, w * .03);
    } else if (kind == 1) {
      root(w * .34, w * .66, w * .50, h * 1.0, w * .05);
    } else if (kind == 2) {
      if (upper) {
        root(w * .26, w * .50, w * .30, h * .93, w * .0);
        root(w * .50, w * .74, w * .72, h * .93, w * .0);
      } else {
        root(w * .32, w * .68, w * .50, h * .96, w * .04);
      }
    } else {
      if (upper) {
        root(w * .12, w * .36, w * .10, h * .92, w * .0);
        root(w * .38, w * .62, w * .50, h * .99, w * .0);
        root(w * .64, w * .88, w * .90, h * .92, w * .0);
      } else {
        root(w * .12, w * .46, w * .20, h * .97, w * .02);
        root(w * .54, w * .88, w * .80, h * .97, w * .02);
      }
    }
    return p;
  }

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    c.save();
    if (upper) {
      c.translate(0, h);
      c.scale(1, -1);
    }
    final crown = crownPath(w, h);
    final roots = rootsPath(w, h);
    final rootFill = missing ? const Color(0x22FFFFFF) : const Color(0xFFF1E3C6);
    c.drawPath(roots, Paint()..color = rootFill);
    c.drawPath(roots, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.3..strokeJoin = StrokeJoin.round..color = missing ? const Color(0x88000000) : Colors.black87);
    c.drawPath(crown, Paint()..color = missing ? const Color(0x22FFFFFF) : fill);
    c.drawPath(crown, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..strokeJoin = StrokeJoin.round..color = missing ? const Color(0x88000000) : Colors.black87);
    c.restore();
    if (missing) {
      final x = Paint()..style = PaintingStyle.stroke..strokeWidth = 2..strokeCap = StrokeCap.round..color = const Color(0xFFDC2626);
      c.drawLine(Offset(w * .2, h * .3), Offset(w * .8, h * .7), x);
      c.drawLine(Offset(w * .8, h * .3), Offset(w * .2, h * .7), x);
    }
  }

  @override
  bool shouldRepaint(_SidePainter o) => o.fill != fill || o.missing != missing || o.kind != kind || o.upper != upper;
}

class _SurfacePainter extends CustomPainter {
  final Map<String, Color?> colors; // B, L, M, D, O
  final String left, right; // which of M/D is on the left/right side
  final int kind;
  _SurfacePainter(this.colors, this.left, this.right, this.kind);
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    // outline of the tooth seen from above, different per type
    final outline = Path();
    if (kind == 3) {
      outline.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(1, 1, w - 2, h - 2), Radius.circular(w * .30)));
    } else if (kind == 2) {
      outline.addOval(Rect.fromLTWH(w * .06, 1, w * .88, h - 2));
    } else if (kind == 1) {
      outline.moveTo(w * .5, 1);
      outline.cubicTo(w * .98, h * .25, w * .95, h * .85, w * .5, h - 1);
      outline.cubicTo(w * .05, h * .85, w * .02, h * .25, w * .5, 1);
    } else {
      outline.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(1, h * .18, w - 2, h * .64), Radius.circular(w * .2)));
    }
    final i0 = w * .3, i1 = w * .7;
    final tl = Offset(0, 0), tr = Offset(w, 0), bl = Offset(0, h), br = Offset(w, h);
    final itl = Offset(i0, h * .3), itr = Offset(i1, h * .3), ibl = Offset(i0, h * .7), ibr = Offset(i1, h * .7);
    Path poly(List<Offset> p) => Path()..addPolygon(p, true);
    final zones = <String, Path>{
      'B': poly([tl, tr, itr, itl]),
      'L': poly([bl, br, ibr, ibl]),
      left: poly([tl, itl, ibl, bl]),
      right: poly([tr, itr, ibr, br]),
      'O': poly([itl, itr, ibr, ibl]),
    };
    c.save();
    c.clipPath(outline);
    for (final e in zones.entries) {
      c.drawPath(e.value, Paint()..color = colors[e.key] ?? Colors.white);
      c.drawPath(e.value, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.0..color = const Color(0x66000000));
    }
    c.restore();
    c.drawPath(outline, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.6..color = Colors.black87);
  }

  @override
  bool shouldRepaint(_SurfacePainter o) => true;
}

// =================== NEW IN v23: procedure price list + chair time ===================
List<dynamic> dedupeProcs(List<dynamic> rows) {
  final best = <String, dynamic>{};
  for (final r in rows) {
    final k = txt(r['name']).trim().toLowerCase();
    final cur = best[k];
    if (cur == null || (amt(cur['price']) <= 0 && amt(r['price']) > 0)) best[k] = r;
  }
  final out = best.values.toList();
  out.sort((a, b) => txt(a['name']).compareTo(txt(b['name'])));
  return out;
}

const kStdProcedures = <List<dynamic>>[
  ['كشف', 20], ['متابعة', 15], ['أشعة بانوراما', 10], ['تنضيف وتلميع', 30], ['حشو عادي', 30], ['حشو تجميلي', 45],
  ['علاج عصب (جلسة)', 60], ['خلع بسيط', 30], ['خلع جراحي', 45], ['تاج / جاكت', 60], ['تبييض أسنان', 60],
  ['زراعة سن', 60], ['تقويم (زيارة شهرية)', 30], ['تركيب طقم', 45],
];

double procMin(Map p, double chair) => amt(p['minutes']) * chair + amt(p['materials_cost']);
double procProfit(Map p, double chair) => amt(p['price']) - procMin(p, chair);
double procHourly(Map p) => amt(p['minutes']) <= 0 ? 0 : (amt(p['price']) - amt(p['materials_cost'])) / amt(p['minutes']) * 60;

// Picker used by plans and extra charges. Returns the chosen procedure row or null.
Future<Map?> pickProcedure(BuildContext context, String clinicId) async {
  List<dynamic> rows;
  try {
    rows = dedupeProcs(List<dynamic>.from(await sb.from('procedures').select().eq('clinic_id', clinicId).eq('active', true).order('name')));
  } catch (e) {
    toast(context, L('قائمة الأسعار مش جاهزة. شغّل ملف SQL بتاع النسخة دي.', 'Price list not ready. Run this version\'s SQL file.'));
    return null;
  }
  if (rows.isEmpty) {
    toast(context, L('قائمة الأسعار فاضية. افتحها من القائمة الجانبية وأضف إجراءات.', 'Price list is empty. Open it from the sidebar and add procedures.'));
    return null;
  }
  if (!context.mounted) return null;
  return showDialog<Map>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: mat.Text(L('اختار إجراء من قائمة الأسعار', 'Pick a procedure')),
      children: [
        SizedBox(
          width: 360,
          height: 360,
          child: ListView(children: [
            for (final p in rows)
              ListTile(
                title: mat.Text(txt(p['name']), style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: mat.Text(L('${p['minutes']} دقيقة', '${p['minutes']} min')),
                trailing: mat.Text(money(p['price']), style: const TextStyle(fontWeight: FontWeight.w800, color: kPrimary)),
                onTap: () => Navigator.pop(ctx, p as Map),
              ),
          ]),
        ),
      ],
    ),
  );
}

class ProceduresPage extends StatefulWidget {
  final Map clinic;
  const ProceduresPage({super.key, required this.clinic});
  @override
  State<ProceduresPage> createState() => _ProceduresPageState();
}

class _ProceduresPageState extends State<ProceduresPage> {
  late Future<List<dynamic>> f;
  late final TextEditingController chairCtl;
  String get cid => widget.clinic['id'].toString();
  double chair = 0;
  @override
  void initState() {
    super.initState();
    chair = amt(widget.clinic['chair_minute_cost']);
    chairCtl = TextEditingController(text: chair == 0 ? '' : chair.toStringAsFixed(chair == chair.roundToDouble() ? 0 : 2));
    f = load();
  }

  Future<List<dynamic>> load() async {
    try {
      final c = await sb.from('clinics').select('chair_minute_cost').eq('id', cid).maybeSingle();
      if (c != null) chair = amt(c['chair_minute_cost']);
    } catch (_) {}
    return dedupeProcs(List<dynamic>.from(await sb.from('procedures').select().eq('clinic_id', cid).order('name')));
  }

  void reload() => setState(() => f = load());

  Future<void> saveChair() async {
    final v = double.tryParse(chairCtl.text.trim().replaceAll(',', '.')) ?? 0;
    try {
      await sb.from('clinics').update({'chair_minute_cost': v}).eq('id', cid);
      widget.clinic['chair_minute_cost'] = v;
      setState(() => chair = v);
      if (mounted) toast(context, L('اتحفظ', 'Saved'));
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أحفظ. شغّل ملف SQL بتاع النسخة دي.', 'Could not save. Run this version\'s SQL file.'));
    }
  }

  Future<void> edit([Map? p]) async {
    final name = TextEditingController(text: txt(p?['name']));
    final mins = TextEditingController(text: p == null ? '30' : txt(p['minutes']));
    final mat0 = TextEditingController(text: p == null || amt(p['materials_cost']) == 0 ? '' : txt(p['materials_cost']));
    final price = TextEditingController(text: p == null || amt(p['price']) == 0 ? '' : txt(p['price']));
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final m = double.tryParse(mins.text.trim()) ?? 0, mc = double.tryParse(mat0.text.trim().replaceAll(',', '.')) ?? 0, pr = double.tryParse(price.text.trim().replaceAll(',', '.')) ?? 0;
          final min = m * chair + mc;
          final profit = pr - min;
          final hourly = m <= 0 ? 0.0 : (pr - mc) / m * 60;
          return AlertDialog(
            title: mat.Text(p == null ? L('إجراء جديد', 'New procedure') : L('تعديل الإجراء', 'Edit procedure')),
            content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                TextField(controller: name, decoration: deco(L('اسم الإجراء', 'Procedure'), Icons.medical_services_outlined)),
                const SizedBox(height: 10),
                TextField(controller: mins, keyboardType: TextInputType.number, onChanged: (_) => setD(() {}), decoration: deco(L('المدة بالدقائق (وقت الكرسي)', 'Chair minutes'), Icons.timer_outlined)),
                const SizedBox(height: 10),
                TextField(controller: mat0, keyboardType: TextInputType.number, onChanged: (_) => setD(() {}), decoration: deco(L('تكلفة الخامات', 'Materials cost'), Icons.inventory_2_outlined)),
                const SizedBox(height: 10),
                TextField(controller: price, keyboardType: TextInputType.number, onChanged: (_) => setD(() {}), decoration: deco(L('سعر الإجراء للمريض', 'Price to patient'), Icons.payments_outlined)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: kChip, borderRadius: BorderRadius.circular(12)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    mat.Text(L('أقل سعر مقترح: ', 'Suggested minimum: ') + money(min) + L('  (${m.toStringAsFixed(0)} دقيقة × ${chair.toStringAsFixed(chair == chair.roundToDouble() ? 0 : 2)} + خامات)', '  (${m.toStringAsFixed(0)} min × ${chair.toStringAsFixed(chair == chair.roundToDouble() ? 0 : 2)} + materials)'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    const SizedBox(height: 4),
                    mat.Text(L('الربح: ', 'Profit: ') + (pr <= 0 ? '-' : money(profit)), style: TextStyle(fontWeight: FontWeight.w800, color: pr <= 0 ? kMuted : profit >= 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626))),
                    const SizedBox(height: 4),
                    mat.Text(L('الدخل في ساعة الكرسي: ', 'Income per chair hour: ') + (pr <= 0 ? '-' : money(hourly)), style: TextStyle(color: kMuted, fontSize: 12.5)),
                    if (chair <= 0) mat.Text(L('اكتب تكلفة دقيقة الكرسي فوق في الصفحة عشان الحساب يظهر صح.', 'Set the chair-minute cost on the page so the numbers are right.'), style: const TextStyle(color: kAmber, fontSize: 12)),
                  ]),
                ),
              ]),
            ),
            actions: [
              if (p != null) TextButton(onPressed: () => Navigator.pop(ctx, 'del'), child: mat.Text(L('حذف', 'Delete'), style: const TextStyle(color: Color(0xFFDC2626)))),
              TextButton(onPressed: () => Navigator.pop(ctx), child: mat.Text(L('إلغاء', 'Cancel'))),
              FilledButton(onPressed: () => Navigator.pop(ctx, 'save'), child: mat.Text(L('حفظ', 'Save'))),
            ],
          );
        },
      ),
    );
    if (r == null) return;
    try {
      if (r == 'del') {
        await sb.from('procedures').delete().eq('id', p!['id']);
      } else {
        if (name.text.trim().isEmpty) {
          toast(context, L('اكتب اسم الإجراء', 'Enter a name'));
          return;
        }
        final row = {'name': name.text.trim(), 'minutes': (int.tryParse(mins.text.trim()) ?? 0), 'materials_cost': double.tryParse(mat0.text.trim().replaceAll(',', '.')) ?? 0, 'price': double.tryParse(price.text.trim().replaceAll(',', '.')) ?? 0};
        if (p == null) {
          await sb.from('procedures').insert({'clinic_id': cid, ...row});
        } else {
          await sb.from('procedures').update(row).eq('id', p['id']);
        }
      }
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أحفظ.', 'Could not save.'));
    }
    reload();
  }

  Future<void> seed() async {
    try {
      final have = List<dynamic>.from(await sb.from('procedures').select('name').eq('clinic_id', cid)).map((r) => txt(r['name']).trim().toLowerCase()).toSet();
      final add = [for (final e in kStdProcedures) if (!have.contains((e[0] as String).trim().toLowerCase())) {'clinic_id': cid, 'name': e[0], 'minutes': e[1]}];
      if (add.isNotEmpty) await sb.from('procedures').insert(add);
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أضيف القايمة. شغّل ملف SQL بتاع النسخة دي.', 'Could not add. Run this version\'s SQL file.'));
    }
    reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton.extended(onPressed: () => edit(), icon: const Icon(Icons.add_rounded), label: mat.Text(L('إجراء جديد', 'New procedure'))),
        body: Column(children: [
          pageHeader(L('قائمة الأسعار وساعة الكرسي', 'Price list & chair time')),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                mat.Text(L('تكلفة دقيقة الكرسي (جنيه)', 'Chair-minute cost (EGP)'), style: TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(height: 4),
                mat.Text(L('إيجار + كهرباء + مرتبات + أجهزة ÷ دقايق الشغل. مثال: 2.5 جنيه للدقيقة = 150 جنيه في الساعة.', 'Rent + power + salaries + equipment ÷ working minutes. Example: 2.5 per minute = 150 per hour.'), style: TextStyle(color: kMuted, fontSize: 12, height: 1.4)),
                const SizedBox(height: 8),
                Row(children: [
                  SizedBox(width: 140, child: TextField(controller: chairCtl, keyboardType: TextInputType.number, decoration: deco(L('للدقيقة', 'Per minute'), Icons.timer_outlined))),
                  const SizedBox(width: 10),
                  FilledButton(onPressed: saveChair, child: mat.Text(L('حفظ', 'Save'))),
                  const SizedBox(width: 12),
                  mat.Text(L('= ${money(chair * 60)} في الساعة', '= ${money(chair * 60)} per hour'), style: TextStyle(color: kMuted)),
                ]),
              ]),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: f,
              builder: (context, s) {
                if (s.hasError) return Empty(Icons.error_outline, L('الشاشة مش جاهزة. شغّل ملف SQL بتاع النسخة دي الأول.', 'Not ready. Run this version\'s SQL file first.'));
                if (!s.hasData) return const Center(child: CircularProgressIndicator());
                final rows = s.data!;
                if (rows.isEmpty) {
                  return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Empty(Icons.price_change_outlined, L('القايمة فاضية.', 'The list is empty.')),
                    FilledButton.icon(onPressed: seed, icon: const Icon(Icons.auto_awesome_rounded), label: mat.Text(L('ضيف إجراءات الأسنان الشائعة (بمددها، وإنت تكتب الأسعار)', 'Add common dental procedures (with durations; you set prices)'))),
                  ]);
                }
                return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 100), children: [
                  for (final p in rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Panel(
                        onTap: () => edit(p as Map),
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              mat.Text(txt(p['name']), style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 15)),
                              const SizedBox(height: 2),
                              mat.Text(L('${p['minutes']} دقيقة  •  خامات ${money(p['materials_cost'])}  •  أقل سعر ${money(procMin(p, chair))}', '${p['minutes']} min  •  materials ${money(p['materials_cost'])}  •  min price ${money(procMin(p, chair))}'), style: TextStyle(color: kMuted, fontSize: 12.5)),
                            ]),
                          ),
                          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                            mat.Text(amt(p['price']) <= 0 ? L('حدد السعر', 'Set price') : money(p['price']), style: TextStyle(fontWeight: FontWeight.w900, color: amt(p['price']) <= 0 ? kAmber : kPrimary)),
                            if (amt(p['price']) > 0) mat.Text(L('ربح ', 'Profit ') + money(procProfit(p, chair)) + '  •  ' + money(procHourly(p)) + L('/ساعة', '/hr'), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: procProfit(p, chair) >= 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626))),
                          ]),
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

class TeethPage extends StatefulWidget {
  final String clinicId;
  final Map patient;
  const TeethPage({super.key, required this.clinicId, required this.patient});
  @override
  State<TeethPage> createState() => _TeethPageState();
}

class _TeethPageState extends State<TeethPage> with RouteAware {
  // The 3D chart page reads this through window.parent.clinicCtx (same origin).
  void _publishCtx() {
    setClinicCtx({
      'token': sb.auth.currentSession?.accessToken ?? '',
      'patientId': txt(widget.patient['id']),
      'clinicId': widget.clinicId,
      'supabaseUrl': supabaseUrl,
      'anonKey': supabaseAnonKey,
      'jaw': jaw,   // بند ٤: الفك اللي بيتعرض — الشارت بيقراه من نفس السياق
    });
  }

  late Future<Map<String, dynamic>> f;
  String get pid => widget.patient['id'].toString();

  // The 3D page is a same-origin iframe that never scrolls itself: it forwards
  // wheel and key events here so the app page is the only thing that scrolls.
  StreamSubscription? _chartMsg;
  double chartH = 0;

  // DOM-level keys: work wherever focus sits in the app (the 3D frame forwards
  // its own keys as messages).
  StreamSubscription? _domKeys;

  void _listenDomKeys() {
    _domKeys = chartKeys().listen((k) {
      if (!scroll.hasClients) return;
      final max = scroll.position.maxScrollExtent;
      final page = scroll.position.viewportDimension * 0.85;
      double target;
      if (k == 'ArrowDown') target = scroll.offset + 80;
      else if (k == 'ArrowUp') target = scroll.offset - 80;
      else if (k == 'PageDown' || k == ' ' || k == 'Spacebar') target = scroll.offset + page;
      else if (k == 'PageUp') target = scroll.offset - page;
      else if (k == 'Home') target = 0;
      else target = max;
      scroll.animateTo(target.clamp(0.0, max), duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    });
  }

  void _listenChart() {
    _chartMsg = chartMessages().listen((m) {
      final t = m['type'];
      if (t == 'teeth-height') {
        final h = (m['h'] as num).toDouble();
        if (h > 200 && (chartH - h).abs() > 8 && mounted) setState(() => chartH = h);
        return;
      }
      if (!scroll.hasClients) return;
      final max = scroll.position.maxScrollExtent;
      final vp = scroll.position.viewportDimension;
      if (t == 'teeth-scroll') {
        final dy = (m['dy'] as num).toDouble();
        scroll.jumpTo((scroll.offset + dy).clamp(0.0, max));
      } else if (t == 'teeth-key') {
        final k = txt(m['key']);
        if (k == 'Home') {
          scroll.animateTo(0, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
          return;
        }
        if (k == 'End') {
          scroll.animateTo(max, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
          return;
        }
        double dy = 0;
        if (k == 'ArrowDown') dy = 80;
        else if (k == 'ArrowUp') dy = -80;
        else if (k == 'PageDown' || k == ' ' || k == 'Spacebar') dy = vp * 0.85;
        else if (k == 'PageUp') dy = -vp * 0.85;
        if (dy == 0) return;
        scroll.animateTo((scroll.offset + dy).clamp(0.0, max), duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _publishCtx();
    _listenChart();
    _listenDomKeys();
    f = load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final r = ModalRoute.of(context);
    if (r is PageRoute) gRouteObs.subscribe(this, r);
  }

  // أي حوار أو شيت بيفتح فوق الصفحة: الشارت بيبطل يستقبل ضغطات.
  // أي حوار/شيت بيفتح فوق الصفحة: الشارت بيتشال من الشجرة خالص، لأن الـiframe
  // بيقعد فوق كانفس فلاتر وياخد الضغطات اللي المفروض تروح للحوار.
  @override
  void didPushNext() => setState(() => hideChart = true);

  @override
  void didPopNext() => setState(() => hideChart = false);

  @override
  void dispose() {
    gRouteObs.unsubscribe(this);
    _chartMsg?.cancel();
    _domKeys?.cancel();
    _keyFocus.dispose();
    scroll.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> load() async {
    final teeth = List<dynamic>.from(await sb.from('tooth_status').select().eq('patient_id', pid));
    final plans = List<dynamic>.from(await sb.from('treatment_plans').select('*, plan_sessions(*)').eq('patient_id', pid).order('created_at', ascending: false));
    tl = {for (final t in teeth) txt(t['tooth']): Map<String, dynamic>.from(t as Map)};
    try {
      final pr = await sb.from('patients').select('birth_date').eq('id', pid).maybeSingle();
      birth = pr == null || pr['birth_date'] == null ? null : DateTime.tryParse(txt(pr['birth_date']));
    } catch (_) {}
    if (!modeSet) {
      modeSet = true;
      autoMode();
    }
    return {'teeth': tl, 'plans': plans};
  }

  void reload() => setState(() => f = load());

  Future<void> addPlan({String? tooth}) async {
    final title = TextEditingController();
    final toothC = TextEditingController(text: tooth ?? '');
    final total = TextEditingController();
    final n = TextEditingController(text: '3');
    bool titleErr = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: mat.Text(L('خطة علاج جديدة', 'New treatment plan')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final p = await pickProcedure(ctx, widget.clinicId);
                  if (p != null) {
                    title.text = txt(p['name']);
                    if (amt(p['price']) > 0) total.text = txt(p['price']);
                    if (titleErr) setD(() => titleErr = false);
                  }
                },
                icon: const Icon(Icons.price_change_outlined, size: 18),
                label: mat.Text(L('اختار من قائمة الأسعار', 'Pick from price list')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: title,
                onChanged: (v) {
                  if (titleErr && v.trim().isNotEmpty) setD(() => titleErr = false);
                },
                decoration: deco(L('اسم الخطة (مثلاً: علاج عصب، تقويم)', 'Plan (root canal, braces)'), Icons.medical_services_outlined).copyWith(
                  errorText: titleErr ? L('اكتب اسم الخطة', 'Enter a plan name') : null,
                  errorStyle: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w600, fontSize: 12),
                  fillColor: titleErr ? (isDark ? const Color(0xFF3A2430) : const Color(0xFFFEECEC)) : (isDark ? const Color(0xFF232838) : kChip),
                  prefixIcon: Icon(Icons.medical_services_outlined, color: titleErr ? const Color(0xFFDC2626) : kMuted),
                  errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.6)),
                  focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFDC2626), width: 1.6)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(controller: toothC, decoration: deco(L('رقم السن (اختياري)', 'Tooth no. (optional)'), Icons.healing_rounded)),
              const SizedBox(height: 10),
              TextField(controller: n, keyboardType: TextInputType.number, decoration: deco(L('عدد الجلسات', 'Number of sessions'), Icons.format_list_numbered_rounded)),
              const SizedBox(height: 10),
              TextField(controller: total, keyboardType: TextInputType.number, decoration: deco(L('السعر الكلي للخطة', 'Total price'), Icons.payments_outlined)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))),
            FilledButton(
              onPressed: () {
                if (title.text.trim().isEmpty) {
                  setD(() => titleErr = true);
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: mat.Text(L('إنشاء', 'Create')),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final count = (int.tryParse(n.text.trim()) ?? 1).clamp(1, 30);
    final tot = double.tryParse(total.text.trim().replaceAll(',', '.')) ?? 0;
    if (title.text.trim().isEmpty) {
      toast(context, L('اكتب اسم الخطة', 'Enter a plan name'));
      return;
    }
    try {
      final p = await sb.from('treatment_plans').insert({'clinic_id': widget.clinicId, 'patient_id': pid, 'title': title.text.trim(), 'tooth': toothC.text.trim().isEmpty ? null : toothC.text.trim(), 'total': tot}).select('id').single();
      final each = (tot / count * 100).round() / 100;
      await sb.from('plan_sessions').insert([
        for (int i = 1; i <= count; i++) {'plan_id': p['id'], 'clinic_id': widget.clinicId, 'patient_id': pid, 'session_no': i, 'title': L('جلسة $i', 'Session $i'), 'amount': i == count ? ((tot - each * (count - 1)) * 100).round() / 100 : each}
      ]);
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أنشئ الخطة. شغّل ملف SQL بتاع النسخة دي.', 'Could not create the plan. Run this version\'s SQL file.'));
    }
    reload();
  }

  Future<void> editSession(Map s) async {
    final title = TextEditingController(text: txt(s['title']));
    final work = TextEditingController(text: txt(s['work']));
    final amount = TextEditingController(text: amt(s['amount']).toStringAsFixed(amt(s['amount']) == amt(s['amount']).roundToDouble() ? 0 : 2));
    DateTime? date = s['scheduled_on'] == null ? null : DateTime.tryParse(txt(s['scheduled_on']));
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: mat.Text(L('جلسة ${s['session_no']}', 'Session ${s['session_no']}')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: title, decoration: deco(L('الوصف', 'Description'), Icons.notes_rounded)),
            const SizedBox(height: 10),
            TextField(controller: work, minLines: 2, maxLines: 5, decoration: deco(L('المطلوب عمله في الجلسة دي (مثلاً: تنضيف القنوات)', 'What will be done this session (e.g. clean the canals)'), Icons.assignment_outlined)),
            const SizedBox(height: 10),
            TextField(controller: amount, keyboardType: TextInputType.number, decoration: deco(L('سعر الجلسة', 'Session price'), Icons.payments_outlined)),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.event_rounded),
              label: mat.Text(date == null ? L('ميعاد الجلسة (اختياري)', 'Session date (optional)') : isoDate(date!)),
              onPressed: () async {
                final d = await showDatePicker(context: ctx, initialDate: date ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(DateTime.now().year + 3), locale: Locale(gLang.value));
                if (d != null) setD(() => date = d);
              },
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, 'del'), child: mat.Text(L('حذف', 'Delete'), style: const TextStyle(color: Color(0xFFDC2626)))),
            TextButton(onPressed: () => Navigator.pop(ctx), child: mat.Text(L('إلغاء', 'Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, 'save'), child: mat.Text(L('حفظ', 'Save'))),
          ],
        ),
      ),
    );
    if (r == null) return;
    if (r == 'del') {
      await sb.from('plan_sessions').delete().eq('id', s['id']);
    } else {
      await sb.from('plan_sessions').update({'title': title.text.trim().isEmpty ? txt(s['title']) : title.text.trim(), 'work': work.text.trim().isEmpty ? null : work.text.trim(), 'amount': double.tryParse(amount.text.trim().replaceAll(',', '.')) ?? amt(s['amount']), 'scheduled_on': date == null ? null : isoDate(date!)}).eq('id', s['id']);
    }
    reload();
  }

  // Mark a session done. If it has a price, it becomes a charge on the patient (so Accounts, debts and reports count it).
  Future<void> completeSession(Map plan, Map s) async {
    final a = amt(s['amount']);
    final paid = TextEditingController(text: a.toStringAsFixed(a == a.roundToDouble() ? 0 : 2));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: mat.Text(L('تمت الجلسة ${s['session_no']}', 'Session ${s['session_no']} done')),
        content: a > 0
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                mat.Text(L('سعر الجلسة: ', 'Session price: ') + money(a)),
                const SizedBox(height: 10),
                TextField(controller: paid, keyboardType: TextInputType.number, decoration: deco(L('المدفوع دلوقتي', 'Paid now'), Icons.payments_outlined)),
              ])
            : mat.Text(L('تسجيل الجلسة كمنتهية؟', 'Mark this session as done?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('تأكيد', 'Confirm'))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      if (a > 0) {
        var pd = double.tryParse(paid.text.trim().replaceAll(',', '.')) ?? 0;
        if (pd > a) pd = a;
        if (pd < 0) pd = 0;
        await sb.from('patient_charges').insert({'clinic_id': widget.clinicId, 'patient_id': pid, 'kind': 'procedure', 'title': txt(plan['title']) + ' - ' + txt(s['title']), 'amount': a, 'paid_amount': pd});
      }
      await sb.from('plan_sessions').update({'done': true, 'done_at': DateTime.now().toUtc().toIso8601String()}).eq('id', s['id']);
      final all = List<dynamic>.from(await sb.from('plan_sessions').select('done').eq('plan_id', plan['id']));
      if (all.isNotEmpty && all.every((x) => x['done'] == true)) {
        await sb.from('treatment_plans').update({'status': 'done'}).eq('id', plan['id']);
        // الخطة خلصت: السن نفسه بيتحول لـ"تم علاجه" من غير أي خطوة زيادة من الدكتور.
        // نفس العلامة اللي زرار «تم علاج السن ✓» بيكتبها، فمفيش حالة تانية للشارت يتعلمها.
        final pt = txt(plan['tooth']);
        if (pt.isNotEmpty) {
          final s2 = surfOf(pt);
          if (s2['_done'] != 'auto') {
            s2['_done'] = 'auto';   // أوتوماتيك: بيتشال لو الخطة اتفتحت تاني أو اتلغت
            await saveTooth(pt, surfaces: s2);
          }
        }
      }
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ، جرّب تاني.', 'Something went wrong, try again.'));
    }
    reload();
  }

  // ---- v19: selected tooth + detail panel (side view + surfaces) ----
  String? sel;
  String brush = 'cavity';
  Map<String, Map> tl = {};
  final noteCtl = TextEditingController();
  final customCtl = TextEditingController();

  Map recOf(String t) => tl[t] ?? {};
  String statusOf(String t) => txt(recOf(t)['status']).isEmpty ? 'healthy' : txt(recOf(t)['status']);
  Map<String, dynamic> surfOf(String t) => recOf(t)['surfaces'] is Map ? Map<String, dynamic>.from(recOf(t)['surfaces'] as Map) : <String, dynamic>{};

  void selectTooth(String t) {
    setState(() {
      sel = t;
      noteCtl.text = txt(recOf(t)['note']);
    });
    if (scroll.hasClients) scroll.animateTo(0, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
  }

  Future<void> saveTooth(String t, {String? status, Map<String, dynamic>? surfaces, String? note}) async {
    final cur = recOf(t);
    final rec = {
      'tooth': t,
      'status': status ?? statusOf(t),
      'surfaces': surfaces ?? surfOf(t),
      'note': note ?? cur['note'],
    };
    setState(() => tl[t] = rec);
    try {
      await sb.from('tooth_status').upsert({
        'clinic_id': widget.clinicId,
        'patient_id': pid,
        'tooth': t,
        'status': rec['status'],
        'surfaces': rec['surfaces'],
        'note': txt(rec['note']).isEmpty ? null : txt(rec['note']),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'patient_id,tooth');
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أحفظ. شغّل ملف SQL بتاع النسخة دي.', 'Could not save. Run this version\'s SQL file.'));
    }
  }

  // _done: '1' = الدكتور علّمه بإيده · 'auto' = خطة العلاج خلصت لوحدها.
  // الاتنين معناهم "تم العلاج" (✓)، بس الاتوماتيك بس هو اللي بيتشال لوحده.
  bool doneOf(String t) { final v = txt(surfOf(t)['_done']); return v == '1' || v == 'auto'; }

  // بتشيل علامة ✓ الأوتوماتيك بس. علامة الدكتور بإيده مبتتشالش من النظام.
  Future<void> clearAutoDone(String t) async {
    if (t.isEmpty) return;
    final s2 = surfOf(t);
    if (txt(s2['_done']) != 'auto') return;
    s2.remove('_done');
    await saveTooth(t, surfaces: s2);
  }

  // مشكلة جديدة على السن معناها إنه مش متعالج خلاص: بنشيل علامة ✓ بالاتنين.
  Future<void> clearDone(String t) async {
    final s2 = surfOf(t);
    if (s2['_done'] == null) return;
    s2.remove('_done');
    await saveTooth(t, surfaces: s2);
  }

  // المرض المخصص بيتخزن جوه نفس عمود surfaces بمفتاح _cond، فبيرجع مع السن
  // في أي تحميل للصفحة من غير أي تغيير في الداتابيز.
  Future<void> saveCustom(String t) async {
    final v = customCtl.text.trim();
    if (v.isEmpty) return;
    final s2 = surfOf(t);
    s2['_cond'] = v;
    s2.remove('_done');   // مشكلة مكتوبة = مش متعالج خلاص
    // status = other، يعني السن بيبقى "فيه مشكلة" على الشارت زي أي مرض من اللستة.
    await saveTooth(t, status: 'other', surfaces: s2);
    if (mounted) setState(() {});
  }

  // اختيار مرض من اللستة للسن كله: بيشيل المرض المخصص (بقى للسن حالة معروفة).
  Future<void> saveWhole(String t, String st) async {
    final s2 = surfOf(t);
    s2.remove('_cond');
    // مشكلة صريحة على السن كله = مش متعالج خلاص.
    if (st == 'cavity' || st == 'extraction') s2.remove('_done');
    await saveTooth(t, status: st, surfaces: s2);
  }

  Color crownColor(String? st) => (st == null || st == 'healthy') ? Colors.white : (kToothStatus[st]![2] as Color);

  // One tooth column: buccal view, occlusal (top) view with surfaces, lingual view (AveoDent style).
  Widget toothCell(String t, bool upper, Set<String> planned, double cw) {
    final q = qOf(t);
    final leftMesial = !(q == 1 || q == 4);
    final left = leftMesial ? 'M' : 'D', right = leftMesial ? 'D' : 'M';
    final st = statusOf(t);
    final missing = st == 'missing';
    final surf = surfOf(t);
    final kind = toothKind(t);
    final isSel = sel == t;
    Color? zone(String k) => surf[k] != null ? crownColor(surf[k]) : (st != 'healthy' && !missing ? crownColor(st) : null);
    final sideW = cw - 4, sideH = (cw - 4) * 1.55, occ = cw - 8;
    Widget side(String k) => SizedBox(
          width: sideW,
          height: sideH,
          child: CustomPaint(painter: _SidePainter(kind, upper, zone(k) ?? Colors.white, missing)),
        );
    final occView = SizedBox(
      width: occ,
      height: occ,
      child: CustomPaint(painter: _SurfacePainter({for (final k in ['B', 'L', 'M', 'D', 'O']) k: zone(k)}, left, right, kind)),
    );
    final isDone = doneOf(t);
    final num = FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
      mat.Text(t, style: TextStyle(fontSize: 12, color: isSel ? kPrimary : kInk, fontWeight: FontWeight.w900)),
      if (isDone) const Padding(padding: EdgeInsets.only(left: 2), child: Icon(Icons.check_circle_rounded, size: 22, color: Color(0xFF16A34A))),
    ]));
    final views = upper ? [side('B'), const SizedBox(height: 3), occView, const SizedBox(height: 3), side('L')] : [side('L'), const SizedBox(height: 3), occView, const SizedBox(height: 3), side('B')];
    final dots = Row(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [
      if (planned.contains(t)) Container(width: 8, height: 8, margin: const EdgeInsets.symmetric(horizontal: 1), decoration: const BoxDecoration(color: kCoral, shape: BoxShape.circle)),
      if (surf.keys.any((k) => k != '_done') || txt(recOf(t)['note']).isNotEmpty) Container(width: 8, height: 8, margin: const EdgeInsets.symmetric(horizontal: 1), decoration: const BoxDecoration(color: kPrimary, shape: BoxShape.circle)),
      if (!planned.contains(t) && !surf.keys.any((k) => k != '_done') && txt(recOf(t)['note']).isEmpty) const SizedBox(height: 8),
    ]);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => selectTooth(t),
      child: Container(
        width: cw,
        margin: const EdgeInsets.symmetric(horizontal: 0),
        padding: const EdgeInsets.symmetric(vertical: 4),
        decoration: BoxDecoration(color: isSel ? kPrimary.withAlpha(30) : null, borderRadius: BorderRadius.circular(10), border: isSel ? Border.all(color: kPrimary, width: 1.6) : null),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (upper) ...[num, dots],
          ...views,
          if (!upper) ...[dots, num],
        ]),
      ),
    );
  }

  Widget quadrant(int q, Set<String> planned, double bw, {bool kids = false}) {
    const names = {1: ['فوق يمين', 'Upper right'], 2: ['فوق شمال', 'Upper left'], 3: ['تحت شمال', 'Lower left'], 4: ['تحت يمين', 'Lower right']};
    const colors = {1: Color(0xFF6C5CE7), 2: Color(0xFF0F766E), 3: Color(0xFFB45309), 4: Color(0xFF7C3AED)};
    final teeth = kids
        ? (q == 1 ? ['55', '54', '53', '52', '51'] : q == 2 ? ['61', '62', '63', '64', '65'] : q == 3 ? ['71', '72', '73', '74', '75'] : ['85', '84', '83', '82', '81'])
        : (q == 1 ? ['18', '17', '16', '15', '14', '13', '12', '11'] : q == 2 ? ['21', '22', '23', '24', '25', '26', '27', '28'] : q == 3 ? ['31', '32', '33', '34', '35', '36', '37', '38'] : ['48', '47', '46', '45', '44', '43', '42', '41']);
    final upper = q <= 2;
    final c = colors[q]!;
    final cw = ((bw - 24) / (kids ? 6 : 8)).floorToDouble().clamp(30.0, 64.0);
    return Container(
      width: bw,
      decoration: BoxDecoration(color: kSurface, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.withAlpha(90), width: 2), boxShadow: const [BoxShadow(color: Color(0x146C5CE7), blurRadius: 12, offset: Offset(0, 4))]),
      child: Column(children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: c.withAlpha(28), borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
          child: Row(children: [
            Container(width: 24, height: 24, alignment: Alignment.center, decoration: BoxDecoration(color: c, shape: BoxShape.circle), child: mat.Text('${kids ? q + 4 : q}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13))),
            const SizedBox(width: 8),
            Expanded(child: mat.Text(L(names[q]![0], names[q]![1]) + (kids ? L(' (أطفال)', ' (children)') : '') + (q == 1 || q == 4 ? L('  (يمين المريض)', '  (patient\'s right)') : L('  (شمال المريض)', '  (patient\'s left)')), style: TextStyle(fontWeight: FontWeight.w900, color: c, fontSize: 14))),
          ]),
        ),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Padding(padding: const EdgeInsets.fromLTRB(8, 6, 8, 8), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [for (final t in teeth) toothCell(t, upper, planned, cw)])),
        ),
      ]),
    );
  }

  // Four quadrants: upper right | upper left, lower right | lower left. Two per row if there is room, else one under another.
  String mode = 'adult'; // adult, kids, both
  bool modeSet = false;
  DateTime? birth;
  // السن اللي الدكتور بيكتبه بإيده (من غير تاريخ ميلاد). مش بيتحفظ في الداتابيز.
  int? ageTyped;

  // السن المكتوب بإيده بيغلب تاريخ الميلاد لحد ما يتقفل الصفحة.
  double? get ageYears => ageTyped != null
      ? ageTyped!.toDouble()
      : (birth == null ? null : DateTime.now().difference(birth!).inDays / 365.25);

  Future<void> typeAge() async {
    final c = TextEditingController(text: ageYears == null ? '' : '${ageYears!.floor()}');
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: mat.Text(L('اكتب سن المريض', "Type the patient's age")),
        content: TextField(controller: c, keyboardType: TextInputType.number, autofocus: true, decoration: deco(L('السن بالسنين', 'Age in years'), Icons.cake_rounded)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: mat.Text(L('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(c.text.trim().replaceAll(RegExp(r'[^0-9]'), ''))),
            child: mat.Text(L('تمام', 'OK')),
          ),
        ],
      ),
    );
    if (!mounted) return;
    setState(() {
      if (v != null && v >= 0 && v <= 120) ageTyped = v;
      autoMode();
    });
  }

  // Chart type follows the patient's age: under 6 children's teeth, 6 to 12 both (mixed), older adult teeth.
  // Marks already saved on a type of tooth keep that type visible.
  void autoMode() {
    final a = ageYears;
    var m = a == null ? 'adult' : a < 6 ? 'kids' : a <= 12.5 ? 'both' : 'adult';
    final hasKid = tl.keys.any((k) => k.isNotEmpty && int.parse(k.substring(0, 1)) >= 5);
    final hasAdult = tl.keys.any((k) => k.isNotEmpty && int.parse(k.substring(0, 1)) < 5);
    if (hasKid && m == 'adult') m = hasAdult || a != null ? 'both' : 'kids';
    if (hasAdult && m == 'kids') m = 'both';
    mode = m;
  }

  Future<void> pickBirth() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: birth ?? DateTime(now.year - 25, 1, 1), firstDate: DateTime(1925), lastDate: now, locale: Locale(gLang.value), helpText: L('تاريخ ميلاد المريض', 'Patient birth date'));
    if (d == null) return;
    try {
      await sb.from('patients').update({'birth_date': isoDate(d)}).eq('id', pid);
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أحفظ تاريخ الميلاد.', 'Could not save the birth date.'));
      return;
    }
    setState(() {
      birth = d;
      ageTyped = null;
      autoMode();
    });
  }

  Widget chartSet(Set<String> planned, double avail, bool kids) {
    final two = avail >= 760 && !gPhoneScreen;
    final bw = two ? (avail - 14) / 2 : avail;
    if (two) {
      return Directionality(textDirection: TextDirection.ltr, child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [quadrant(1, planned, bw, kids: kids), const SizedBox(width: 14), quadrant(2, planned, bw, kids: kids)]),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [quadrant(4, planned, bw, kids: kids), const SizedBox(width: 14), quadrant(3, planned, bw, kids: kids)]),
      ]));
    }
    return Column(children: [for (final q in [1, 2, 4, 3]) Padding(padding: const EdgeInsets.only(bottom: 12), child: quadrant(q, planned, bw, kids: kids))]);
  }

  // Four quadrants: upper right | upper left, lower right | lower left. Two per row if there is room, else one under another.
  // The 3D chart replaces the old drawing; everything around it stays as it was.
  // نفس الشارت بس بيملا الارتفاع المتاح (للعرض الكبير).
  Widget chart3dFill() => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: chartSurface(),
      );

  // الشارت بيتشال وهو فاتح أي حوار (شوف didPushNext).
  bool hideChart = false;

  // بند ٤: الفك اللي بيتعرض في المجسم — الاتنين / العلوي / السفلي.
  String jaw = 'both';
  void setJaw(String v) {
    setState(() => jaw = v);
    _publishCtx();
  }

  Widget jawRow() => Wrap(spacing: 8, runSpacing: 6, children: [
        for (final j in [['both', 'الفكين', 'Both'], ['upper', 'الفك العلوي', 'Upper'], ['lower', 'الفك السفلي', 'Lower']])
          ChoiceChip(
            label: mat.Text(L(j[1], j[2])),
            selected: jaw == j[0],
            onSelected: (_) => setJaw(j[0]),
          ),
      ]);

  // الشارت اللي بيتعرض: المجسم للكبار، وخريطة الأطفال لما السن يقول كده.
  Widget chartArea(Set<String> planned, double avail, {bool fill = false}) {
    /* الماكيت: المجسّم بس. مفيش صف أزرار الفكين (المكبر/العلوي/السفلي)
       ولا بانل الأطفال — الشاشة كلها للفك. */
    if (hideChart) return const SizedBox.shrink();
    return fill ? chart3dFill() : chart3d(avail);
  }

  Widget chart3d(double avail) => SizedBox(
        height: chartH > 0 ? chartH : (gPhoneScreen ? 520 : 620),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: chartSurface(),
        ),
      );

  Widget chart(Set<String> planned, double avail) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, children: [
          for (final m in [['adult', 'أسنان كبار', 'Adult teeth'], ['kids', 'أسنان أطفال (لبنية)', 'Children\'s teeth'], ['both', 'الاتنين (مختلطة)', 'Both (mixed)']])
            ChoiceChip(label: mat.Text(L(m[1], m[2])), selected: mode == m[0], onSelected: (_) => setState(() => mode = m[0])),
        ]),
        const SizedBox(height: 10),
        if (mode != 'kids') chartSet(planned, avail, false),
        if (mode == 'both') const SizedBox(height: 14),
        if (mode != 'adult') chartSet(planned, avail, true),
      ]);

  // Which surface zone was tapped on the 5-zone square (B top, L bottom, M/D sides, O centre).
  String zoneAt(Offset p, double size, String left, String right) {
    final x = p.dx / size, y = p.dy / size;
    if (x > .3 && x < .7 && y > .3 && y < .7) return 'O';
    final dx = x - .5, dy = y - .5;
    if (dx.abs() > dy.abs()) return dx < 0 ? left : right;
    return dy < 0 ? 'B' : 'L';
  }

  Widget detailPanel(String t, Set<String> planned) {
    final q = qOf(t);
    final upper = q <= 2;
    final leftIsMesial = q == 1 || q == 4; // chart is drawn with patient's right on the left, midline in the middle
    final left = leftIsMesial ? 'D' : 'M', right = leftIsMesial ? 'M' : 'D';
    // On the left half of the chart the midline is to the right, so mesial is the right side.
    final st = statusOf(t);
    final info = kToothStatus[st]!;
    final surf = surfOf(t);
    final colors = <String, Color?>{for (final k in ['B', 'L', 'M', 'D', 'O']) k: surf[k] == null ? null : (kToothStatus[surf[k]]?[2] as Color?)};
    const names = {'B': ['خد', 'Cheek'], 'L': ['لسان', 'Tongue'], 'M': ['أمامي', 'Mesial'], 'D': ['خلفي', 'Distal'], 'O': ['مضغ', 'Chew']};
    const sz = 150.0;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: mat.Text(L('سن رقم $t', 'Tooth $t') + '  •  ' + toothName(t), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: kInk))),
          IconButton(onPressed: () => setState(() => sel = null), icon: const Icon(Icons.close_rounded)),
        ]),
        const SizedBox(height: 8),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Wrap(spacing: 18, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, alignment: WrapAlignment.center, children: [
            Column(children: [
              SizedBox(width: 100, height: 160, child: CustomPaint(painter: _SidePainter(toothKind(t), upper, crownColor(st), st == 'missing'))),
              mat.Text(L('منظر جانبي', 'Side view'), style: TextStyle(color: kMuted, fontSize: 12)),
            ]),
            Column(children: [
              GestureDetector(
                onTapDown: (d) {
                  if (brush == '_custom') return; // المرض المخصص بيتسجل على السن كله، مش على وش
                  final z = zoneAt(d.localPosition, sz, left, right);
                  final s2 = surfOf(t);
                  if (s2[z] == brush) {
                    s2.remove(z);
                  } else {
                    s2[z] = brush;
                  }
                  saveTooth(t, surfaces: s2);
                },
                child: SizedBox(
                  width: sz,
                  height: sz,
                  child: Stack(children: [
                    CustomPaint(size: const Size(sz, sz), painter: _SurfacePainter(colors, left, right, toothKind(t))),
                    for (final e in {'B': const Offset(.5, .14), 'L': const Offset(.5, .86), left: const Offset(.14, .5), right: const Offset(.86, .5), 'O': const Offset(.5, .5)}.entries)
                      Positioned(left: e.value.dx * sz - 20, top: e.value.dy * sz - 8, width: 40, child: IgnorePointer(child: Center(child: mat.Text(L(names[e.key]![0], names[e.key]![1]), style: const TextStyle(fontSize: 10, color: Colors.black54, fontWeight: FontWeight.w700))))),
                  ]),
                ),
              ),
              mat.Text(L('منظر من فوق: اضغط على الوش', 'Top view: tap a surface'), style: TextStyle(color: kMuted, fontSize: 12)),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        mat.Text(brush == '_custom' ? L('اكتب اسم المرض، وبعدين اضغط "حفظ" — بيتسجل على السن كله.', 'Type the condition, then tap "Save" — it is saved on the whole tooth.') : L('اختار الحالة، وبعدين اضغط على الوش (أو "السن كله"):', 'Pick a condition, then tap a surface (or "whole tooth"):'), style: TextStyle(color: kMuted, fontSize: 12.5)),
        const SizedBox(height: 6),
        if (txt(surfOf(t)['_cond']).isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Icon(Icons.edit_note_rounded, size: 18, color: Color(0xFF6C5CE7)),
              const SizedBox(width: 6),
              Expanded(child: mat.Text(L('مرض مخصص: ', 'Custom condition: ') + txt(surfOf(t)['_cond']), style: TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 13))),
              IconButton(
                tooltip: L('شيل المرض المخصص', 'Remove custom condition'),
                onPressed: () {
                  final s2 = surfOf(t);
                  s2.remove('_cond');
                  saveTooth(t, status: statusOf(t) == 'other' ? 'healthy' : statusOf(t), surfaces: s2);
                },
                icon: const Icon(Icons.close_rounded, size: 16),
              ),
            ]),
          ),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final e in kToothStatus.entries)
            if (e.key != 'other')
            ChoiceChip(
              label: mat.Text(L(e.value[0] as String, e.value[1] as String)),
              selected: brush == e.key,
              onSelected: (_) => setState(() => brush = e.key),
            ),
          ChoiceChip(
            avatar: const Icon(Icons.edit_note_rounded, size: 18),
            label: mat.Text(L('مرض تاني (اكتبه)', 'Other (type it)')),
            selected: brush == '_custom',
            onSelected: (_) {
              customCtl.text = txt(surfOf(t)['_cond']);
              setState(() => brush = '_custom');
            },
          ),
        ]),
        if (brush == '_custom') ...[
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextField(
                controller: customCtl,
                decoration: deco(L('اكتب اسم المرض أو الحالة', 'Type the condition'), Icons.edit_note_rounded),
                onSubmitted: (_) => saveCustom(t),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(onPressed: () => saveCustom(t), child: mat.Text(L('حفظ', 'Save'))),
          ]),
        ],
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (brush != '_custom')
            FilledButton.tonalIcon(onPressed: () => saveWhole(t, brush), icon: const Icon(Icons.format_color_fill_rounded, size: 18), label: mat.Text(L('السن كله: ', 'Whole tooth: ') + L(kToothStatus[brush]![0] as String, kToothStatus[brush]![1] as String))),
          FilledButton.icon(
            onPressed: () {
              final s3 = surfOf(t);
              if (doneOf(t)) { s3.remove('_done'); } else { s3['_done'] = '1'; }
              saveTooth(t, surfaces: s3);
            },
            icon: Icon(doneOf(t) ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded, size: 18),
            label: mat.Text(doneOf(t) ? L('تم العلاج ✓ (اضغط للإلغاء)', 'Treated ✓ (tap to undo)') : L('تم علاج السن ✓', 'Mark treated ✓')),
          ),
          OutlinedButton.icon(onPressed: () => saveTooth(t, status: 'healthy', surfaces: <String, dynamic>{}), icon: const Icon(Icons.cleaning_services_rounded, size: 18), label: mat.Text(L('مسح الكل', 'Clear all'))),
          OutlinedButton.icon(onPressed: () => addPlan(tooth: t), icon: const Icon(Icons.checklist_rounded, size: 18), label: mat.Text(L('خطة علاج لهذا السن', 'Plan for this tooth'))),
        ]),
        const SizedBox(height: 10),
        TextField(
          controller: noteCtl,
          decoration: deco(L('ملاحظة على السن (بتتحفظ لما تخرج من الخانة)', 'Tooth note (saved when you leave the field)'), Icons.notes_rounded),
          onTapOutside: (_) {
            if (txt(noteCtl.text) != txt(recOf(t)['note'])) saveTooth(t, note: noteCtl.text.trim());
          },
          onSubmitted: (v) => saveTooth(t, note: v.trim()),
        ),
      ]),
    );
  }

  final scroll = ScrollController();
  // Keyboard scrolling for the whole screen: the 3D chart never keeps focus, so
  // arrows / PageUp / PageDown / space / Home / End land here.
  final FocusNode _keyFocus = FocusNode(debugLabel: 'teeth-keys');

  KeyEventResult _onKey(FocusNode n, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    if (!scroll.hasClients) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final max = scroll.position.maxScrollExtent;
    final page = scroll.position.viewportDimension * 0.85;
    double? target;
    if (k == LogicalKeyboardKey.arrowDown) target = scroll.offset + 80;
    else if (k == LogicalKeyboardKey.arrowUp) target = scroll.offset - 80;
    else if (k == LogicalKeyboardKey.pageDown || k == LogicalKeyboardKey.space) target = scroll.offset + page;
    else if (k == LogicalKeyboardKey.pageUp) target = scroll.offset - page;
    else if (k == LogicalKeyboardKey.home) target = 0;
    else if (k == LogicalKeyboardKey.end) target = max;
    if (target == null) return KeyEventResult.ignored;
    scroll.animateTo(target.clamp(0.0, max), duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    return KeyEventResult.handled;
  }

  @override
   Widget build(BuildContext context) {
     // السكرتيرة ملهاش دعوة بالكشف ولا بالشارت ولا بالتقويم.
     if (gStaffMode) return const StaffBlocked();
     return _buildPage(context);
   }
   
   /* الصفحة ماكيت: الفك ٣دي بس ملء الشاشة. مفيش عنوان، مفيش لوحة، مفيش خطط،
      مفيش أزرار، مفيش FAB. كل اللي باقي هو المجسّم والكاميرا واللمس. */
   Widget _buildPage(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFEEF1F7),
        body: Column(children: [
          /* شريط رفيع فوق الكانفس: السهم هنا مش فوق الـiframe، فاللمسة بتوصله.
             المجسّم لسه واخد باقي الشاشة كلها. */
          SizedBox(
            height: 46,
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 10, top: 3),
                child: _backPill(context),
              ),
            ),
          ),
          Expanded(child: Focus(
          focusNode: _keyFocus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: FutureBuilder<Map<String, dynamic>>(
          future: f,
          builder: (context, s) {
            if (s.hasError) return Empty(Icons.error_outline, L('الشاشة مش جاهزة. شغّل ملف SQL بتاع النسخة دي الأول.', 'Not ready. Run this version\'s SQL file first.'));
            if (!s.hasData) return const Center(child: CircularProgressIndicator());
            final plans = s.data!['plans'] as List;
            final planned = <String>{};
            for (final p in plans) {
              if (p['status'] == 'active' && txt(p['tooth']).isNotEmpty) planned.add(txt(p['tooth']));
            }
            Widget head() => Panel(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    mat.Text(L('خريطة الأسنان (اضغط على أي سن لتفاصيله)', 'Tooth chart (tap a tooth for details)'), style: TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                    const SizedBox(height: 6),
                    mat.Text(L('أربع أرباع (الترقيم العالمي FDI، الكبار 11-48 والأطفال 51-85). كل سن عليه علامة واحدة: ✓ اتعراله علاج، ✗ فيه مشكلة، وخط متقطع = سن مفقود. ولو المرض مش موجود في اللستة، اكتبه بنفسك من بانل السن.', 'Four quadrants (FDI numbering). Each tooth carries one mark: ✓ treated, ✗ has a problem, dashed line = missing. If a condition is not in the list, type it yourself in the tooth panel.'), style: TextStyle(color: kMuted, fontSize: 12, height: 1.5)),
                    Row(children: [
                      Icon(Icons.cake_rounded, size: 18, color: kMuted),
                      const SizedBox(width: 6),
                      Expanded(child: mat.Text(ageYears == null ? L('تاريخ الميلاد مش متسجل (نوع الخريطة بيتحدد بالسن لما تسجله)', 'Birth date not set (chart type follows age once set)') : L('العمر: ${ageYears!.floor()} سنة', 'Age: ${ageYears!.floor()} years'), style: TextStyle(color: kMuted, fontSize: 12.5))),
                      TextButton(onPressed: typeAge, child: mat.Text(L('اكتب السن', 'Type age'))),
                      TextButton(onPressed: pickBirth, child: mat.Text(ageYears == null ? L('سجّل تاريخ الميلاد', 'Set birth date') : L('تعديل', 'Edit'))),
                    ]),
                  ]),
                );
            Widget plansList() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SectionTitle(L('خطط العلاج', 'Treatment plans')),
                  if (plans.isEmpty) Empty(Icons.checklist_rounded, L('مفيش خطط. اضغط "خطة علاج".', 'No plans yet. Tap "New plan".')),
                  for (final p in plans) planCard(p as Map),
                ]);
            /* المجسّم بياخد الشاشة كلها على أي مقاس */
            return LayoutBuilder(builder: (context, c) {
              return SizedBox.expand(child: chartArea(planned, c.maxWidth, fill: true));
            });
          },
          ))),
        ]),
      );

  /* سهم رجوع واحد هادي: بيرجع للشاشة اللي جيت منها، ولو مفيش حاجة تحته
     (الشاشة هي الأولى في الستاك) بيروح لشاشة الأسنان اللي بتتفتح من القائمة —
     نفس وجهة «رجوع» في الشل، مش شاشة فاضية. */
  Widget _backPill(BuildContext context) => Material(
        color: Colors.white.withOpacity(0.62),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            final nav = Navigator.of(context);
            if (nav.canPop()) {
              nav.pop();
            } else {
              nav.pushReplacement(MaterialPageRoute(
                builder: (_) => PatientPickerPage(
                  clinicId: widget.clinicId,
                  title: L('خريطة الأسنان وخطط العلاج', 'Tooth chart & plans'),
                ),
              ));
            }
          },
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(Icons.arrow_forward_rounded, size: 19, color: kInk.withOpacity(0.72)),
          ),
        ),
      );

  Widget planCard(Map p) {
    final ss = List<dynamic>.from(p['plan_sessions'] ?? []);
    ss.sort((a, b) => (a['session_no'] as num).compareTo(b['session_no'] as num));
    final done = ss.where((x) => x['done'] == true).length;
    final col = p['status'] == 'done' ? const Color(0xFF16A34A) : p['status'] == 'cancelled' ? kMuted : kPrimary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: mat.Text(txt(p['title']) + (txt(p['tooth']).isEmpty ? '' : '  •  ' + L('سن ', 'Tooth ') + txt(p['tooth'])), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: kInk))),
            mat.Text(p['status'] == 'done' ? L('خلصت', 'Done') : p['status'] == 'cancelled' ? L('ملغية', 'Cancelled') : L('شغالة', 'Active'), style: TextStyle(color: col, fontWeight: FontWeight.w800, fontSize: 12.5)),
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'cancel') {
                  await sb.from('treatment_plans').update({'status': 'cancelled'}).eq('id', p['id']);
                  await clearAutoDone(txt(p['tooth']));
                }
                if (v == 'reopen') {
                  await sb.from('treatment_plans').update({'status': 'active'}).eq('id', p['id']);
                  await clearAutoDone(txt(p['tooth']));
                }
                if (v == 'add') {
                  await sb.from('plan_sessions').insert({'plan_id': p['id'], 'clinic_id': widget.clinicId, 'patient_id': pid, 'session_no': ss.length + 1, 'title': L('جلسة ${ss.length + 1}', 'Session ${ss.length + 1}'), 'amount': 0});
                }
                if (v == 'del') {
                  final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: mat.Text(L('حذف الخطة؟', 'Delete plan?')), content: mat.Text(L('الجلسات اللي اتحسبت قبل كده فلوسها فضلت في الحسابات.', 'Charges already recorded stay in Accounts.')), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('لا', 'No'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('حذف', 'Delete')))]));
                  if (ok == true) {
                    await sb.from('treatment_plans').delete().eq('id', p['id']);
                    await clearAutoDone(txt(p['tooth']));
                  }
                }
                reload();
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'add', child: mat.Text(L('إضافة جلسة', 'Add session'))),
                PopupMenuItem(value: p['status'] == 'cancelled' ? 'reopen' : 'cancel', child: mat.Text(p['status'] == 'cancelled' ? L('إعادة فتح', 'Reopen') : L('إلغاء الخطة', 'Cancel plan'))),
                PopupMenuItem(value: 'del', child: mat.Text(L('حذف الخطة', 'Delete plan'))),
              ],
            ),
          ]),
          const SizedBox(height: 6),
          ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: ss.isEmpty ? 0 : done / ss.length, minHeight: 8, backgroundColor: kLine, color: col)),
          const SizedBox(height: 6),
          mat.Text(L('$done من ${ss.length} جلسات  •  السعر الكلي ${money(p['total'])}', '$done of ${ss.length} sessions  •  Total ${money(p['total'])}'), style: TextStyle(color: kMuted, fontSize: 12.5)),
          const SizedBox(height: 6),
          for (final s in ss)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              onTap: s['done'] == true ? null : () => editSession(s as Map),
              leading: Icon(s['done'] == true ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: s['done'] == true ? const Color(0xFF16A34A) : kMuted),
              title: mat.Text(txt(s['title']), style: TextStyle(fontWeight: FontWeight.w700, decoration: s['done'] == true ? TextDecoration.lineThrough : null)),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (txt(s['work']).isNotEmpty) mat.Text(txt(s['work']), style: TextStyle(color: kInk, height: 1.4)),
                mat.Text([if (amt(s['amount']) > 0) money(s['amount']), if (s['scheduled_on'] != null) txt(s['scheduled_on'])].join('  •  ')),
              ]),
              trailing: s['done'] == true || p['status'] != 'active' ? null : FilledButton.tonal(onPressed: () => completeSession(p, s as Map), child: mat.Text(L('تمت', 'Done'))),
            ),
        ]),
      ),
    );
  }
}

// Sidebar entry: choose a patient, then open the tooth chart.
class PatientPickerPage extends StatefulWidget {
  final String clinicId;
  final String title;
  final bool files;
  const PatientPickerPage({super.key, required this.clinicId, required this.title, this.files = false});
  @override
  State<PatientPickerPage> createState() => _PatientPickerPageState();
}

class _PatientPickerPageState extends State<PatientPickerPage> {
  String q = '';
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = sb.from('patients').select('id, full_name, phone').order('full_name').then((r) => List<dynamic>.from(r));
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        pageHeader(widget.title),
        Padding(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), child: TextField(onChanged: (v) => setState(() => q = v.trim()), decoration: deco(L('ابحث باسم المريض أو رقمه', 'Search patient name or phone'), Icons.search_rounded))),
        Expanded(
          child: FutureBuilder<List<dynamic>>(
            future: f,
            builder: (context, s) {
              if (s.hasError) return Empty(Icons.error_outline, L('مقدرتش أحمّل المرضى.', 'Could not load patients.'));
              if (!s.hasData) return const Center(child: CircularProgressIndicator());
              final list = s.data!.where((p) => q.isEmpty || txt(p['full_name']).contains(q) || txt(p['phone']).contains(q)).toList();
              if (list.isEmpty) return Empty(Icons.search_off_rounded, L('مفيش نتايج.', 'No results.'));
              return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                for (final p in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Panel(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TeethPage(clinicId: widget.clinicId, patient: p as Map))),
                      child: Row(children: [
                        Avatar(txt(p['full_name']), size: 38),
                        const SizedBox(width: 12),
                        Expanded(child: mat.Text(txt(p['full_name']), style: TextStyle(fontWeight: FontWeight.w800, color: kInk))),
                        mat.Text(txt(p['phone']), style: TextStyle(color: kMuted, fontSize: 12.5)),
                      ]),
                    ),
                  ),
              ]);
            },
          ),
        ),
      ]);
}


// =================== NEW IN v17: left sidebar + audit log + debts + reports ===================
class SideItem {
  final String id;
  final IconData icon;
  final String ar, en;
  final bool soon;
  final bool doctorOnly; // للدكتور بس: مبيظهرش للسكرتيرة خالص
  const SideItem(this.id, this.icon, this.ar, this.en, {this.soon = false, this.doctorOnly = false});
}

const kSideItems = <SideItem>[
  SideItem('today', Icons.dashboard_rounded, 'Dashboard • لوحة التحكم', 'Dashboard'),
  SideItem('appts', Icons.calendar_month_rounded, 'المواعيد', 'Appointments'),
  SideItem('patients', Icons.groups_rounded, 'المرضى', 'Patients'),
  SideItem('days', Icons.event_note_rounded, 'سجل الأيام', 'Day log', doctorOnly: true),
  SideItem('follow', Icons.update_rounded, 'متابعات', 'Follow-ups'),
  SideItem('accounts', Icons.account_balance_wallet_rounded, 'الحسابات', 'Accounts'),
  SideItem('procs', Icons.price_change_rounded, 'قائمة الأسعار وساعة الكرسي', 'Price list & chair time'),
  SideItem('debts', Icons.request_quote_rounded, 'مديونيات المرضى', 'Patient debts'),
  SideItem('teeth', Icons.healing_rounded, 'خريطة الأسنان وخطط العلاج', 'Tooth chart & plans'),
  SideItem('stock', Icons.inventory_2_rounded, 'المخزون والمشتريات', 'Inventory'),
];

// =================== Subscription lock (paid-until date, doctor renews) ===================
// قفل شاشة الدكتور مبني على clinic_subscription.paid_until في RoleRouter. VoltixGuard لا يقفل الدكتور.
class VoltixGuard extends StatefulWidget {
  final Map clinic;
  final Widget child;
  const VoltixGuard({super.key, required this.clinic, required this.child});
  @override
  State<VoltixGuard> createState() => _VoltixGuardState();
}

class _VoltixGuardState extends State<VoltixGuard> {
  /* فولتكس مابقاش له أي دور: مفيش نداء لشبكة فولتكس، ومفيش بانر «شغال بآخر حالة معروفة»،
     ومفيش قفل ولا منع من عنده. القفل الوحيد في RoleRouter من clinic_subscription.paid_until. */
  @override
  Widget build(BuildContext context) => widget.child;
}

// ================= التجديد: على مشروع العيادة، مش على فولتكس =================
// مسار الرفع القديم بتاع فولتكس اتشال بالكامل: مفيش رفع ولا طلب بيروح على مشروع
// فولتكس (اللي مش قايم أصلاً)، ومفيش أي fallback ليه. التجديد كله على مشروع
// العيادة: bucket subscription-proofs + جدول subscription_payments.

class SubscriptionLock extends StatefulWidget {
  final Map clinic;
  final VoidCallback onPaid;
  const SubscriptionLock({super.key, required this.clinic, required this.onPaid});
  @override
  State<SubscriptionLock> createState() => _SubscriptionLockState();
}

class _SubscriptionLockState extends State<SubscriptionLock> {
  bool checking = false;
  bool loadingReq = true;
  // آخر طلب تجديد للعيادة (أي حالة) — بنقراه من السيرفر مش من الذاكرة،
  // عشان الحالة تفضل صح بعد أي ريفريش أو قفل وفتح للتطبيق.
  Map<String, dynamic>? req;

  String get _cid => txt(widget.clinic['id']);
  String get _status => txt(req?['status']);
  DateTime? get _sentAt => req == null ? null : dt(req!['created_at']);

  // الطلب المعلّق بيمنع الرفع ١٤ يوم بس — بعد كده بنسمح يرفع تاني (طلب قديم منسي).
  bool get _pending => _status == 'pending' && _sentAt != null && DateTime.now().difference(_sentAt!).inDays < 14;
  bool get _rejected => _status == 'rejected';
  bool get _approvedNow => _status == 'approved';

  @override
  void initState() {
    super.initState();
    _loadRequest();
  }

  Future<void> _loadRequest() async {
    try {
      final r = await sb
          .from('subscription_payments')
          .select('id, amount, method, status, created_at, proof_url')
          .eq('clinic_id', _cid)
          .order('created_at', ascending: false)
          .limit(1);
      final list = List<dynamic>.from(r as List);
      if (!mounted) return;
      setState(() {
        req = list.isEmpty ? null : Map<String, dynamic>.from(list.first as Map);
        loadingReq = false;
      });
    } catch (_) {
      if (mounted) setState(() => loadingReq = false);
    }
  }

  // بنقرا clinic_subscription.paid_until بس. لو اتجدد من لوحة الإدارة، الشاشة بتفتح.
  Future<void> _recheck() async {
    if (checking) return;
    setState(() => checking = true);
    try {
      final s = await sb.from('clinic_subscription').select('paid_until').eq('clinic_id', _cid).maybeSingle();
      final until = s == null ? null : DateTime.tryParse(txt(s['paid_until']));
      if (!mounted) return;
      if (until != null && until.isAfter(DateTime.now())) {
        widget.onPaid();
        return;
      }
      _loadRequest();
      toast(context, L('الاشتراك لسه منتهي — بنستنى موافقة الإدارة على التحويل.', 'Still expired — waiting for the admin to approve the transfer.'));
    } catch (_) {
      if (mounted) toast(context, L('مقدرتش أتحقق دلوقتي — جرّب تاني.', "Couldn't check right now — try again."));
    } finally {
      if (mounted) setState(() => checking = false);
    }
  }

  Widget _box(Color c, IconData icon, String title, String line) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: c.withAlpha(20), borderRadius: BorderRadius.circular(16), border: Border.all(color: c.withAlpha(70))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: c, size: 22),
            const SizedBox(width: 8),
            Expanded(child: mat.Text(title, style: TextStyle(color: c, fontSize: 14.5, fontWeight: FontWeight.w900))),
          ]),
          const SizedBox(height: 6),
          mat.Text(line, style: TextStyle(color: kInk, fontSize: 12.5, height: 1.6)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final sent = _sentAt;
    final amount = req?['amount'];
    final sentLine = sent == null ? '' : DateFormat('d MMMM, h:mm a', loc).format(sent.toLocal());
    final amountLine = amount == null ? L('المبلغ: —', 'Amount: —') : L('المبلغ: ', 'Amount: ') + money(amount);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Panel(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.lock_clock_rounded, size: 56, color: kAmber),
                const SizedBox(height: 14),
                mat.Text(L('الاشتراك خلص', 'Subscription expired'), style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(height: 8),
                mat.Text(L('الاشتراك كان لحد ', 'It ran until ') + (gPaidUntil == null ? '' : gPaidUntil!.toIso8601String().split('T').first), style: TextStyle(color: kMuted, fontSize: 13.5), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                mat.Text(subPriceLine(widget.clinic), style: TextStyle(color: kInk, fontSize: 13.5, fontWeight: FontWeight.w700), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                if (_pending)
                  _box(
                    const Color(0xFF16A34A),
                    Icons.mark_email_read_rounded,
                    L('طلبك وصل ✅ مستني موافقة الإدارة', 'Your request arrived ✅ waiting for approval'),
                    amountLine + '\n' + L('اتبعت: ', 'Sent: ') + sentLine + '\n' + L('مش محتاج ترفع صورة تانية — الشاشة هتفتح لوحدها أول ما يتقبل.', "You don't need to upload again — this screen opens by itself once it is approved."),
                  )
                else if (_rejected)
                  _box(
                    const Color(0xFFDC2626),
                    Icons.error_outline_rounded,
                    L('الطلب اللي بعته اترفض', 'Your request was rejected'),
                    L('ارفع صورة تحويل تانية عشان نراجعها من جديد.', 'Upload another transfer photo so we can review it again.'),
                  )
                else if (_approvedNow)
                  _box(
                    const Color(0xFF16A34A),
                    Icons.verified_rounded,
                    L('تمت الموافقة ✅', 'Approved ✅'),
                    L('بنفتح الشاشة دلوقتي…', 'Opening the screen now…'),
                  )
                else
                  mat.Text(L('ارفع صورة التحويل، وبعد موافقة الإدارة بيرجع الشغل على طول.', 'Upload the transfer photo; the work unlocks as soon as it is approved.'),
                      style: TextStyle(color: kMuted, fontSize: 13), textAlign: TextAlign.center),
                const SizedBox(height: 16),
                if (!_pending && !_approvedNow)
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => openRenewalSheet(context, widget.clinic, onChanged: () {
                        _loadRequest();
                        widget.onPaid();
                      }),
                      icon: const Icon(Icons.upload_file_rounded),
                      label: mat.Text(L('ارفع صورة التحويل', 'Upload the transfer photo')),
                    ),
                  ),
                if (!_pending && !_approvedNow) const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: checking ? null : _recheck,
                    icon: checking
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: mat.Text(L('تحقق من الحالة', 'Check status')),
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SubscriptionPricingPage(clinic: widget.clinic))),
                  child: mat.Text(L('تفاصيل الاشتراك وطلباتي', 'Subscription details and my requests'), style: const TextStyle(fontSize: 12.5)),
                ),
                const SizedBox(height: 10),
                TextButton(onPressed: () => sb.auth.signOut(), child: mat.Text(L('خروج', 'Sign out'), style: TextStyle(color: kMuted))),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// =================== Subscription renewal: transfer screenshot + owner approval ===================
// هل السيرفر بتاع العيادة بيرد دلوقتي؟ بنسأل عشان منقولش «النت» إلا لو فعلاً مفيش اتصال.
Future<bool> clinicServerReachable() async {
  try {
    await sb.from('clinics').select('id').limit(1);
    return true;
  } catch (_) {
    return false;
  }
}

String shortErr(Object e) {
  final s = e.toString().split('\n').first.trim();
  return s.length > 180 ? s.substring(0, 180) + '…' : s;
}

// رسالة فشل صادقة: السبب الحقيقي بدل «النت».
Future<String> renewalFailText(Object e, String step) async {
  final s = e.toString();
  final low = s.toLowerCase();
  final looksNetwork = low.contains('failed host lookup') ||
      low.contains('socketexception') ||
      low.contains('clientexception') ||
      low.contains('connection refused') ||
      low.contains('connection closed') ||
      low.contains('connection reset') ||
      low.contains('timed out') ||
      low.contains('timeout') ||
      low.contains('network is unreachable') ||
      low.contains('xmlhttprequest error') ||
      low.contains('failed to fetch');
  if (looksNetwork) {
    final online = await clinicServerReachable();
    if (online) {
      return L('السيرفر استقبل الطلب وقطع الاتصال في نص ', 'The server dropped the connection during ') +
          step +
          L('. جرّب تاني.', '. Try again.');
    }
    return L('مفيش اتصال بالسيرفر دلوقتي (', 'No connection to the server right now (') +
        step +
        L('). الصورة محفوظة هنا، جرّب تاني لما النت يرجع.', '). The photo is kept here; try again once the network is back.');
  }
  if (s.contains('413') || low.contains('too large')) {
    return L('السيرفر رفض الصورة لأن حجمها كبير. اختار صورة أصغر.', 'The server rejected the photo as too large. Pick a smaller one.');
  }
  if (s.contains('403') ||
      s.contains('401') ||
      low.contains('row-level security') ||
      low.contains('policy') ||
      low.contains('unauthorized') ||
      low.contains('jwt')) {
    return L('السيرفر رفض العملية (', 'The server refused it (') +
        step +
        L(') بسبب الصلاحيات. اطلب من الإدارة تتأكد من صلاحية حسابك للرفع.', ') on permissions. Ask the admin to check your upload permission.');
  }
  return L('السيرفر رفض العملية (', 'The server refused it (') + step + L('): ', '): ') + shortErr(e);
}

Future<void> openRenewalSheet(BuildContext context, Map clinic, {VoidCallback? onChanged}) async {
  final cid = txt(clinic['id']);
  Map? row;
  try {
    row = await sb.from('clinics').select('wallet_number, wallet_name, subscription_price, subscription_months').eq('id', cid).maybeSingle();
  } catch (_) {}
  if (!context.mounted) return;
  final wallet = txt(row?['wallet_number']);
  final walletName = txt(row?['wallet_name']);
  final price = amt(row?['subscription_price']);
  final months = int.tryParse(txt(row?['subscription_months'])) ?? 1;

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: kCard,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (cx) {
      bool busy = false;
      String method = 'vodafone_cash';
      Uint8List? proof;
      String proofPath = '';
      String? failText;
      // رقم المحوّل: بيتحفظ ويتملّى لوحده المرة الجاية (نفس الرقم في العادة).
      final senderCtl = TextEditingController(text: lsGet('renew_sender_v1') ?? '');
      return StatefulBuilder(builder: (cx, setS) {
        Future<void> send() async {
          setS(() {
            busy = true;
            failText = null;
          });
          // ١) الصورة: بنختارها مرة، وبنسبها محفوظة لو الرفع فشل عشان «جرّب تاني» ميرجعش يختارها.
          if (proof == null) {
            final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 80);
            if (x == null) {
              setS(() => busy = false);
              return;
            }
            final bytes = await x.readAsBytes();
            if (bytes.length > 5 * 1024 * 1024) {
              setS(() {
                busy = false;
                failText = L('الصورة أكبر من ٥ ميجا — اختار صورة أصغر.', 'The photo is over 5 MB — pick a smaller one.');
              });
              return;
            }
            proof = bytes;
            proofPath = cid + '/' + DateTime.now().millisecondsSinceEpoch.toString() + '.jpg';
          }
          // ٢) الرفع على bucket مشروع العيادة نفسه (private + صلاحيات الدكتور).
          try {
            await sb.storage.from('subscription-proofs').uploadBinary(proofPath, proof!,
                fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'));
          } catch (e) {
            final msg = await renewalFailText(e, L('رفع الصورة', 'photo upload'));
            setS(() {
              busy = false;
              failText = msg;
            });
            return;
          }
          // ٣) تسجيل الطلب في subscription_payments.
          try {
            final sender = _latinDigits(senderCtl.text.trim()).replaceAll(RegExp(r'[^0-9]'), '');
            if (sender.isNotEmpty) lsSet('renew_sender_v1', sender);
            await sb.from('subscription_payments').insert({
              'clinic_id': cid,
              'amount': price > 0 ? price : null,
              'method': method,
              'proof_url': proofPath,
              'sender_ref': sender.isEmpty ? null : sender,
              'status': 'pending',
            });
          } catch (e) {
            final msg = await renewalFailText(e, L('تسجيل الطلب', 'saving the request'));
            setS(() {
              busy = false;
              failText = L('الصورة اترفعت بس الطلب مسجلش. ', 'The photo uploaded but the request did not save. ') + msg;
            });
            return;
          }
          if (cx.mounted) Navigator.pop(cx);
          toast(context, L('وصل طلب التجديد ✅ هنراجعه ونفعّله', 'Renewal request sent ✅'));
          onChanged?.call();
        }

        return Padding(
          padding: EdgeInsets.only(left: 20, right: 20, top: 18, bottom: 20 + MediaQuery.of(cx).viewInsets.bottom),
          // Scrollable: رسالة الفشل بتزوّد ارتفاع الشيت، وعلى الموبايل الصغير لازم يفضل مقروء.
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Icon(Icons.workspace_premium_rounded, color: kAmber),
              const SizedBox(width: 8),
              Expanded(child: mat.Text(L('تجديد الاشتراك', 'Renew the subscription'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: kInk))),
              IconButton(onPressed: () => Navigator.pop(cx), icon: const Icon(Icons.close_rounded)),
            ]),
            const SizedBox(height: 8),
            Panel(child: Column(children: [
              Row(children: [
                Expanded(child: mat.Text(L('المحفظة', 'Wallet'), style: TextStyle(color: kMuted, fontSize: 13))),
                Expanded(child: mat.Text(wallet.isEmpty ? L('لسه مش متحدد', 'Not set yet') : wallet, style: TextStyle(color: kInk, fontWeight: FontWeight.w800))),
              ]),
              if (walletName.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(children: [
                  Expanded(child: mat.Text(L('الاسم', 'Name'), style: TextStyle(color: kMuted, fontSize: 13))),
                  Expanded(child: mat.Text(walletName, style: TextStyle(color: kInk, fontWeight: FontWeight.w700))),
                ]),
              ],
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: mat.Text(L('المبلغ', 'Amount'), style: TextStyle(color: kMuted, fontSize: 13))),
                Expanded(child: mat.Text(price > 0 ? money(price) : L('حسب الاتفاق', 'As agreed'), style: TextStyle(color: kInk, fontWeight: FontWeight.w800))),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: mat.Text(L('المدة', 'Duration'), style: TextStyle(color: kMuted, fontSize: 13))),
                Expanded(child: mat.Text('$months' + L(' شهر', ' month(s)'), style: TextStyle(color: kInk, fontWeight: FontWeight.w800))),
              ]),
            ])),
            const SizedBox(height: 12),
            mat.Text(L('حوّل المبلغ على الرقم ده فودافون كاش أو إنستاباي (نفس الرقم)، وبعدها ارفع صورة التحويل وهنفعّل الاشتراك بعد المراجعة.', 'Transfer the amount to this number by Vodafone Cash or InstaPay (same number), then upload the transfer photo and we activate it after review.'), style: TextStyle(color: kMuted, fontSize: 13, height: 1.5)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: OutlinedButton(
                onPressed: () => setS(() => method = 'vodafone_cash'),
                style: OutlinedButton.styleFrom(backgroundColor: method == 'vodafone_cash' ? kPrimary.withAlpha(24) : null, side: BorderSide(color: method == 'vodafone_cash' ? kPrimary : kLine)),
                child: mat.Text(L('فودافون كاش', 'Vodafone Cash'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: method == 'vodafone_cash' ? kPrimary : kMuted)),
              )),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(
                onPressed: () => setS(() => method = 'instapay'),
                style: OutlinedButton.styleFrom(backgroundColor: method == 'instapay' ? kPrimary.withAlpha(24) : null, side: BorderSide(color: method == 'instapay' ? kPrimary : kLine)),
                child: mat.Text(L('إنستاباي', 'InstaPay'), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: method == 'instapay' ? kPrimary : kMuted)),
              )),
            ]),
            const SizedBox(height: 12),
            TextField(
              controller: senderCtl,
              keyboardType: TextInputType.phone,
              maxLength: 11,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩]'))],
              decoration: deco('الرقم اللي حوّلت منه', Icons.account_balance_wallet_outlined).copyWith(counterText: ''),
            ),
            if (failText != null) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFB91C1C), size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: mat.Text(failText!, style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12.5, height: 1.45))),
                ]),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: busy ? null : send,
              icon: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.upload_file_rounded),
              label: mat.Text(proof == null ? L('ارفع صورة التحويل', 'Upload the transfer photo') : L('جرّب تاني', 'Try again')),
            ),
            ]),
          ),
        );
      });
    },
  );
}

// صفحة الاشتراك: السعر والمدة والمحفظة وطلبات التجديد. بيشوفها الدكتور والسكرتيرة.
class SubscriptionPricingPage extends StatefulWidget {
  final Map clinic;
  const SubscriptionPricingPage({super.key, required this.clinic});
  @override
  State<SubscriptionPricingPage> createState() => _SubscriptionPricingPageState();
}

class _SubscriptionPricingPageState extends State<SubscriptionPricingPage> {
  late Future<List<dynamic>> f;
  String get cid => txt(widget.clinic['id']);

  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async {
    try {
      return List<dynamic>.from(await sb
          .from('subscription_payments')
          .select('id, amount, method, status, created_at')
          .eq('clinic_id', cid)
          .order('created_at', ascending: false));
    } catch (_) {
      return [];
    }
  }

  void refresh() {
    if (mounted) setState(() => f = load());
  }

  Color statusColor(String s) =>
      s == 'approved' ? const Color(0xFF16A34A) : (s == 'rejected' ? const Color(0xFFDC2626) : kAmber);
  String statusLabel(String s) => s == 'approved'
      ? L('مقبول', 'Approved')
      : (s == 'rejected' ? L('مرفوض', 'Rejected') : L('مستني المراجعة', 'Pending review'));

  @override
  Widget build(BuildContext context) {
    final price = amt(widget.clinic['subscription_price']);
    final months = int.tryParse(txt(widget.clinic['subscription_months'])) ?? 1;
    final wallet = txt(widget.clinic['wallet_number']);
    final active = gPaidUntil != null && gPaidUntil!.isAfter(DateTime.now());
    return Scaffold(
      appBar: AppBar(
        title: Text(L('الاشتراك والتجديد', 'Subscription and renewal'), style: const TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(active ? Icons.verified_rounded : Icons.lock_clock_rounded, color: active ? const Color(0xFF16A34A) : kAmber),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                active
                    ? L('الاشتراك شغال لحد ' + fmtDay(gPaidUntil!), 'Active until ' + fmtDay(gPaidUntil!))
                    : L('الاشتراك مش شغال', 'The subscription is not active'),
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk),
              ),
            ),
          ]),
          if (active && gDaysLeft > 0 && gDaysLeft <= 14) ...[
            const SizedBox(height: 6),
            Text(subDaysLeftTxt(gDaysLeft), style: const TextStyle(color: kAmber, fontSize: 12.5, fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: Text(L('السعر', 'Price'), style: TextStyle(color: kMuted, fontSize: 13))),
            Expanded(child: Text(price > 0 ? money(price) : L('لسه مش متحدد', 'Not set yet'),
                style: TextStyle(color: kInk, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: Text(L('المدة', 'Duration'), style: TextStyle(color: kMuted, fontSize: 13))),
            Expanded(child: Text('$months' + L(' شهر', ' month(s)'), style: TextStyle(color: kInk, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: Text(L('المحفظة', 'Wallet'), style: TextStyle(color: kMuted, fontSize: 13))),
            Expanded(child: Text(wallet.isEmpty ? L('لسه مش متحدد', 'Not set yet') : wallet,
                style: TextStyle(color: kInk, fontWeight: FontWeight.w700))),
          ]),
        ])),
        const SizedBox(height: 12),
        if (price <= 0 || wallet.isEmpty)
          Panel(child: Text(
            L('صاحب العيادة لسه محددش السعر أو رقم المحفظة، فالاشتراك مفتوح ومفيش قفل.',
                'The clinic owner has not set a price or wallet number yet, so nothing is locked.'),
            style: TextStyle(color: kMuted, fontSize: 13, height: 1.5),
          ))
        else
          FilledButton.icon(
            onPressed: () => openRenewalSheet(context, widget.clinic, onChanged: () {
              refresh();
              setState(() {});
            }),
            icon: const Icon(Icons.upload_file_rounded),
            label: Text(L('جددت — حوّلت المبلغ وبرفع الصورة', 'Renewed — I transferred and will upload the photo')),
          ),
        const SizedBox(height: 18),
        Text(L('طلباتي', 'My requests'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk)),
        const SizedBox(height: 8),
        FutureBuilder<List<dynamic>>(
          future: f,
          builder: (c, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
            }
            final rows = snap.data ?? const [];
            if (rows.isEmpty) {
              return Panel(child: Text(L('مفيش طلبات تجديد لسه.', 'No renewal requests yet.'), style: TextStyle(color: kMuted, fontSize: 13)));
            }
            return Column(children: [
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(txt(r['created_at']).isEmpty ? '' : fmtDay(r['created_at']),
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: kInk)),
                        const SizedBox(height: 2),
                        Text(amt(r['amount']) > 0 ? money(amt(r['amount'])) : L('مبلغ حسب الاتفاق', 'Amount as agreed'),
                            style: TextStyle(color: kMuted, fontSize: 12.5)),
                      ]),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: statusColor(txt(r['status'])).withAlpha(28), borderRadius: BorderRadius.circular(8)),
                      child: Text(statusLabel(txt(r['status'])),
                          style: TextStyle(color: statusColor(txt(r['status'])), fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                  ])),
                ),
            ]);
          },
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RenewalRequestsPage(clinic: widget.clinic))),
          child: Text(L('صفحة طلبات التجديد وصور التحويل', 'Renewal requests and transfer photos'), style: const TextStyle(fontSize: 12.5)),
        ),
          ]),
        ),
      ),
    );
  }
}

class RenewalRequestsPage extends StatefulWidget {
  final Map clinic;
  const RenewalRequestsPage({super.key, required this.clinic});
  @override
  State<RenewalRequestsPage> createState() => _RenewalRequestsPageState();
}

class _RenewalRequestsPageState extends State<RenewalRequestsPage> {
  late Future<List<dynamic>> f;
  String get cid => txt(widget.clinic['id']);
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async => List<dynamic>.from(
      await sb.from('subscription_payments').select().eq('clinic_id', cid).order('created_at', ascending: false));

  Color statusColor(String s) => s == 'approved' ? const Color(0xFF16A34A) : (s == 'rejected' ? const Color(0xFFDC2626) : kAmber);
  String statusLabel(String s) => s == 'approved' ? L('مقبول', 'Approved') : (s == 'rejected' ? L('مرفوض', 'Rejected') : L('مستني المراجعة', 'Pending'));

  Future<void> review(Map row, bool approve) async {
    final id = txt(row['id']);
    try {
      if (approve) {
        final r = await sb.rpc('approve_subscription_payment_months', params: {'p_payment': id});
        final until = DateTime.tryParse(txt(r));
        if (until != null) gPaidUntil = until;
        if (mounted) {
          toast(context, L('اتقبل ✅ الاشتراك شغال لحد ' + (txt(r).isEmpty ? '' : txt(r)), 'Approved ✅ active until ' + txt(r)));
        }
      } else {
        await sb.rpc('reject_subscription_payment', params: {'p_payment': id});
        if (mounted) toast(context, L('اترفض', 'Rejected'));
      }
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    }
    if (mounted) setState(() => f = load());
  }

  Future<void> openProof(Map row) async {
    final path = txt(row['proof_url']);
    if (path.isEmpty) return;
    String url = '';
    try {
      url = await sb.storage.from('subscription-proofs').createSignedUrl(path, 3600);
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أفتح الصورة: ', "Couldn't open the photo: ") + e.toString());
      return;
    }
    if (!mounted) return;
    final pending = txt(row['status']) == 'pending' && gIsPlatformAdmin;
    await showDialog(
      context: context,
      builder: (dx) => Dialog(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: InteractiveViewer(child: Image.network(url, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Padding(padding: EdgeInsets.all(24), child: Icon(Icons.broken_image_rounded))))),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              if (pending) ...[
                Expanded(child: OutlinedButton(onPressed: () { Navigator.pop(dx); review(row, false); }, child: mat.Text(L('رفض', 'Reject'), style: const TextStyle(color: Color(0xFFDC2626))))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(onPressed: () { Navigator.pop(dx); review(row, true); }, child: mat.Text(L('تأكيد', 'Confirm')))),
              ] else ...[
                if (txt(row['status']) == 'pending')
                  Expanded(child: mat.Text(L('مستني موافقة مالك المنصة', 'Waiting for the platform owner'), style: TextStyle(color: kMuted, fontSize: 12.5))),
                Expanded(child: TextButton(onPressed: () => Navigator.pop(dx), child: mat.Text(L('إغلاق', 'Close'), style: TextStyle(color: kMuted)))),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(L('طلبات التجديد', 'Renewal requests'), style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
        body: FutureBuilder<List<dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, L('الشاشة مش جاهزة. شغّل ملف SQL بتاع النسخة دي الأول.', "Not ready. Run this version's SQL file first."));
            final rows = s.data!;
            if (rows.isEmpty) return Empty(Icons.receipt_long_outlined, L('مفيش طلبات تجديد لسه', 'No renewal requests yet'));
            return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 100), children: [
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    onTap: () => openProof(r),
                    child: Row(children: [
                      Icon(Icons.receipt_long_rounded, color: statusColor(txt(r['status']))),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          mat.Text((amt(r['amount']) > 0 ? money(r['amount']) : L('مبلغ غير محدد', 'Amount not set')) + '  •  ' + (txt(r['method']) == 'instapay' ? L('إنستاباي', 'InstaPay') : L('فودافون كاش', 'Vodafone Cash')) + '  •  ' + txt(r['created_at']).split('T').first, style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                          const SizedBox(height: 3),
                          mat.Text(statusLabel(txt(r['status'])), style: TextStyle(color: statusColor(txt(r['status'])), fontSize: 12.5, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                      Icon(Icons.chevron_left_rounded, color: kMuted),
                    ]),
                  ),
                ),
            ]);
          },
        ),
      );
}

class DoctorShell extends StatefulWidget {
  final Map clinic;
  const DoctorShell({super.key, required this.clinic});
  @override
  State<DoctorShell> createState() => _DoctorShellState();
}

class _DoctorShellState extends State<DoctorShell> {
  String cur = 'today';
  bool open = false;
  // تاريخ بسيط عشان زرار الرجوع يرجع للشاشة اللي جيت منها.
  final List<String> hist = <String>['today'];

  @override
  void initState() {
    super.initState();
    refreshSubscription();
  }

  // The banner must always show what is actually stored, not a value cached at login.
  Future<void> refreshSubscription() async {
    try {
      final s = await sb.from('clinic_subscription').select('paid_until').eq('clinic_id', widget.clinic['id']).maybeSingle();
      if (!mounted) return;
      setState(() => gPaidUntil = s == null ? null : DateTime.tryParse(txt(s['paid_until'])));
    } catch (_) {}
  }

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
      case 'procs':
        return ProceduresPage(clinic: widget.clinic);
      case 'audit':
        return AuditPage(clinicId: cid);
      case 'stock':
        return StockPage(clinicId: cid);
      case 'teeth':
        return PatientPickerPage(clinicId: cid, title: L('خريطة الأسنان وخطط العلاج', 'Tooth chart & plans'));
      case 'days':
        return DayLogPage(clinicId: cid);
      default:
        final it = kSideItems.firstWhere((x) => x.id == id);
        return SoonPage(item: it);
    }
  }

  void pick(String id) => setState(() {
        if (id != cur) {
          hist.add(id);
          if (hist.length > 30) hist.removeAt(0);
        }
        cur = id;
        open = false;
      });

  void goBack() => setState(() {
        if (hist.isNotEmpty && hist.last == cur) hist.removeLast();
        if (hist.isEmpty) hist.add('today');
        cur = hist.last;
        open = false;
      });

  Widget sidebar(TextDirection textDir, {required bool overlay}) => Directionality(
        textDirection: textDir,
        child: Material(
          color: kSurface,
          elevation: overlay ? 16 : 0,
          child: Container(
            width: 270,
            decoration: const BoxDecoration(border: Border(right: BorderSide(color: kLine))),
            child: SafeArea(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(children: [
                    const ClipOval(child: ClinicLogo(size: 44)),
                    const SizedBox(width: 10),
                    Expanded(child: mat.Text(txt(widget.clinic['name']).isEmpty ? L('العيادة', 'Clinic') : txt(widget.clinic['name']), maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk))),
                    if (overlay) IconButton(onPressed: () => setState(() => open = false), icon: const Icon(Icons.close_rounded)),
                  ]),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10), children: [
                    if ((gPaidUntil != null && gDaysLeft <= 5) || (gOnTrial && gTrialLeft <= 3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFFDBA74))),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              const Icon(Icons.workspace_premium_rounded, size: 18, color: kAmber),
                              const SizedBox(width: 8),
                              Expanded(child: mat.Text(gSubWarnLine, style: const TextStyle(fontSize: 12, color: kAmber, fontWeight: FontWeight.w700))),
                            ]),
                            const SizedBox(height: 6),
                            SizedBox(
                              width: double.infinity,
                              child: TextButton(
                                onPressed: () => openRenewalSheet(context, widget.clinic, onChanged: refreshSubscription),
                                style: TextButton.styleFrom(
                                  backgroundColor: kAmber,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  minimumSize: const Size(0, 30),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: mat.Text(L('ارفع صورة التحويل', 'Upload transfer'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white)),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    for (final it in kSideItems) ...[
                      // اللي للدكتور بس مبيظهرش للسكرتيرة أصلاً — مش بيتقفل بعد الدوس.
                      if (gStaffMode && it.doctorOnly) const SizedBox.shrink() else ...[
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
      final wide = c.maxWidth >= 900 && !gPhoneScreen;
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
      final isMainTab = navIds.contains(cur);
      final navIndex = isMainTab ? navIds.indexOf(cur) : 4;
      final shown = isMainTab
          ? content
          : Column(children: [
              ShellBackBar(onTap: goBack),
              Expanded(child: MediaQuery.removePadding(context: context, removeTop: true, child: content)),
            ]);
      return Scaffold(
        body: Stack(children: [
          Positioned.fill(child: shown),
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
            NavItem(Icons.dashboard_rounded, L('لوحة التحكم', 'Dashboard')),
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
          Expanded(child: mat.Text(title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: kInk))),
          ...actions,
        ]),
      ),
    );

// سهم رجوع للشاشات الفرعية اللي بتتفتح من القائمة الجانبية (مش التابات الرئيسية).
// بيرجع للشاشة اللي جيت منها، ولو مفيش بيرجع للوحة التحكم.
class ShellBackBar extends StatelessWidget {
  final VoidCallback onTap;
  const ShellBackBar({super.key, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
        child: Row(children: [
          Material(
            color: kPrimary.withAlpha(18),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(rtl ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded, size: 18, color: kPrimaryDark),
                  const SizedBox(width: 5),
                  mat.Text(L('رجوع', 'Back'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: kPrimaryDark)),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// صفحة بتتفتح كراوت من غير AppBar خاص بيها: الشريط ده بيضيف سهم رجوع بس.
class RouteScaffold extends StatelessWidget {
  final Widget child;
  const RouteScaffold({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          ShellBackBar(onTap: () => Navigator.maybePop(context)),
          Expanded(child: child),
        ]),
      );
}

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
  'procedures': ['قائمة الأسعار', 'Price list'],
  'ortho_cases': ['حالات التقويم', 'Ortho cases'],
  'ortho_visits': ['زيارات التقويم', 'Ortho visits'],
  'attachments': ['ملفات المرضى', 'Patient files'],
  'tooth_status': ['حالة الأسنان', 'Tooth status'],
  'treatment_plans': ['خطط العلاج', 'Treatment plans'],
  'plan_sessions': ['جلسات العلاج', 'Plan sessions'],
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
                          Expanded(child: mat.Text(tn == null ? txt(r['table_name']) : L(tn[0], tn[1]), style: TextStyle(fontWeight: FontWeight.w700, color: kInk))),
                          mat.Text(fmtFull(r['created_at']), style: TextStyle(color: kMuted, fontSize: 11.5)),
                        ]),
                        const SizedBox(height: 6),
                        mat.Text(L('بواسطة: ', 'By: ') + who, style: TextStyle(color: kMuted, fontSize: 12.5)),
                        if (detail(r).isNotEmpty) ...[const SizedBox(height: 4), mat.Text(detail(r), style: TextStyle(color: kInk, fontSize: 13.5, height: 1.5))],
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

// يفتح واتساب على رقم المريض برسالة فيها رقم الدخول + الباسورد + لينك العيادة.
void sendLoginWhatsApp(String clinicId, String name, String phone, String password) {
  final num = waPhone(phone);
  if (num.isEmpty) return;
  final msg = waLoginMsg(name, clinicId, withPassword: true, password: password);
  openUrl('https://wa.me/' + num + '?text=' + Uri.encodeComponent(msg));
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
                            mat.Text(txt(r['name']).isEmpty ? '-' : txt(r['name']), style: TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                            mat.Text(L('${r['items']} بند غير مدفوع', '${r['items']} unpaid item(s)'), style: TextStyle(color: kMuted, fontSize: 12.5)),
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
            Widget stat(String label, String value, Color col) => Expanded(child: Column(children: [mat.Text(value, style: TextStyle(color: col, fontWeight: FontWeight.w900, fontSize: 16)), const SizedBox(height: 2), mat.Text(label, textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 12))]));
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
              mat.Text(L('الدخل بيتحسب بنفس طريقة شاشة الحسابات: المدفوع من الكشوفات + مدفوعات السكرتارية + المدفوع من البنود.', 'Income uses the same rule as the Accounts screen: paid visits + secretary payments + paid procedures.'), style: TextStyle(color: kMuted, fontSize: 12, height: 1.5)),
            ]);
          },
        ),
      ),
    ]);
  }
}


// زرار موعد بشكل واحد في كل الشاشات: كبير ومريح للإصبع.
Widget apptBtn(IconData icon, String label, VoidCallback onTap, {bool danger = false}) => OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 46),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        foregroundColor: danger ? const Color(0xFFDC2626) : kPrimary,
        side: BorderSide(color: danger ? const Color(0xFFF3C4C4) : kLine),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
      onPressed: onTap,
    );

// أزرار الموعد الموحدة: تأجيل / إلغاء / اتصال / واتساب — بنفس الترتيب في كل مكان.
List<Widget> apptActionBar(BuildContext context, Map a, VoidCallback refresh) {
  final p = a['patients'];
  final phone = p is Map ? txt(p['phone']) : '';
  final name = p is Map ? txt(p['full_name']) : '';
  final arrived = txt(a['status']) == 'arrived';
  return [
    if (!gStaffMode && (txt(a['status']) == 'booked' || txt(a['status']) == 'confirmed' || txt(a['status']) == 'arrived'))
      FilledButton.icon(
        icon: const Icon(Icons.edit_note_rounded),
        // الزرار بيتسمى على نوع الموعد: كشف ولا متابعة.
        label: Text(txt(a['kind']) == 'followup' || txt(a['reason']).contains('متابعة')
            ? L('ابدأ المتابعة', 'Start follow-up')
            : L('ابدأ الكشف', 'Start visit')),
        onPressed: () async {
          final patient = a['patients'];
          if (patient is! Map) return;
          await Navigator.push(context, MaterialPageRoute(builder: (_) => AddVisit(
                clinicId: txt(a['clinic_id']),
                patientId: txt(patient['id']),
                patientName: txt(patient['full_name']),
                appointmentId: a['id'].toString(),
              )));
          refresh();
        },
      ),
    /* «وصل» للسكرتيرة: المريض جم وبيستنى الدكتور. قابلة للتراجع (رجوع). */
    if (gStaffMode)
      apptBtn(
        arrived ? Icons.undo_rounded : Icons.how_to_reg_rounded,
        arrived ? L('رجوع', 'Undo') : L('وصل', 'Arrived'),
        () async {
          final next = arrived ? 'booked' : 'arrived';
          String? problem;
          try {
            await sb.rpc('set_appointment_status', params: {'p_id': a['id'], 'p_status': next});
          } catch (e) {
            final m = e.toString();
            if (m.contains('not_allowed')) {
              problem = L('مش مسموح للحساب ده يسجل الوصول. كلّم صاحب العيادة يظبط صلاحية الحساب.',
                  'This account is not allowed to mark arrival. Ask the clinic owner to fix the account permissions.');
            } else if (m.contains('bad_status')) {
              problem = L('الحالة دي مش مدعومة في الداتابيز. كلّم صاحب العيادة يشغّل تحديث v56.',
                  'This status is not supported by the database. Ask the clinic owner to run update v56.');
            } else {
              problem = L('مقدرتش أسجل الوصول: ', 'Could not mark arrival: ') + m;
            }
          }
          if (problem != null && context.mounted) toast(context, problem);
          refresh();
        },
      ),
    if (gStaffMode) apptBtn(Icons.edit_calendar_rounded, L('تأجيل', 'Reschedule'), () async {
      await Navigator.push(context, MaterialPageRoute(builder: (ctx) => BookPage(
            clinicId: a['clinic_id'].toString(),
            doctorId: a['doctor_id'].toString(),
            rescheduleId: a['id'].toString(),
            asDoctor: true,
            onBooked: () => Navigator.pop(ctx),
          )));
      refresh();
    }),
    if (gStaffMode) apptBtn(Icons.event_busy_rounded, L('إلغاء', 'Cancel'), () async {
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
    }, danger: true),
    if (phone.isNotEmpty)
      apptBtn(Icons.call_rounded, L('اتصال', 'Call'), () => callPhone(phone)),
    if (phone.isNotEmpty)
      apptBtn(Icons.chat_rounded, L('واتساب', 'WhatsApp'), () {
        openUrl('https://wa.me/' + waPhone(phone) + '?text=' + Uri.encodeComponent(waApptMsg(name, a)));
      }),
  ];
}

List<Widget> doctorApptButtons(BuildContext context, Map a, VoidCallback refresh) => apptActionBar(context, a, refresh);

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
      if (gStaffMode)
        FilledButton.icon(
          icon: const Icon(Icons.payments_rounded),
          label: const Text('تحصيل دفعة'),
          onPressed: () async {
            await showPaymentSheet(
              context,
              clinicId: clinic['id'].toString(),
              patientId: a['patients'] is Map ? txt(a['patients']['id']) : null,
              patientName: a['patients'] is Map ? txt(a['patients']['full_name']) : '',
              appointmentId: a['id'].toString(),
            );
            reload();
          },
        ),
      if (gStaffMode) OutlinedButton.icon(
        icon: const Icon(Icons.person_off_outlined),
        label: const Text('لم يحضر'),
        onPressed: () async {
          await sb.from('appointments').update({'status': 'no_show'}).eq('id', a['id']);
          reload();
        },
      ),
      ...doctorApptButtons(context, a, reload),
    ]);
// «الجاي»: النهاردة / بكرة / بعد بكرة — نفس القسم في لوحة الدكتور ولوحة السكرتيرة.
class UpcomingCard extends StatefulWidget {
  final Map clinic;
  const UpcomingCard({super.key, required this.clinic});
  @override
  State<UpcomingCard> createState() => _UpcomingCardState();
}

class _UpcomingCardState extends State<UpcomingCard> {
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  DateTime d0(int plus) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + plus);
  }

  String iso(DateTime d) => d.toUtc().toIso8601String();

  Future<List<dynamic>> load() async {
    try {
      final r = await sb
          .from('appointments')
          .select('*, patients(id, full_name, phone)')
          .gte('starts_at', iso(d0(0)))
          .lt('starts_at', iso(d0(3)))
          .neq('status', 'cancelled')
          .order('starts_at');
      return attachAlerts(List<dynamic>.from(r));
    } catch (_) {
      return const <dynamic>[];
    }
  }

  void reload() => setState(() => f = load());

  @override
  Widget build(BuildContext context) => FutureBuilder<List<dynamic>>(
        future: f,
        builder: (c, s) {
          final rows = s.data ?? const <dynamic>[];
          final days = <int, List<dynamic>>{};
          for (final a in rows) {
            final d = dt(a['starts_at']).toLocal();
            final idx = DateTime(d.year, d.month, d.day).difference(d0(0)).inDays;
            if (idx >= 0 && idx < 3) days.putIfAbsent(idx, () => <dynamic>[]).add(a);
          }
          final labels = [L('النهاردة', 'Today'), L('بكرة', 'Tomorrow'), L('بعد بكرة', 'Day after')];
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionTitle(L('الجاي — ٣ أيام', 'Next 3 days')),
            for (int i = 0; i < 3; i++) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 8, top: 2),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(color: i == 0 ? kPrimary.withAlpha(24) : kSoft, borderRadius: BorderRadius.circular(10)),
                    child: mat.Text(labels[i] + '  •  ' + fmtDay(d0(i)),
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: i == 0 ? kPrimaryDark : kInk)),
                  ),
                  const SizedBox(width: 8),
                  mat.Text('${(days[i] ?? const []).length}',
                      style: TextStyle(color: kMuted, fontSize: 12.5, fontWeight: FontWeight.w700)),
                ]),
              ),
              if ((days[i] ?? const []).isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Panel(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: mat.Text(L('مفيش حجوزات', 'No bookings'), style: TextStyle(color: kMuted, fontSize: 12.5)),
                  ),
                )
              else
                for (final a in days[i]!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: (a['patients'] is Map)
                          ? () => openPatient(context, widget.clinic['id'].toString(), (a['patients'] as Map)['id'])
                          : null,
                      child: ApptTile(
                        a: a,
                        showPatient: true,
                        actions: a['status'] == 'booked'
                            ? Wrap(spacing: 8, runSpacing: 8, children: i == 0 ? [todayActions(context, widget.clinic, a, reload)] : apptActionBar(context, a, reload))
                            : null,
                      ),
                    ),
                  ),
            ],
          ]);
        },
      );
}

/* المريض اللي قاعد في الاستقبال بيطلع فوق قايمة النهاردة، والباقي بترتيب الوقت.
   "arrived" = السكرتيرة داست «وصل» — نفس الحالة اللي الدكتور بيقراها. */
List<dynamic> waitingFirst(List<dynamic> rows) {
  final list = List<dynamic>.from(rows);
  list.sort((x, y) {
    final ax = txt(x['status']) == 'arrived' ? 0 : 1;
    final ay = txt(y['status']) == 'arrived' ? 0 : 1;
    if (ax != ay) return ax - ay;
    return dt(x['starts_at']).compareTo(dt(y['starts_at']));
  });
  return list;
}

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
  return attachAlerts(waitingFirst(List<dynamic>.from(r)));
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
        // الملاحظة الخاصة للدكتور بس: السكرتيرة مش بتقراها أصلاً من الداتابيز.
        .select(gStaffMode
            ? '*, prescription_items(*), patients(id, full_name, phone)'
            : '*, prescription_items(*), visit_private_notes(note), patients(id, full_name, phone)')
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
                  Text(L('${list.length} زيارة', '${list.length} visits'), style: TextStyle(fontWeight: FontWeight.w800, color: kInk)),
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
                            Text(txt(v['patients']['full_name']), style: TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                            Icon(Icons.chevron_left_rounded, color: kMuted),
                          ]),
                        ),
                      ),
                    VisitCard(
                      v: v,
                      showPrivate: !gStaffMode,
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

class _AreaPainter extends CustomPainter {
  final List<double> v;
  _AreaPainter(this.v);
  @override
  void paint(Canvas canvas, Size size) {
    final mx = v.fold<double>(0, (a, b) => b > a ? b : a);
    final top = mx <= 0 ? 1.0 : mx * 1.15;
    final n = v.length;
    final pts = <Offset>[
      for (int i = 0; i < n; i++) Offset(n == 1 ? size.width / 2 : size.width * i / (n - 1), size.height - (v[i] / top) * (size.height - 6) - 3)
    ];
    final line = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (int i = 1; i < n; i++) {
      final cx = (pts[i - 1].dx + pts[i].dx) / 2;
      line.cubicTo(cx, pts[i - 1].dy, cx, pts[i].dy, pts[i].dx, pts[i].dy);
    }
    final area = Path.from(line)..lineTo(size.width, size.height)..lineTo(0, size.height)..close();
    canvas.drawPath(area, Paint()..shader = const LinearGradient(colors: [Color(0x446C5CE7), Color(0x006C5CE7)], begin: Alignment.topCenter, end: Alignment.bottomCenter).createShader(Offset.zero & size));
    canvas.drawPath(line, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round..color = const Color(0xFF8B7CF6));
    final dot = Paint()..color = kPrimary;
    for (final p in pts) {
      canvas.drawCircle(p, 3.5, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _AreaPainter o) => o.v != v;
}

class _DonutPainter extends CustomPainter {
  final List<double> v;
  final List<Color> c;
  _DonutPainter(this.v, this.c);
  @override
  void paint(Canvas canvas, Size size) {
    final tot = v.fold<double>(0, (a, b) => a + b);
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: size.shortestSide / 2 - 10);
    final p = Paint()..style = PaintingStyle.stroke..strokeWidth = 20;
    if (tot <= 0) {
      canvas.drawArc(rect, 0, 6.2832, false, p..color = kLine);
      return;
    }
    double a0 = -1.5708;
    for (int i = 0; i < v.length; i++) {
      final sw = v[i] / tot * 6.2832;
      canvas.drawArc(rect, a0, sw > 0.04 ? sw - 0.03 : sw, false, p..color = c[i % c.length]);
      a0 += sw;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter o) => true;
}

class _DoctorTodayState extends State<DoctorToday> {

  /* التحديث التلقائي - الشاشة بتعيد تحميل نفسها لوحدها:
     أول ما ترجع للتركيز (تبويب أو نافذة تانية وترجع)، وكل ١٥ ثانية.
     الهدف: أي حاجة السكرتيرة بتسجّلها تظهر عند الدكتور، وأي حاجة الدكتور
     بيسجّلها تظهر عند السكرتيرة، من غير ما حد يدوس ريفريش. */
  Timer? _auto;
  AppLifecycleListener? _life;

  void _autoStart() {
    _auto?.cancel();
    _auto = Timer.periodic(const Duration(seconds: 30), (_) {
      if (autoAllowed('today')) _autoReload();
    });
    _life?.dispose();
    _life = AppLifecycleListener(onResume: _autoReload);
  }

  void _autoReload() {
    if (!mounted) return;
    setState(() {
      f = load();
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
    _life?.dispose();
    super.dispose();
  }

  late Future<Map<String, dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
    _autoStart();
  }

  Future<Map<String, dynamic>> load() async {
    final n = DateTime.now();
    final appts = await loadTodayAppts();
    final cid = widget.clinic['id'].toString();
    final pats = await sb.from('patients').select('id');
    final monthStart = DateTime(n.year, n.month, 1);
    final vis = await sb.from('visits').select('id').gte('visit_date', monthStart.toUtc().toIso8601String());
    // last 7 days money + last 30 days services
    final w0 = DateTime(n.year, n.month, n.day - 6).toUtc().toIso8601String();
    final s0 = DateTime(n.year, n.month, n.day - 29).toUtc().toIso8601String();
    List<dynamic> wv = [], wp = [], wc = [];
    try {
      wv = List<dynamic>.from(await sb.from('visits').select('visit_date, appointment_id, fee, paid, paid_amount').eq('clinic_id', cid).gte('visit_date', s0));
      wp = List<dynamic>.from(await sb.from('payments').select('created_at, amount, voided, appointment_id').eq('clinic_id', cid).gte('created_at', s0));
      wc = List<dynamic>.from(await sb.from('patient_charges').select('created_at, title, amount, paid_amount').eq('clinic_id', cid).gte('created_at', s0));
    } catch (_) {}
    final payAppts = {for (final p in wp) if (p['voided'] != true && p['appointment_id'] != null) txt(p['appointment_id'])};
    final days = List<double>.filled(7, 0);
    final start = DateTime(n.year, n.month, n.day - 6);
    void add(dynamic ts, double a) {
      if (ts == null) return;
      final d = dt(ts).toLocal();
      final idx = DateTime(d.year, d.month, d.day).difference(start).inDays;
      if (idx >= 0 && idx < 7) days[idx] += a;
    }
    final svc = <String, double>{};
    double visFees = 0;
    for (final v in wv) {
      if (!payAppts.contains(txt(v['appointment_id']))) add(v['visit_date'], vPaid(v));
      visFees += amt(v['fee']);
    }
    for (final p in wp) {
      if (p['voided'] != true) add(p['created_at'], amt(p['amount']));
    }
    for (final c in wc) {
      add(c['created_at'], amt(c['paid_amount']));
      final t = txt(c['title']).split(' - ').first.trim();
      if (t.isNotEmpty) svc[t] = (svc[t] ?? 0) + amt(c['amount']);
    }
    if (visFees > 0) svc['كشف'] = (svc['كشف'] ?? 0) + visFees;
    final top = svc.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return {
      'appts': appts,
      'patients': (pats as List).length,
      'monthVisits': (vis as List).length,
      'days': days,
      'collected': days.last,
      'services': top.take(4).toList(),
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
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(14)),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: kMuted, fontSize: 12.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: kInk))),
              ]),
            ),
          ]),
        ),
      );

  Widget pair(Widget a, Widget b) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [a, const SizedBox(width: 10), b])),
      );

  Widget revenueCard(List<double> days, VoidCallback onTap) {
    // الرقم = إيراد النهاردة بس (آخر خانة)، والرسم تحت فضل اتجاه ٧ أيام.
    final total = days.isEmpty ? 0.0 : days.last;
    final n = DateTime.now();
    final labels = [for (int i = 0; i < 7; i++) DateFormat('d/M', loc).format(DateTime(n.year, n.month, n.day - 6 + i))];
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(L('الإيراد', 'Revenue'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: kPrimary.withAlpha(24), borderRadius: BorderRadius.circular(10)),
            child: Text(L('النهاردة', 'Today'), style: const TextStyle(color: kPrimary, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 8),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(money(total), style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: kInk)),
          const SizedBox(width: 6),
          Padding(padding: const EdgeInsets.only(bottom: 5), child: Text(L('جنيه', 'EGP'), style: TextStyle(color: kMuted, fontSize: 13))),
        ]),
        const SizedBox(height: 14),
        SizedBox(height: 120, width: double.infinity, child: Directionality(textDirection: TextDirection.ltr, child: CustomPaint(painter: _AreaPainter(days)))),
        const SizedBox(height: 8),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (final l in labels) Text(l, style: TextStyle(color: kMuted, fontSize: 11))]),
        ),
      ]),
    );
  }

  Widget servicesCard(List<MapEntry<String, double>> top, VoidCallback onTap) {
    const cols = [Color(0xFF8B7CF6), Color(0xFF93C5FD), Color(0xFFF5C98B), Color(0xFF86D9B5)];
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(L('أكتر الخدمات', 'Top services'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk))),
          Text(L('آخر 30 يوم', 'Last 30 days'), style: TextStyle(color: kMuted, fontSize: 12)),
        ]),
        const SizedBox(height: 12),
        Center(
          child: SizedBox(
            width: 150,
            height: 150,
            child: Stack(alignment: Alignment.center, children: [
              CustomPaint(size: const Size(150, 150), painter: _DonutPainter([for (final e in top) e.value], cols)),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text(top.length.toString(), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: kInk)),
                Text(L('خدمات', 'services'), style: TextStyle(color: kMuted, fontSize: 12)),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        if (top.isEmpty) Center(child: Text(L('لسه مفيش بيانات', 'No data yet'), style: TextStyle(color: kMuted, fontSize: 13))),
        Wrap(spacing: 14, runSpacing: 6, children: [
          for (int i = 0; i < top.length; i++)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 9, height: 9, decoration: BoxDecoration(color: cols[i], shape: BoxShape.circle)),
              const SizedBox(width: 6),
              ConstrainedBox(constraints: const BoxConstraints(maxWidth: 140), child: Text(top[i].key, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: kMuted))),
            ]),
        ]),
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
            final waiting = live.where((a) => a['status'] == 'arrived').length;
            final clinicId = widget.clinic['id'].toString();
            final days = List<double>.from(s.data!['days'] as List);
            final top = List<MapEntry<String, double>>.from(s.data!['services'] as List);
            final wide = MediaQuery.of(context).size.width >= 900 && !gPhoneScreen;
            final rev = revenueCard(days, () => go(RevenuePage(clinicId: clinicId)));
            final svc = servicesCard(top, () => go(ServicesPage(clinicId: clinicId)));
            return RefreshIndicator(
              onRefresh: () async => reload(),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
                mat.Text(L('لوحة التحكم  •  Dashboard', 'Dashboard'), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: kInk)),
                mat.Text(L('أهلاً يا دكتور 👋  ', 'Hello, Doctor 👋  ') + DateFormat('EEEE d MMMM', loc).format(DateTime.now()), style: TextStyle(color: kMuted, fontSize: 13.5)),
                const SizedBox(height: 14),
                pair(
                  tile(L('حجوزات النهاردة', 'Appointments today'), live.length.toString(), Icons.event_available_rounded, const Color(0xFF3B82F6),
                      () => go(TodayApptsPage(clinic: widget.clinic, title: 'حجوزات النهاردة'))),
                  tile(L('انتظار عند الدكتور', 'Waiting for the doctor'), waiting.toString(), Icons.hourglass_bottom_rounded, const Color(0xFFD97706),
                      () => go(TodayApptsPage(clinic: widget.clinic, title: 'منتظر الكشف', status: 'booked'))),
                ),
                pair(
                  tile(L('كل المرضى', 'Total patients'), s.data!['patients'].toString(), Icons.groups_rounded, kPrimary,
                      () => go(Scaffold(body: PatientsTab(clinicId: clinicId)))),
                  tile(L('تحصيل النهاردة', 'Collected today'), money(s.data!['collected']), Icons.account_balance_wallet_rounded, const Color(0xFF16A34A),
                      () => go(TodayCollectionsPage(clinicId: clinicId))),
                ),
                if (wide)
                  IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Expanded(flex: 3, child: rev), const SizedBox(width: 12), Expanded(flex: 2, child: svc)]))
                else ...[rev, const SizedBox(height: 12), svc],
                const SizedBox(height: 10),
                pair(
                  tile(L('زيارات الشهر', 'Visits this month'), s.data!['monthVisits'].toString(), Icons.medical_services_outlined, kPrimary,
                      () => go(MonthVisitsPage(clinic: widget.clinic, title: 'زيارات الشهر', mode: 'all'))),
                  tile(L('متابعات', 'Follow-ups'), L('عرض', 'View'), Icons.update_rounded, kCoral, () => go(const FollowUps())),
                ),
                InstallmentsCard(clinicId: clinicId),
                UpcomingCard(clinic: widget.clinic),
              ]),
            );
          },
        )),
        ]),
      );
}


class DoctorAppointments extends StatefulWidget {
  final Map? clinic;
  const DoctorAppointments({super.key, this.clinic});
  @override
  State<DoctorAppointments> createState() => _DoctorAppointmentsState();
}

class _DoctorAppointmentsState extends State<DoctorAppointments> {

  /* التحديث التلقائي - الشاشة بتعيد تحميل نفسها لوحدها:
     أول ما ترجع للتركيز (تبويب أو نافذة تانية وترجع)، وكل ١٥ ثانية.
     الهدف: أي حاجة السكرتيرة بتسجّلها تظهر عند الدكتور، وأي حاجة الدكتور
     بيسجّلها تظهر عند السكرتيرة، من غير ما حد يدوس ريفريش. */
  Timer? _auto;
  AppLifecycleListener? _life;

  void _autoStart() {
    _auto?.cancel();
    _auto = Timer.periodic(const Duration(seconds: 30), (_) {
      if (autoAllowed('appts')) _autoReload();
    });
    _life?.dispose();
    _life = AppLifecycleListener(onResume: _autoReload);
  }

  void _autoReload() {
    if (!mounted) return;
    setState(() {
      f = load();
    });
  }

  @override
  void dispose() {
    _auto?.cancel();
    _life?.dispose();
    super.dispose();
  }

  // mode: all (all upcoming), today, tomorrow, d3 (exactly 3 days from today), week (next 7 days), pick (a chosen day), past
  String mode = 'all';
  DateTime? picked;
  final search = TextEditingController();
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
    _autoStart();
  }

  DateTime day0(int plus) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + plus);
  }

  Future<List<dynamic>> load() async => attachAlerts(await loadRaw());

  Future<List<dynamic>> loadRaw() async {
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

  // السكرتيرة بتحجز: بنجيب دكتور العيادة من العضوية (مش من الجلسة).
  Future<void> bookNew() async {
    final cid = widget.clinic == null ? '' : txt(widget.clinic!['id']);
    if (cid.isEmpty) return;
    String? docId;
    try {
      final r = await sb.from('clinic_members').select('user_id').eq('clinic_id', cid).eq('role', 'doctor').limit(1).maybeSingle();
      docId = r == null ? null : txt(r['user_id']);
    } catch (_) {}
    if (!mounted) return;
    if (docId == null || docId.isEmpty) {
      toast(context, L('مفيش دكتور متسجل للعيادة', 'No doctor on this clinic yet'));
      return;
    }
    Map? pat;
    if (!gStaffMode) {
      pat = await showModalBottomSheet<Map>(context: context, isScrollControlled: true, builder: (_) => PatientPickSheet(clinicId: cid));
      if (pat == null || !mounted) return;
    }
    await Navigator.push(context, MaterialPageRoute(builder: (_) => BookPage(
          clinicId: cid,
          doctorId: docId!,
          onBooked: () {},
          asDoctor: !gStaffMode,
          patientId: pat == null ? null : txt(pat['id']),
          patientName: pat == null ? '' : txt(pat['full_name']),
        )));
    if (mounted) setState(() => f = load());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'المواعيد'),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: bookNew,
          icon: const Icon(Icons.add_rounded),
          label: Text(gStaffMode ? 'حجز موعد جديد' : 'حجز ميعاد متابعة'),
        ),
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
                if (s.hasError) {
                  debugPrint('appointments load failed: ' + s.error.toString());
                  return LoadError(onRetry: () => setState(() => f = load()));
                }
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
                    child: mat.Text(L('${list.length} حجز', '${list.length} bookings'), style: TextStyle(color: kMuted, fontWeight: FontWeight.w600)),
                  ),
                ];
                String lastDay = '';
                final contentW = MediaQuery.of(context).size.width - 32;
                final twoCol = false;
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
                        // الأزرار كلها من apptActionBar: زرار بدء واحد بس (كشف أو متابعة).
                        actions: Wrap(spacing: 8, runSpacing: 8, children: apptActionBar(context, a, () => setState(() => f = load()))),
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

// أي فشل تحميل بيظهر برسالة عربي قصيرة وزرار إعادة محاولة — التفاصيل في الـlog بس.
class LoadError extends StatelessWidget {
  final VoidCallback onRetry;
  const LoadError({super.key, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded, size: 44, color: Color(0xFF9AA3AE)),
            const SizedBox(height: 12),
            Text(L('مقدرناش نحمّل البيانات، جرّب تاني', "Couldn't load the data, try again"),
                textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 13.5, height: 1.5)),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(L('إعادة المحاولة', 'Retry')),
            ),
          ]),
        ),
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

  Set<String> hasOrtho = {}, hasTeeth = {}, hasDebt = {};

  Future<Set<String>> ids(String table) async {
    try {
      final r = await sb.from(table).select('patient_id').limit(5000);
      return {for (final x in r as List) txt(x['patient_id'])};
    } catch (_) {
      return {};
    }
  }

  Future<List<dynamic>> load() async {
    hasOrtho = await ids('ortho_cases');
    hasTeeth = await ids('tooth_status');
    try {
      final ch = await sb.from('patient_charges').select('patient_id, amount, paid_amount').limit(5000);
      final debt = <String, double>{};
      for (final x in ch as List) {
        debt[txt(x['patient_id'])] = (debt[txt(x['patient_id'])] ?? 0) + amt(x['amount']) - amt(x['paid_amount']);
      }
      hasDebt = {for (final e in debt.entries) if (e.value > 0.5) e.key};
    } catch (_) {
      hasDebt = {};
    }
    // بنجيب كل المرضى مرة واحدة. البحث بقى فلتر محلي على اللي اتحمّل.
    Future<List<dynamic>> run(String cols) async {
      final r = await sb.from('patients').select(cols).order('full_name');
      return List<dynamic>.from(r);
    }

    try {
      return await run('*, visits(count)');
    } catch (_) {
      return await run('*');
    }
  }

  int visitsOf(Map p) {
    final v = p['visits'];
    if (v is List && v.isNotEmpty && v.first is Map) return (amt((v.first as Map)['count'])).toInt();
    return 0;
  }

  Widget miniIcon(IconData i, Color c, String tip, VoidCallback onTap) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 6),
        child: Tooltip(
          message: tip,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(width: 28, height: 28, decoration: BoxDecoration(color: c.withAlpha(28), shape: BoxShape.circle), child: Icon(i, size: 16, color: c)),
          ),
        ),
      );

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
      Map? dup;
      try {
        dup = await findDuplicatePatient(widget.clinicId, name: name.text, phone: phone.text);
      } catch (_) {
        if (mounted) toast(context, L('فشل التحقق من تكرار الاسم أو الرقم. ما ضفتش المريض. جرّب تاني.', 'Could not check for a duplicate name or phone. The patient was not added. Please try again.'));
        return;
      }
      if (dup != null) {
        if (mounted) toast(context, duplicatePatientMsg(dup));
        return;
      }
      final row = await sb.from('patients').insert({
        'clinic_id': widget.clinicId,
        'full_name': name.text.trim(),
        'phone': normPhone(phone.text),
      }).select('id').single();
      setState(() => f = load());
      final pid = txt((row as Map)['id']);
      if (!mounted) return;
      await showDialog(
        context: context,
        builder: (_) => PatientLoginResult(patientId: pid, name: name.text.trim(), phone: normPhone(phone.text), clinicId: widget.clinicId),
      );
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
              onChanged: (v) => setState(() => q = v.trim()),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: f,
              builder: (c, s) {
                if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
                if (s.hasError) {
                  debugPrint('patients load failed: ' + s.error.toString());
                  return LoadError(onRetry: () => setState(() => f = load()));
                }
                final all = s.data!;
                final qq = q.toLowerCase();
                final list = qq.isEmpty
                    ? all
                    : all.where((p) => txt(p['full_name']).toLowerCase().contains(qq) || txt(p['phone']).contains(qq)).toList();
                if (all.isEmpty) return const Empty(Icons.groups_outlined, 'مفيش مرضى لسه');
                if (list.isEmpty) return const Empty(Icons.search_off_rounded, 'مفيش نتيجة للبحث');
                return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 90), children: [
                  for (final p in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Panel(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PatientDetail(p: p, clinicId: widget.clinicId))),
                        child: Row(children: [
                          Avatar(txt(p['full_name'])),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Flexible(child: Text(txt(p['full_name']), overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk))),
                                if (!gStaffMode && hasOrtho.contains(txt(p['id']))) miniIcon(Icons.sentiment_satisfied_alt_rounded, const Color(0xFF7C3AED), L('تقويم', 'Ortho'), () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrthoPage(clinicId: widget.clinicId, patient: p as Map)))),
                                if (!gStaffMode && hasTeeth.contains(txt(p['id']))) miniIcon(Icons.healing_rounded, kPrimary, L('ماكيت الأسنان', 'Tooth chart'), () => Navigator.push(context, MaterialPageRoute(builder: (_) => TeethPage(clinicId: widget.clinicId, patient: p as Map)))),
                                if (hasDebt.contains(txt(p['id']))) miniIcon(Icons.account_balance_wallet_rounded, kCoral, L('عليه فلوس', 'Has balance'), () => Navigator.push(context, MaterialPageRoute(builder: (_) => PatientDetail(p: p, clinicId: widget.clinicId)))),
                              ]),
                              Text(txt(p['phone']) + '  •  ' + L('${visitsOf(p as Map)} زيارة', '${visitsOf(p)} visits'), style: TextStyle(color: kMuted)),
                              if (!gStaffMode && txt(p['chronic_conditions']).isNotEmpty) Text(L('أمراض مزمنة: ', 'Chronic: ') + txt(p['chronic_conditions']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kCoral, fontSize: 12.5, fontWeight: FontWeight.w600)),
                            ]),
                          ),
                          Icon(Icons.chevron_left_rounded, color: kMuted),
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


// ===== صندوق ملخص المريض: أول ٥ ثواني في ملف المريض =====
// كل القيم بتيجي من حقول موجودة أصلاً في الداتابيز. مفيش حقل جديد ومفيش أي كتابة.

// تاريخ بأرقام (28/12/2026) — التاريخ بالحروف العربي بيتلخبط في العرض من اليمين للشمال
String fmtNumDate(dynamic v) {
  try {
    final d = dt(v);
    return '${d.day}/${d.month}/${d.year}';
  } catch (_) {
    return '';
  }
}

// 5/1 · 6:30 م
String fmtNumDayTime(dynamic v) {
  try {
    final d = dt(v);
    return '${d.day}/${d.month} · ' + DateFormat('h:mm', 'en').format(d) + ' ' + (d.hour < 12 ? L('ص', 'AM') : L('م', 'PM'));
  } catch (_) {
    return '';
  }
}

// العمر متخزن نص حر في الأسئلة (ممكن "34" أو "34 سنة" أو أرقام عربي) — بنطلع الرقم بس
String ageYears(String raw) {
  const ar = '٠١٢٣٤٥٦٧٨٩';
  var t = raw;
  for (var i = 0; i < 10; i++) {
    t = t.replaceAll(ar[i], '$i');
  }
  final m = RegExp(r'\d{1,3}').firstMatch(t);
  if (m == null) return '';
  final n = int.tryParse(m.group(0)!) ?? 0;
  if (n <= 0 || n > 120) return '';
  return '$n ' + L('سنة', 'yrs');
}

// مفتاح للمقارنة: بنشيل المسافات والعلامات وكلمة حساسية عشان ميتكررش نفس التحذير
String _alertKey(String s) {
  var t = s.replaceAll(RegExp(r'[\s:،,.\-—()/]'), '');
  for (final w in ['حساسية', 'دوا', 'Allergy', 'allergy']) {
    t = t.replaceAll(w, '');
  }
  return t;
}

// شريط «خد بالك»: تحذير واحد لكل حاجة، مفيش تكرار بين الأسئلة وملف المريض
List<String> mergeAlerts(List<String> raw) {
  final out = <String>[];
  for (final r in raw) {
    final t = r.trim();
    if (t.isEmpty) continue;
    final k = _alertKey(t);
    if (k.isEmpty) continue;
    var dup = false;
    for (final o in out) {
      final ko = _alertKey(o);
      if (ko == k || ko.contains(k) || k.contains(ko)) {
        dup = true;
        break;
      }
    }
    if (!dup) out.add(t);
  }
  return out;
}

class PatientSummaryBox extends StatelessWidget {
  final String age, sex, lastVisit, nextVisit, ortho;
  final num balance;
  final List<String> alerts;
  final bool showAlerts;
  const PatientSummaryBox({
    super.key,
    required this.age,
    required this.sex,
    required this.lastVisit,
    required this.nextVisit,
    required this.balance,
    this.ortho = '',
    this.alerts = const <String>[],
    this.showAlerts = true,
  });

  static const _red = Color(0xFFB91C1C);
  static const _redDark = Color(0xFF991B1B);
  static const _redBg = Color(0xFFFEE2E2);
  static const _redLine = Color(0xFFFCA5A5);
  static const _purple = Color(0xFF7C3AED);

  Widget _chip(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: c.withAlpha(20), borderRadius: BorderRadius.circular(999)),
        child: mat.Text(t, style: TextStyle(color: c, fontSize: 12.5, fontWeight: FontWeight.w900)),
      );

  Widget _cell(IconData ic, String label, String value) {
    final none = value.trim().isEmpty || value.trim() == '—';
    return Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(ic, size: 15, color: kMuted),
          const SizedBox(width: 5),
          mat.Text(label, style: TextStyle(color: kMuted, fontSize: 11.5, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 3),
        mat.Text(none ? '—' : value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: none ? kMuted : kInk, fontSize: none ? 14.5 : 15.5, fontWeight: FontWeight.w900)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final who = [if (age.trim().isNotEmpty) age.trim(), if (sex.trim().isNotEmpty) sex.trim()].join(' · ');
    final pills = [for (final a in alerts) if (a.trim().isNotEmpty) a.trim()];
    final shown = pills.length > 4 ? pills.take(4).toList() : pills;
    final rest = pills.length - shown.length;
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (who.isNotEmpty || ortho.trim().isNotEmpty) ...[
          Row(children: [
            if (who.isNotEmpty) _chip(who, kPrimary),
            const Spacer(),
            if (ortho.trim().isNotEmpty) _chip(ortho.trim(), _purple),
          ]),
          const SizedBox(height: 12),
        ],
        Row(children: [
          _cell(Icons.history_rounded, L('آخر زيارة', 'Last visit'), lastVisit),
          _cell(Icons.event_available_rounded, L('الميعاد الجاي', 'Next visit'), nextVisit),
        ]),
        // شريط الفلوس بيظهر بس لما يكون عليه فلوس. مفيش سطر أخضر لما يبقى صفر.
        if (balance > 0.5) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: _redBg, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(Icons.account_balance_wallet_rounded, size: 18, color: _red),
              const SizedBox(width: 8),
              Expanded(
                child: mat.Text(L('عليه ', 'Owes ') + money(balance) + L(' — مستحق', ' — due'),
                    style: const TextStyle(color: _redDark, fontSize: 13.5, fontWeight: FontWeight.w900)),
              ),
            ]),
          ),
        ],
        // شريط «خد بالك»: إيجابيات بس. أي إجابة «لا» مبتظهرش هنا خالص.
        if (showAlerts && shown.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: _redBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: _redLine)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.warning_amber_rounded, size: 18, color: _red),
                const SizedBox(width: 6),
                mat.Text(L('خد بالك', 'Careful'), style: const TextStyle(color: _redDark, fontSize: 13, fontWeight: FontWeight.w900)),
              ]),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final a in shown)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                    child: mat.Text(a, style: const TextStyle(color: _redDark, fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                if (rest > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                    child: mat.Text('+' + '$rest', style: const TextStyle(color: _redDark, fontSize: 12, fontWeight: FontWeight.w900)),
                  ),
              ]),
            ]),
          ),
        ],
      ]),
    );
  }
}

class PatientDetail extends StatefulWidget {
  final Map p;
  final String clinicId;
  const PatientDetail({super.key, required this.p, required this.clinicId});
  @override
  State<PatientDetail> createState() => _PatientDetailState();
}

class _PatientDetailState extends State<PatientDetail> {
  Map<String, List<Map<String, dynamic>>> toothPlans = {}; // سن -> خططه العلاجية
  late Future<List<dynamic>> f;
  late Map p;
  final chargesKey = GlobalKey();
  bool hasOrtho = false, hasTeeth = false, hasDebt = false;
  int visitCount = 0;
  // ملخص المريض: القيم اللي بتظهر فوق الملف في أول ٥ ثواني
  String sumAge = '', sumSex = '', sumLastVisit = '', sumNextVisit = '', sumOrtho = '';
  double sumBalance = 0;
  List<String> sumAlerts = const <String>[];
  // One timeline: visits + tooth-chart changes + treatment-plan events.
  late Future<List<dynamic>> ev;
  late Future<List<Map<String, dynamic>>> tl;

  Future<List<dynamic>> loadEvents() async {
    try {
      final r = await sb
          .from('chart_events')
          .select()
          .eq('patient_id', p['id'].toString())
          .order('created_at', ascending: false);
      return List<dynamic>.from(r);
    } catch (_) {
      return <dynamic>[];
    }
  }

  Future<List<Map<String, dynamic>>> buildTimeline() async {
    final both = await Future.wait<List<dynamic>>([f, ev]);
    final out = <Map<String, dynamic>>[];
    for (final v in both[0]) {
      out.add({'kind': 'visit', 't': txt(v['visit_date']), 'v': v, 'kids': <Map<String, dynamic>>[]});
    }
    for (final e in both[1]) {
      out.add({'kind': txt(e['kind']), 't': txt(e['created_at']), 'e': e});
    }
    out.sort((a, b) => txt(b['t']).compareTo(txt(a['t'])));
    /* خطط العلاج وجلساتها بقت تتحط تحت زيارة نفس اليوم، بدل ما تبقى سطور
       لوحدها تغطي على التشخيص. اللي مالوش زيارة في يومه بيفضل سطر لوحده. */
    String dayOf(dynamic t) {
      try {
        return isoDate(dt(t));
      } catch (_) {
        return '';
      }
    }

    final byDay = <String, Map<String, dynamic>>{};
    for (final r in out) {
      if (r['kind'] != 'visit') continue;
      final d = dayOf(r['t']);
      if (d.isEmpty) continue;
      byDay.putIfAbsent(d, () => r);
    }
    for (final r in out.toList()) {
      if (r['kind'] == 'visit' || r['kind'] == 'tooth_change') continue;
      final host = byDay[dayOf(r['t'])];
      if (host == null) continue;
      (host['kids'] as List).add(r);
      out.remove(r);
    }
    for (final r in out) {
      final k = r['kids'];
      if (k is List && k.length > 1) k.sort((a, b) => txt(a['t']).compareTo(txt(b['t'])));
    }
    return out;
  }

  void reloadAll() {
    f = load();
    ev = loadEvents();
    tl = buildTimeline();
    setState(() {});
    extras();
  }

  @override
  void initState() {
    super.initState();
    p = widget.p;
    f = load();
    ev = loadEvents();
    tl = buildTimeline();
    loadPlans();
    Future.microtask(() async {
      try {
        final pid = txt(p['id']);
        if (!gDiagCache.containsKey(pid)) gDiagCache[pid] = await chartDiagnosis(pid);
      } catch (_) {}
    });
    f.then((r) {
      if (mounted) setState(() => visitCount = r.length);
    });
    extras();
  }

  /* سطر في التايم لاين -> خطة العلاج بتاعته. بنطابق بالعنوان أو باسم الجلسة،
     ولو مفيش مطابقة بنعرض خطط نفس السن، ولو مفيش أي حاجة بنعرض نص الحدث. */
  Future<void> openEventPlan(Map e) async {
    final note = txt(e['note']).trim();
    final tooth = txt(e['tooth']).trim();
    final all = <Map<String, dynamic>>[];
    toothPlans.forEach((t, list) => all.addAll(list));

    bool sessionHit(Map<String, dynamic> pl) {
      if (note.isEmpty) return false;
      for (final se in (pl['sessions'] as List? ?? const [])) {
        if (se is Map && txt(se['title']).trim() == note) return true;
      }
      return false;
    }

    bool titleHit(Map<String, dynamic> pl) {
      final t = txt(pl['title']).trim();
      if (t.isEmpty || note.isEmpty) return false;
      return t == note || note.contains(t) || t.contains(note);
    }

    var cand = all.where((pl) => sessionHit(pl) || titleHit(pl)).toList();
    if (cand.isEmpty && tooth.isNotEmpty) cand = all.where((pl) => txt(pl['tooth']) == tooth).toList();

    if (cand.length == 1) {
      await showPlanSheet(context, cand.first);
      return;
    }
    if (cand.isEmpty) {
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        backgroundColor: kSoft,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(note.isEmpty ? _eventTitle(e, txt(e['kind'])) : note,
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk, height: 1.4)),
              const SizedBox(height: 8),
              Text('مفيش خطة علاج مسجّلة مطابقة للسطر ده.',
                  style: TextStyle(fontSize: 12.5, color: kMuted, height: 1.5)),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46), backgroundColor: kPrimary),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('تمام', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ]),
          ),
        ),
      );
      return;
    }
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      backgroundColor: kSoft,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
            child: Row(children: [
              Expanded(child: Text('خطط العلاج', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: kInk))),
              IconButton(onPressed: () => Navigator.pop(ctx), icon: Icon(Icons.close_rounded, color: kMuted)),
            ]),
          ),
          for (final pl in cand)
            ListTile(
              leading: const Icon(Icons.checklist_rounded, color: kPrimary),
              title: Text(txt(pl['title']), style: TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 14)),
              subtitle: Text(txt(pl['tooth']).isEmpty ? '' : 'سن ' + txt(pl['tooth']),
                  style: TextStyle(color: kMuted, fontSize: 12)),
              onTap: () {
                Navigator.pop(ctx);
                showPlanSheet(context, pl);
              },
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  /* عنوان حدث في التايم لاين. الملاحظة نفسها بتبدأ بـ«خطة علاج»، فمنكررهاش. */
  String _eventTitle(Map e, String kind) {
    if (kind == 'tooth_change') {
      final o = txt(e['old_status']);
      final n = txt(e['new_status']);
      final oa = o.isEmpty ? '' : L(kToothStatus[o]?[0] as String? ?? o, kToothStatus[o]?[1] as String? ?? o);
      final na = L(kToothStatus[n]?[0] as String? ?? n, kToothStatus[n]?[1] as String? ?? n);
      return 'سن ' + txt(e['tooth']) + ' · ' + (oa.isEmpty ? na : oa + ' ← ' + na);
    }
    if (kind == 'plan_added') {
      final note = txt(e['note']).trim();
      return note.startsWith('خطة علاج') ? note : 'خطة علاج: ' + note;
    }
    if (kind == 'plan_session') return 'جلسة خلصت: ' + txt(e['note']);
    return kind;
  }

  Widget _eventRow(Map<String, dynamic> row) {
    final e = row['e'] as Map;
    final kind = txt(row['kind']);
    IconData ic = Icons.auto_awesome_rounded;
    if (kind == 'tooth_change') {
      ic = Icons.medical_information_outlined;
    } else if (kind == 'plan_added') {
      ic = Icons.assignment_outlined;
    } else if (kind == 'plan_session') {
      ic = Icons.task_alt_rounded;
    }
    final title = _eventTitle(e, kind);
    return Panel(
      onTap: () => openEventPlan(e),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        Icon(ic, color: kMuted, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(fmtDay(txt(row['t'])), style: TextStyle(fontWeight: FontWeight.w700, color: kMuted, fontSize: 12)),
            Text(title, style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 14)),
          ]),
        ),
      ]),
    );
  }

  Widget _visitRow(Map v, [List kids = const []]) {
    final teeth = (v['_teeth'] is List) ? v['_teeth'] as List : const [];
    return Panel(
      onTap: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => VisitDetailPage(
              v: v,
              patient: p,
              onPay: (a) async {
                await sb.from('visits').update({'paid_amount': a, 'paid': a >= amt(v['fee'])}).eq('id', v['id']);
              },
            )));
        reloadAll();
      },
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
        const Icon(Icons.event_note_rounded, color: kPrimary, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(fmtDay(v['visit_date']), style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 15)),
            // التشخيص والشكوى للدكتور بس. السكرتيرة بتشوف اليوم والفلوس والحالة.
            if (!gStaffMode && (txt(v['diagnosis']).isNotEmpty || txt(v['complaint']).isNotEmpty))
              Text(txt(v['diagnosis']).isNotEmpty ? txt(v['diagnosis']) : txt(v['complaint']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: kMuted, fontSize: 13)),
          ]),
        ),
        if (amt(v['fee']) > 0) Text(vOwed(v) <= 0 ? '✓' : money(vOwed(v)), style: TextStyle(fontWeight: FontWeight.w800, color: vOwed(v) <= 0 ? const Color(0xFF16A34A) : kCoral)),
        PopupMenuButton<String>(
          icon: Icon(Icons.more_vert_rounded, color: kMuted),
          onSelected: (x) async {
            final done = x == 'edit' ? await editVisitDialog(context, v) : await deleteVisitDialog(context, v);
            if (done) reloadAll();
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'edit', child: mat.Text(L('تعديل', 'Edit'))),
            PopupMenuItem(value: 'del', child: mat.Text(L('حذف', 'Delete'), style: const TextStyle(color: Color(0xFFDC2626)))),
          ],
        ),
        ]),
        // تحت كل سن: خطته العلاجية، والدكتور بيعلّمها من هنا
        if (teeth.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: VisitToothPlans(
              teeth: teeth,
              plans: toothPlans,
              readOnly: false,
              visitId: txt(v['id']),
              onChanged: () async {
                await loadPlans();
              },
            ),
          ),
        // خطط وجلسات نفس اليوم: بقت جوه الزيارة بدل ما تبقى سطور فوقها
        for (final k in kids)
          InkWell(
            onTap: () => openEventPlan(k['e'] as Map),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.only(top: 5, bottom: 3),
              child: Row(children: [
                Icon(Icons.subdirectory_arrow_right_rounded, size: 14, color: kMuted),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(_eventTitle(k['e'] as Map, txt(k['kind'])),
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: kMuted, fontWeight: FontWeight.w600)),
                ),
                Icon(Icons.chevron_left_rounded, size: 14, color: kMuted),
              ]),
            ),
          ),
      ]),
    );
  }

  Future<void> extras() async {
    final pid = p['id'].toString();
    try {
      hasOrtho = (await sb.from('ortho_cases').select('id').eq('patient_id', pid).limit(1) as List).isNotEmpty;
    } catch (_) {}
    try {
      hasTeeth = (await sb.from('tooth_status').select('tooth').eq('patient_id', pid).limit(1) as List).isNotEmpty;
    } catch (_) {}
    var bal = 0.0;
    try {
      final ch = await sb.from('patient_charges').select('amount, paid_amount').eq('patient_id', pid) as List;
      bal = ch.fold<double>(0, (a, x) => a + amt(x['amount']) - amt(x['paid_amount']));
      hasDebt = bal > 0.5;
    } catch (_) {}

    /* ---- ملخص المريض: كل قيمة من حقل موجود أصلاً. مفيش حقل جديد ومفيش أي كتابة. ---- */
    var lastV = '', nextV = '', ageV = '', sexV = '', orthoV = '';
    final al = <String>[];
    try {
      final v = List<dynamic>.from(await sb.from('visits').select('visit_date').eq('patient_id', pid).order('visit_date', ascending: false).limit(1));
      if (v.isNotEmpty) lastV = fmtNumDate(v.first['visit_date']);
    } catch (_) {}
    try {
      final a = List<dynamic>.from(await sb
          .from('appointments')
          .select('starts_at')
          .eq('patient_id', pid)
          .eq('status', 'booked')
          .gte('starts_at', DateTime.now().toUtc().toIso8601String())
          .order('starts_at')
          .limit(1));
      if (a.isNotEmpty) nextV = fmtNumDayTime(a.first['starts_at']);
    } catch (_) {}
    try {
      final r = await sb.from('patient_intake').select('age, sex, answers, details').eq('patient_id', pid).maybeSingle();
      if (r != null) {
        ageV = ageYears(txt(r['age']));
        final sx = txt(r['sex']);
        sexV = sx == 'female' ? L('أنثى', 'Female') : (sx == 'male' ? L('ذكر', 'Male') : '');
        al.addAll(intakeAlerts(Map<String, dynamic>.from(r as Map)));
      }
    } catch (_) {}
    if (txt(p['allergies']).isNotEmpty) al.insert(0, L('حساسية: ', 'Allergy: ') + txt(p['allergies']));
    if (txt(p['chronic_conditions']).isNotEmpty) {
      al.insert(txt(p['allergies']).isNotEmpty ? 1 : 0, txt(p['chronic_conditions']));
    }
    try {
      final cs = List<dynamic>.from(await sb.from('ortho_cases').select('start_date, months, status').eq('patient_id', pid).order('created_at', ascending: false).limit(1));
      if (cs.isNotEmpty) {
        final c = cs.first as Map;
        final months = int.tryParse(txt(c['months'])) ?? 18;
        if (txt(c['status']) == 'done') {
          orthoV = L('تقويم — خلص', 'Braces — done');
        } else {
          final st = dt(c['start_date']);
          final now = DateTime.now();
          var mn = (now.year - st.year) * 12 + (now.month - st.month) + 1;
          if (mn < 1) mn = 1;
          if (mn > months) mn = months;
          orthoV = L('تقويم — شهر $mn من $months', 'Braces — month $mn of $months');
        }
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        sumAge = ageV;
        sumSex = sexV;
        sumLastVisit = lastV;
        sumNextVisit = nextV;
        sumOrtho = orthoV;
        sumBalance = bal;
        sumAlerts = mergeAlerts(al);
      });
    }
  }

  Future<void> openAccounts() async {
                        await showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: kSoft,
                          shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                          builder: (ctx) => SizedBox(
                            height: MediaQuery.of(ctx).size.height * 0.85,
                            child: Column(children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
                                child: Row(children: [
                                  Expanded(child: mat.Text(L('الحسابات: ', 'Accounts: ') + txt(p['full_name']), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: kInk))),
                                  IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
                                ]),
                              ),
                              Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [PatientCharges(clinicId: widget.clinicId, patientId: p['id'].toString())])),
                            ]),
                          ),
                        );
                        extras();
  }

  Widget hdrIcon(IconData i, String tip, bool on, Color c, VoidCallback onTap) => Tooltip(
        message: tip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: 36,
            height: 36,
            margin: const EdgeInsetsDirectional.only(start: 8),
            decoration: BoxDecoration(color: on ? c.withAlpha(36) : kChip, shape: BoxShape.circle, border: on ? Border.all(color: c, width: 1.5) : null),
            child: Icon(i, size: 19, color: on ? c : kMuted),
          ),
        ),
      );

  Future<List<dynamic>> load() async {
    final r = await sb
        .from('visits')
        .select(gStaffMode ? '*, prescription_items(*)' : '*, prescription_items(*), visit_private_notes(note)')
        .eq('patient_id', p['id'])
        .order('visit_date', ascending: false);
    final list = List<dynamic>.from(r);
    // أسنان كل زيارة (السن + الحالة + خلصت/لسه) عشان تتحط تحتها خطتها.
    try {
      final ids = [for (final v in list) if (v['id'] != null) txt(v['id'])];
      if (ids.isNotEmpty) {
        final tt = List<dynamic>.from(await sb
            .from('visit_teeth')
            .select('visit_id, tooth, status, note, treated')
            .inFilter('visit_id', ids));
        final byVisit = <String, List<dynamic>>{};
        for (final t in tt) {
          byVisit.putIfAbsent(txt((t as Map)['visit_id']), () => <dynamic>[]).add(t);
        }
        for (final v in list) {
          if (v is Map) v['_teeth'] = byVisit[txt(v['id'])] ?? <dynamic>[];
        }
      }
    } catch (_) {}
    return list;
  }

  Future<void> loadPlans() async {
    final m = await loadToothPlans(patientId: txt(p['id']));
    if (!mounted) return;
    setState(() => toothPlans = m);
  }

  // باسورد جديد للمريض: ٨ أرقام عشوائية بيطلعها السيرفر (create-patient-login).
  // التحقق من الصلاحية بيحصل في السيرفر (create-patient-login) مش في الواجهة.
  Future<void> resetPatientPassword() async {
    final phone = txt(p['phone']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: mat.Text(L('باسورد جديد للمريض', 'New patient password'), style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          mat.Text(L('هيتعمل باسورد جديد عشوائي ٨ أرقام — مفيش حاجة فيه من رقم المريض.', 'A new random 8-digit password is generated — nothing in it comes from the phone number.'), style: TextStyle(color: kMuted, fontSize: 13, height: 1.5)),
          const SizedBox(height: 6),
          mat.Text(phone.isEmpty ? L('مفيش رقم موبايل متسجل.', 'No phone on file.') : L('الموبايل: ', 'Phone: ') + phone,
              style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 13.5)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('تغيير', 'Reset'))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final res = await sb.functions.invoke('create-patient-login', body: {'action': 'reset_patient', 'patient_id': txt(p['id'])});
      final d = res.data;
      if (d is Map && d['password'] != null) {
        final pw = txt(d['password']);
        if (!mounted) return;
        await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: mat.Text(L('الباسورد الجديد', 'The new password'), style: const TextStyle(fontWeight: FontWeight.w800)),
            content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              SelectableText(pw, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: kInk)),
              const SizedBox(height: 8),
              mat.Text(L('قولّه للمريض، وبيظهر هنا مرة واحدة.', 'Give it to the patient. It shows once here.'), style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.4)),
            ]),
            actions: [
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: pw));
                  if (ctx.mounted) toast(ctx, L('اتنسخ ✅', 'Copied ✅'));
                },
                child: mat.Text(L('نسخ', 'Copy')),
              ),
              TextButton.icon(
                onPressed: () => sendLoginWhatsApp(txt(p['clinic_id']), txt(p['full_name']), phone, pw),
                icon: const Icon(Icons.chat_rounded, size: 18, color: Color(0xFF25D366)),
                label: mat.Text(L('واتساب', 'WhatsApp'), style: const TextStyle(color: Color(0xFF128C7E), fontWeight: FontWeight.w800)),
              ),
              FilledButton(onPressed: () => Navigator.pop(ctx), child: mat.Text(L('تم', 'Done'))),
            ],
          ),
        );
        return;
      }
      final err = d is Map ? txt(d['error']) : '';
      if (!mounted) return;
      if (err == 'bad_phone') {
        toast(context, L('رقم الموبايل مش متسجل أو مش صحيح — عدّله من «تعديل المعلومات الطبية» وجرب تاني.', 'The phone is missing or invalid — fix it in the patient info first.'));
      } else if (err == 'no_account') {
        toast(context, L('المريض ملوش حساب لسه — اعمل له حساب الأول.', 'This patient has no login yet — create one first.'));
      } else if (err == 'not_clinic_member') {
        toast(context, L('مش مسموح — لازم تكون من فريق العيادة.', 'Not allowed — you must be clinic staff.'));
      } else {
        toast(context, L('مقدرتش أغيّر الباسورد دلوقتي، جرّب تاني.', "Couldn't change the password, try again."));
      }
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أغيّر الباسورد: ', "Couldn't change the password: ") + e.toString());
    }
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
          title: Text(txt(p['full_name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
          backgroundColor: Colors.transparent,
          foregroundColor: kInk,
          elevation: 0,
          scrolledUnderElevation: 0,
          actions: [
            IconButton(
              tooltip: 'باسورد جديد',
              icon: const Icon(Icons.key_rounded, color: kPrimary),
              onPressed: resetPatientPassword,
            ),
            if (!gStaffMode)
              IconButton(
                tooltip: 'حذف المريض',
                icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFDC2626)),
                onPressed: deletePatient,
              ),
          ],
        ),
        floatingActionButton: (gStaffMode || gVoltixBlockedNew) ? null : Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
          FloatingActionButton.extended(
            heroTag: 'chartVisit',
            backgroundColor: kSurface,
            foregroundColor: kPrimary,
            icon: const Icon(Icons.healing_rounded),
            label: mat.Text('زيارة بالشارت'),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => AddVisit(
                    clinicId: widget.clinicId,
                    patientId: p['id'].toString(),
                    patientName: txt(p['full_name']),
                    withChart: true,
                  )));
              reloadAll();
            },
          ),
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: 'plainVisit',
            icon: const Icon(Icons.add_rounded),
            label: const Text('كشف جديد'),
            onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => AddVisit(
                    clinicId: widget.clinicId,
                    patientId: p['id'].toString(),
                    patientName: txt(p['full_name']),
                  )));
              reloadAll();
            },
          ),
        ]),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 100), children: [
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Avatar(txt(p['full_name']), size: 56),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Flexible(child: Text(txt(p['full_name']), overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: kInk))),
                    ]),
                    Text(txt(p['phone']) + '  •  ' + L('$visitCount زيارة', '$visitCount visits'), style: TextStyle(color: kMuted)),
                  ]),
                ),
                if (txt(p['phone']).isNotEmpty)
                  IconButton(onPressed: () => callPhone(txt(p['phone'])), icon: const Icon(Icons.call_rounded, color: kPrimary), tooltip: 'اتصال'),
                IconButton(onPressed: editMedical, icon: const Icon(Icons.edit_outlined), tooltip: 'تعديل المعلومات الطبية'),
              ]),
              const Divider(height: 24, color: kLine),
              // الحساسية والأمراض المزمنة للدكتور بس — السكرتيرة مالها دعوة بالمحتوى الطبي.
              if (!gStaffMode) ...[
                if (txt(p['allergies']).isNotEmpty) ...[Text('الحساسية: ' + txt(p['allergies'])), const SizedBox(height: 4)],
                Text('أمراض مزمنة: ' + (txt(p['chronic_conditions']).isEmpty ? 'لا يوجد' : txt(p['chronic_conditions']))),
              ],
            ]),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 12),
            child: PatientSummaryBox(
              age: sumAge,
              sex: sumSex,
              lastVisit: sumLastVisit,
              nextVisit: sumNextVisit,
              balance: sumBalance,
              ortho: sumOrtho,
              alerts: sumAlerts,
              // التاريخ المرضي للدكتور بس — السكرتيرة بتشوف المواعيد والفلوس
              showAlerts: !gStaffMode,
            ),
          ),
          Panel(
            onTap: () => openPatientWhatsApp(widget.clinicId, p),
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(color: Color(0xFF25D366), shape: BoxShape.circle),
                child: const Icon(Icons.chat_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  mat.Text(L('إرسال بيانات الدخول واتساب', 'Send login details on WhatsApp'),
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: kInk)),
                  const SizedBox(height: 2),
                  mat.Text(L('رسالة جاهزة فيها اللينك والباسورد', 'A ready message with the link and password'),
                      style: TextStyle(color: kMuted, fontSize: 11.5)),
                ]),
              ),
              Icon(Icons.chevron_left_rounded, color: kMuted),
            ]),
          ),
          Panel(
            onTap: resetPatientPassword,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: kPrimary.withAlpha(24), shape: BoxShape.circle), child: const Icon(Icons.key_rounded, color: kPrimary, size: 20)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  mat.Text(L('باسورد جديد للمريض', 'New patient password'), style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 14)),
                  mat.Text(L('باسورد جديد عشوائي ٨ أرقام — يظهرلك وتقدر تبعته واتساب', 'A new random 8-digit password — shown to you, and you can send it on WhatsApp'), style: TextStyle(color: kMuted, fontSize: 11.5)),
                ]),
              ),
              Icon(Icons.chevron_left_rounded, color: kMuted),
            ]),
          ),
          PatientQuickRow(key: ValueKey('qr' + p['id'].toString()), clinicId: widget.clinicId, patientId: p['id'].toString(), patient: p),
          // التاريخ المرضي والملاحظات الخاصة للدكتور بس. السكرتيرة ليها المواعيد والفلوس.
          if (!gStaffMode)
            IntakeCard(key: ValueKey('ic' + p['id'].toString()), clinicId: widget.clinicId, patientId: p['id'].toString()),
          DoctorRemindersList(key: ValueKey(f), patientId: p['id'].toString()),
          const SectionTitle('سجل الزيارات'),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: tl,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done) {
                return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()));
              }
              if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
              final rows = s.data ?? const <Map<String, dynamic>>[];
              if (rows.isEmpty) return const Empty(Icons.history_rounded, 'مفيش زيارات متسجلة');
              return Column(children: [
                for (final row in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: row['kind'] == 'visit'
                        ? _visitRow(row['v'] as Map, (row['kids'] is List) ? row['kids'] as List : const [])
                        : _eventRow(row),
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
              OutlinedButton.icon(
                onPressed: () async {
                  final p = await pickProcedure(ctx, widget.clinicId);
                  if (p != null) setD(() {
                    title.text = txt(p['name']);
                    amount.text = amt(p['price']) <= 0 ? '' : txt(p['price']);
                    kind = 'procedure';
                  });
                },
                icon: const Icon(Icons.price_change_outlined, size: 18),
                label: const Text('اختار من قائمة الأسعار'),
              ),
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
                  Expanded(child: Text(owed > 0.5 ? 'عليه باقي' : 'مفيش باقي عليه', style: TextStyle(fontWeight: FontWeight.w700, color: kInk))),
                  Text(money(owed), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: owed > 0.5 ? const Color(0xFFDC2626) : const Color(0xFF16A34A))),
                ]),
                for (final x in ch)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(txt(x['title']), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                          Text(kindName(txt(x['kind'])) + '  •  ' + fmtDay(x['created_at']) + '  •  ' + money(x['amount']) + '  •  مدفوع ' + money(x['paid_amount']), style: TextStyle(color: kMuted, fontSize: 12.5)),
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
  final Map<String, TextEditingController> slotCtl = {};
  TextEditingController slotNote(String t) => slotCtl.putIfAbsent(t, () => TextEditingController());
  Map<String, String> slotNotes() => {for (final t in times) if (slotNote(t).text.trim().isNotEmpty) t: slotNote(t).text.trim()};
}


// =================== the 3D chart as a block inside a page ===================
class ChartBlock extends StatefulWidget {
  final String clinicId;
  final String patientId;
  final Map patient;
  const ChartBlock({super.key, required this.clinicId, required this.patientId, required this.patient});
  @override
  State<ChartBlock> createState() => _ChartBlockState();
}

class _ChartBlockState extends State<ChartBlock> {
  StreamSubscription? _sub;
  double h = 430;

  @override
  void initState() {
    super.initState();
    setClinicCtx({
      'token': sb.auth.currentSession?.accessToken ?? '',
      'patientId': widget.patientId,
      'clinicId': widget.clinicId,
      'supabaseUrl': supabaseUrl,
      'anonKey': supabaseAnonKey,
    });
    _sub = chartMessages().listen((m) {
      {
        if (m['type'] == 'teeth-data') {
          final list = (m['teeth'] as List?) ?? const [];
          gChartTeeth = [
            for (final e in list)
              if (e is Map) Map<String, dynamic>.from(e)
          ];
          return;
        }
        if (m['type'] == 'teeth-height') {
          final v = (m['h'] as num).toDouble();
          if (v > 200 && v < 1400 && (h - v).abs() > 8 && mounted) setState(() => h = v);
        }
        // الضغط على سن في المجسّم بيدخل/بيشيل الرقم من سطر التشخيص المفتوح.
        if (m['type'] == 'teeth-sel') {
          final t = txt(m['tooth']);
          if (t.isEmpty) return;
          gToothTap.value = {'tooth': t, 'seq': ++_gToothTapSeq};
        }
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(height: h, child: chartSurface()),
      );
}

// =================== جدول تشخيص اليوم (سن + تشخيص، كل سن في سطر) ===================
const List<String> kAllFdi = [
  '18', '17', '16', '15', '14', '13', '12', '11', '21', '22', '23', '24', '25', '26', '27', '28',
  '48', '47', '46', '45', '44', '43', '42', '41', '31', '32', '33', '34', '35', '36', '37', '38'
];

class ToothDiagTable extends StatefulWidget {
  final Map<String, String> notes;
  final ValueChanged<Map<String, String>> onChanged;
  final String? patientId;
  // سطر من غير سن: مفيش مكان ليه في visit_teeth، فبيروح لتشخيص الزيارة العام.
  final ValueChanged<List<String>>? onToothless;
  // السن خلص ولا لسه (بيتكتب في visit_teeth.treated).
  final ValueChanged<Map<String, bool>>? onTreated;
  // الخطط اللي لسه ماتعالجتش: كل خطة (سن أو حالة من غير سن) + أيامها.
  final ValueChanged<List<Map<String, dynamic>>>? onPlans;
  const ToothDiagTable({
    super.key,
    required this.notes,
    required this.onChanged,
    this.patientId,
    this.onToothless,
    this.onTreated,
    this.onPlans,
  });
  @override
  State<ToothDiagTable> createState() => _ToothDiagTableState();
}

/* سطر تشخيص واحد: تشخيص إجباري + صفر أو أكتر من سن بنفس المشكلة.
   الأسنان بتظهر شرائح صغيرة جانب التشخيص، وكل واحدة تتشال لوحدها. */
class _DiagLine {
  /* id ثابت للسطر، بيتولد مرة واحدة عند إنشائه ومابيتغيرش لو النص اتعدّل.
     ده اللي بيربط أيام الخطة (ومراحل العلاج) بالسطر نفسه، مش بنص التشخيص. */
  static int _seq = 0;
  final String id;
  final List<String> teeth;
  final TextEditingController ctl;
  final FocusNode fn;
  bool invalid = false; // دوس إنتر من غير تشخيص: الحقل نفسه بيقول إنه إجباري
  _DiagLine(String text, {List<String>? teeth})
      : id = 'L${++_seq}',
        teeth = teeth ?? <String>[],
        ctl = TextEditingController(text: text),
        fn = FocusNode();
}

/* نقرة على سن في المجسّم (teeth.html بتبعت teeth-sel) بتروح للسطر المفتوح.
   seq بيتزوّد كل نقرة عشان نفس السن يتحط/يتشال تاني. */
final ValueNotifier<Map<String, dynamic>?> gToothTap = ValueNotifier(null);
int _gToothTapSeq = 0;

/* شرائح التشخيص الجاهزة: حالات الشارت + اللي العيادة بتكتبه فعلاً.
   الترتيب بيتحرّك بالاستخدام: كل دوسة بتزوّد عدّاد الشريحة في localStorage،
   فاللي الدكتور بيستخدمه أكتر بيطلع الأول. */
const List<String> kDiagQuick = [
  'تسوس',
  'التهاب عصب',
  'علاج عصب',
  'خلع',
  'حشو',
  'تاج',
  'تنظيف',
  'جير',
  'كسر',
  'ضرس عقل',
  'زرعة',
  'مفقود',
  'التهاب لثة',
  'حساسية',
  'بقايا جذور',
  'تسوس سطحي',
];
const String _kChipUseKey = 'diag_chip_use';

Map<String, int> _chipCounts() {
  final out = <String, int>{};
  try {
    final raw = lsGet(_kChipUseKey);
    if (raw != null && raw.trim().startsWith('{')) {
      final m = jsonDecode(raw);
      if (m is Map) {
        m.forEach((k, v) {
          if (v is num) out[k.toString()] = v.toInt();
        });
      }
    }
  } catch (_) {}
  return out;
}

List<String> _sortedChips() {
  final counts = _chipCounts();
  final idx = <String, int>{for (var i = 0; i < kDiagQuick.length; i++) kDiagQuick[i]: i};
  final out = [...kDiagQuick];
  out.sort((a, b) {
    final c = (counts[b] ?? 0).compareTo(counts[a] ?? 0);
    return c != 0 ? c : (idx[a] ?? 99).compareTo(idx[b] ?? 99);
  });
  return out;
}

void _bumpChip(String label) {
  try {
    final counts = _chipCounts();
    counts[label] = (counts[label] ?? 0) + 1;
    lsSet(_kChipUseKey, jsonEncode(counts));
  } catch (_) {}
}

class _ToothDiagTableState extends State<ToothDiagTable> {
  final List<_DiagLine> lines = [];
  final Map<String, bool> _treated = {}; // سن -> خلصت
  final Map<String, List<TextEditingController>> _days = {}; // سن -> خانات الأيام
  _DiagLine? active; // السطر اللي جريده مفتوح والشرائح بتروح له
  bool gridOpen = false;
  late List<String> chips = _sortedChips();
  final TextEditingController _numCtl = TextEditingController();
  int _tapSeq = 0;

  @override
  void initState() {
    super.initState();
    /* اللي محفوظ بيتجمع: نفس النص على أكتر من سن = سطر واحد بأكتر من شريحة */
    final groups = <String, List<String>>{};
    for (final t in kAllFdi) {
      final v = (widget.notes[t] ?? '').trim();
      if (v.isEmpty) continue;
      groups.putIfAbsent(v, () => <String>[]).add(t);
    }
    for (final e in groups.entries) {
      lines.add(_DiagLine(e.key, teeth: e.value));
    }
    if (lines.isEmpty || lines.last.ctl.text.trim().isNotEmpty) lines.add(_DiagLine(''));
    active = lines.last;
    gToothTap.addListener(_onModelTap);
  }

  @override
  void dispose() {
    gToothTap.removeListener(_onModelTap);
    for (final l in lines) {
      l.ctl.dispose();
      l.fn.dispose();
    }
    _numCtl.dispose();
    super.dispose();
  }

  _DiagLine get _target => (active != null && lines.contains(active)) ? active! : lines.last;

  void _sync() {
    final out = <String, String>{};
    final toothless = <String>[];
    for (final l in lines) {
      final text = l.ctl.text.trim();
      if (text.isEmpty) continue;
      if (l.teeth.isEmpty) {
        toothless.add(text);
        continue;
      }
      for (final t in l.teeth) {
        out[t] = text;
      }
    }
    widget.onChanged(Map<String, String>.from(out));
    widget.onToothless?.call(toothless);
    widget.onTreated?.call(Map<String, bool>.from(_treated));
    /* الخطط بتتبعت جاهزة: (السن أو null) + العنوان النهائي + أيامها.
       العنوان بيتقرا من السطر وقت الإرسال، فلو الدكتور عدّل النص الخطة بتاخد
       النص الجديد وأيامها زي ما هي. */
    final plans = <Map<String, dynamic>>[];
    for (final e in _days.entries) {
      if (_treated[e.key] == true) continue;
      final list = [for (final c in e.value) c.text.trim()].where((x) => x.isNotEmpty).toList();
      if (list.isEmpty) continue;
      if (e.key.startsWith('G|')) {
        final id = e.key.substring(2);
        _DiagLine? line;
        for (final l in lines) {
          if (l.id == id) {
            line = l;
            break;
          }
        }
        final t = line == null ? '' : line.ctl.text.trim();
        if (t.isEmpty) continue; // السطر فضى: مفيش خطة
        plans.add({'tooth': null, 'title': 'خطة علاج ' + t, 'days': list});
      } else {
        final diag = (diagTextOf(e.key)).trim();
        plans.add({
          'tooth': e.key,
          'title': 'خطة علاج سن ' + e.key + (diag.isEmpty ? '' : ' ($diag)'),
          'days': list,
        });
      }
    }
    widget.onPlans?.call(plans);
  }

  List<TextEditingController> _dayCtls(String t) => _days.putIfAbsent(t, () => <TextEditingController>[TextEditingController()]);

  // نص تشخيص السن الحالي (من السطر اللي شايله)
  String diagTextOf(String tooth) {
    for (final l in lines) {
      if (l.teeth.contains(tooth)) return l.ctl.text.trim();
    }
    return '';
  }

  void _setDays(String t, int n) {
    final list = _dayCtls(t);
    if (n < 1) n = 1;
    if (n > 10) n = 10;
    setState(() {
      while (list.length > n) {
        list.removeLast().dispose();
      }
      while (list.length < n) {
        list.add(TextEditingController());
      }
    });
    _sync();
  }

  void _toggleTreated(String t) {
    setState(() => _treated[t] = !(_treated[t] ?? false));
    _sync();
  }

  /* خطة الحالة: سطر لكل سن لسه ماتعالجش **أو** لكل حالة من غير سن (التهاب لثة،
     تقويم، تنظيف…)، وتحته أيامها (يوم ١، يوم ٢ …). نفس الشكل ونفس السلوك.
     key = مفتاح التخزين ('12' لسن، 'G|التهاب لثة' لحالة عامة). */
  Widget _planBlock(String key, String title, String diag) {
    final ctls = _dayCtls(key);
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.fromLTRB(8, 4, 6, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFDE3B8)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.event_note_rounded, size: 15, color: Color(0xFFB45309)),
          const SizedBox(width: 5),
          Expanded(
            child: Text(title + (diag.isEmpty ? '' : ' (' + diag + ')'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF92400E))),
          ),
          InkWell(
            onTap: () => _setDays(key, ctls.length - 1),
            borderRadius: BorderRadius.circular(6),
            child: const Padding(padding: EdgeInsets.all(3), child: Icon(Icons.remove_circle_outline_rounded, size: 17, color: Color(0xFFB45309))),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text('${ctls.length}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF92400E))),
          ),
          InkWell(
            onTap: () => _setDays(key, ctls.length + 1),
            borderRadius: BorderRadius.circular(6),
            child: const Padding(padding: EdgeInsets.all(3), child: Icon(Icons.add_circle_outline_rounded, size: 17, color: Color(0xFFB45309))),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: () => _toggleTreated(key),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFFEAF7EF), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFBBE5C9))),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.check_rounded, size: 13, color: Color(0xFF16A34A)),
                const SizedBox(width: 2),
                Text('خلصت', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF15803D))),
              ]),
            ),
          ),
        ]),
        for (var i = 0; i < ctls.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Row(children: [
              SizedBox(width: 44, child: Text('يوم ${i + 1}', style: TextStyle(fontSize: 11, color: kMuted, fontWeight: FontWeight.w800))),
              Expanded(
                child: TextField(
                  controller: ctls[i],
                  maxLines: 1,
                  textInputAction: TextInputAction.next,
                  style: const TextStyle(fontSize: 12),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: L('هعمل إيه في اليوم ده؟', 'What will you do that day?'),
                    hintStyle: const TextStyle(fontSize: 11.5),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kLine)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kLine)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kPrimary, width: 1.2)),
                  ),
                  onChanged: (_) => _sync(),
                ),
              ),
            ]),
          ),
      ]),
    );
  }

  void _addLine({bool focus = false}) {
    final l = _DiagLine('');
    setState(() {
      lines.add(l);
      active = l;
      gridOpen = false;
    });
    if (focus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) l.fn.requestFocus();
      });
    }
  }

  void _onModelTap() {
    final m = gToothTap.value;
    if (m == null) return;
    final seq = (m['seq'] as num?)?.toInt() ?? 0;
    if (seq <= _tapSeq) return;
    _tapSeq = seq;
    final t = txt(m['tooth']);
    if (t.isEmpty || !kAllFdi.contains(t)) return;
    _toggleTooth(_target, t);
  }

  void _toggleTooth(_DiagLine line, String t) {
    setState(() {
      if (line.teeth.contains(t)) {
        line.teeth.remove(t);
      } else {
        line.teeth.add(t);
        line.teeth.sort((a, b) => kAllFdi.indexOf(a).compareTo(kAllFdi.indexOf(b)));
      }
      active = line;
      line.invalid = false;
    });
    _sync();
  }

  /* إنتر = تسجيل السطر وفتح سطر جديد تحته. التشخيص إجباري، السن اختياري. */
  void _commit(_DiagLine line) {
    if (line.ctl.text.trim().isEmpty) {
      setState(() {
        line.invalid = true;
        active = line;
      });
      line.fn.requestFocus();
      return;
    }
    setState(() => line.invalid = false);
    _sync();
    final at = lines.indexOf(line);
    final fresh = _DiagLine('');
    setState(() {
      if (at >= 0 && at < lines.length - 1) {
        lines.insert(at + 1, fresh);
      } else {
        lines.add(fresh);
      }
      active = fresh;
      gridOpen = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) fresh.fn.requestFocus();
    });
  }

  void _applyChip(String label) {
    final l = _target;
    final cur = l.ctl.text.trim();
    String next;
    if (cur.isEmpty) {
      next = label;
    } else if (cur.contains(label)) {
      next = cur;
    } else {
      next = cur + ' + ' + label;
    }
    l.ctl.text = next;
    l.ctl.selection = TextSelection.collapsed(offset: next.length);
    _bumpChip(label);
    setState(() {
      l.invalid = false;
      active = l;
    });
    chips = _sortedChips();
    _sync();
    l.fn.requestFocus();
  }

  void _addTypedTooth(String v) {
    final t = v.trim().replaceAll(RegExp(r'[^0-9]'), '');
    if (t.length != 2 || !kAllFdi.contains(t)) {
      toast(context, L('رقم السن لازم يكون من 11 لـ 48 (زي 16 أو 36).', 'Tooth number must be 11–48 (e.g. 16 or 36).'));
      return;
    }
    final l = _target;
    if (!l.teeth.contains(t)) _toggleTooth(l, t);
    _numCtl.clear();
  }

  void _removeTooth(_DiagLine line, String t) {
    setState(() {
      line.teeth.remove(t);
      // السن اتشال من السطر: أيام خطته وعلامته يتمسحوا معاه.
      _days.remove(t);
      _treated.remove(t);
      if (line.teeth.isEmpty && line.ctl.text.trim().isEmpty && lines.length > 1) {
        lines.remove(line);
        if (identical(active, line)) active = lines.last;
      }
    });
    _sync();
  }

  void _removeLine(_DiagLine line) {
    setState(() {
      lines.remove(line);
      // السطر اتمسح: خطة الحالة العامة بتتمسح معاه.
      _days.remove('G|' + line.id);
      _treated.remove('G|' + line.id);
      for (final t in line.teeth) {
        _days.remove(t);
        _treated.remove(t);
      }
      if (lines.isEmpty) lines.add(_DiagLine(''));
      if (identical(active, line)) active = lines.last;
    });
    _sync();
  }

  Widget _toothChip(_DiagLine line, String t, bool elsewhere) {
    final on = line.teeth.contains(t);
    return InkWell(
      onTap: () => _toggleTooth(line, t),
      borderRadius: BorderRadius.circular(9),
      child: Container(
        width: 34,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? kPrimary : (elsewhere ? const Color(0xFFFDF0E6) : const Color(0xFFF5F6FA)),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: on ? kPrimary : kLine),
        ),
        child: Text(t, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: on ? Colors.white : kInk)),
      ),
    );
  }

  Widget _grid(_DiagLine line) {
    final elsewhere = <String>{};
    for (final l in lines) {
      if (identical(l, line)) continue;
      elsewhere.addAll(l.teeth);
    }
    Widget quad(String title, List<String> ids) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 4),
            child: mat.Text(title, style: TextStyle(fontSize: 10.5, color: kMuted, fontWeight: FontWeight.w800)),
          ),
          Wrap(spacing: 5, runSpacing: 5, children: [
            for (final t in ids) _toothChip(line, t, elsewhere.contains(t)),
          ]),
        ]);
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: kLine)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: mat.Text(L('أسنان السطر (اختياري)', 'Teeth for this line (optional)'),
                style: TextStyle(fontSize: 10.5, color: kMuted, fontWeight: FontWeight.w800)),
          ),
          SizedBox(
            width: 104,
            child: TextField(
              controller: _numCtl,
              textInputAction: TextInputAction.done,
              style: const TextStyle(fontSize: 12),
              decoration: InputDecoration(
                isDense: true,
                hintText: L('اكتب رقم', 'Type no.'),
                hintStyle: const TextStyle(fontSize: 11),
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kLine)),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kLine)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: kPrimary, width: 1.2)),
              ),
              onSubmitted: _addTypedTooth,
            ),
          ),
        ]),
        quad(L('علوي يمين 18 → 11', 'Upper right 18 → 11'), const ['18', '17', '16', '15', '14', '13', '12', '11']),
        quad(L('علوي شمال 21 → 28', 'Upper left 21 → 28'), const ['21', '22', '23', '24', '25', '26', '27', '28']),
        quad(L('سفلي شمال 31 → 38', 'Lower left 31 → 38'), const ['31', '32', '33', '34', '35', '36', '37', '38']),
        quad(L('سفلي يمين 48 → 41', 'Lower right 48 → 41'), const ['48', '47', '46', '45', '44', '43', '42', '41']),
      ]),
    );
  }

  Widget _row(_DiagLine line) {
    final open = gridOpen && identical(line, active);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(8, 6, 6, 8),
      decoration: BoxDecoration(
        color: line.teeth.isEmpty ? const Color(0xFFFBFCFE) : const Color(0xFFF8F7FE),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: line.invalid ? const Color(0xFFEF4444) : (line.teeth.isEmpty ? kLine : kPrimary.withAlpha(90)),
          width: line.invalid ? 1.6 : 1.2,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          InkWell(
            onTap: () {
              setState(() {
                gridOpen = !open;
                active = line;
              });
              line.fn.requestFocus();
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 40,
              height: 34,
              decoration: BoxDecoration(
                color: open ? kPrimary.withAlpha(30) : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kPrimary.withAlpha(170), width: 1.3),
              ),
              child: Icon(Icons.grid_view_rounded, size: 18, color: kPrimaryDark),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: line.teeth.isEmpty
                ? mat.Text(L('السن اختياري — دوس الشبكة أو السن في المجسّم', 'Tooth optional — tap the grid or the tooth in the model'),
                    style: TextStyle(fontSize: 11.5, color: kMuted))
                : Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final t in line.teeth)
                      Builder(builder: (_) {
                        final done = _treated[t] == true;
                        return Container(
                          padding: const EdgeInsets.fromLTRB(4, 4, 5, 4),
                          decoration: BoxDecoration(
                            color: done ? const Color(0xFFEAF7EF) : const Color(0xFFEFEDFB),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: done ? const Color(0xFFBBE5C9) : Colors.transparent),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            InkWell(
                              onTap: () => _toggleTreated(t),
                              borderRadius: BorderRadius.circular(20),
                              child: Tooltip(
                                message: done ? L('خلصت — دوس للتراجع', 'Done — tap to undo') : L('لسه — دوس لما تخلص', 'Not done — tap when finished'),
                                child: Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                                    size: 17, color: done ? const Color(0xFF16A34A) : kPrimaryDark.withAlpha(160)),
                              ),
                            ),
                            const SizedBox(width: 3),
                            Text(t, style: TextStyle(color: done ? const Color(0xFF15803D) : kPrimaryDark, fontWeight: FontWeight.w900, fontSize: 13)),
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: () => _removeTooth(line, t),
                              child: Icon(Icons.close_rounded, size: 15, color: kPrimaryDark.withAlpha(190)),
                            ),
                          ]),
                        );
                      }),
                  ]),
          ),
          IconButton(
            tooltip: L('حذف السطر', 'Delete line'),
            visualDensity: VisualDensity.compact,
            onPressed: () => _removeLine(line),
            icon: Icon(Icons.delete_outline_rounded, size: 19, color: kMuted),
          ),
        ]),
        const SizedBox(height: 4),
        TextField(
          controller: line.ctl,
          focusNode: line.fn,
          /* سطر واحد: الحقل الـmulti-line بيبلع Enter وبيعمل سطر جوه الخانة،
             والإنتر هنا المفروض يسجّل السطر ويفتح واحد جديد. */
          minLines: 1,
          maxLines: 1,
          textInputAction: TextInputAction.done,
          style: TextStyle(fontSize: 13, color: kInk),
          decoration: InputDecoration(
            isDense: true,
            hintText: L('التشخيص (إجباري)…', 'Diagnosis (required)…'),
            hintStyle: TextStyle(fontSize: 12.5, color: line.invalid ? const Color(0xFFDC2626) : kMuted),
            contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: kLine)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: line.invalid ? const Color(0xFFEF4444) : kLine, width: line.invalid ? 1.4 : 1)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: line.invalid ? const Color(0xFFEF4444) : kPrimary, width: 1.4)),
          ),
          onTap: () {
            if (!identical(active, line)) setState(() => active = line);
          },
          onChanged: (_) {
            if (line.invalid) setState(() => line.invalid = false);
            _sync();
          },
          onSubmitted: (_) => _commit(line),
        ),
        if (line.invalid)
          Padding(
            padding: const EdgeInsets.only(top: 5, right: 2),
            child: Row(children: [
              const Icon(Icons.error_outline_rounded, size: 14, color: Color(0xFFDC2626)),
              const SizedBox(width: 5),
              Expanded(
                child: mat.Text(L('التشخيص إجباري — اكتب التشخيص أو دوس شريحة جاهزة فوق.', 'Diagnosis is required — type it or tap a quick chip above.'),
                    style: TextStyle(fontSize: 11, color: const Color(0xFFDC2626), fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        if (line.teeth.isEmpty && line.ctl.text.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 5, right: 2),
            child: mat.Text(L('من غير سن — هيتحفظ في «تشخيص الزيارة» العام.', 'No tooth — saved in the visit’s general diagnosis.'),
                style: TextStyle(fontSize: 10.5, color: kMuted, fontWeight: FontWeight.w700)),
          ),
        for (final t in line.teeth)
          if (_treated[t] != true) _planBlock(t, 'خطة علاج سن ' + t, line.ctl.text.trim()),
        // سطر من غير سن: الحالة نفسها هي الخطة (التهاب لثة، تقويم، تنظيف…).
        // المفتاح = id السطر، فلو النص اتعدّل الأيام بتفضل على نفس السطر.
        if (line.teeth.isEmpty && line.ctl.text.trim().isNotEmpty && _treated['G|' + line.id] != true)
          _planBlock('G|' + line.id, 'خطة علاج ' + line.ctl.text.trim(), ''),
        if (open) _grid(line),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalTeeth = <String>{};
    for (final l in lines) {
      if (l.ctl.text.trim().isEmpty) continue;
      totalTeeth.addAll(l.teeth);
    }
    final staged = totalTeeth.toList()..sort((a, b) => kAllFdi.indexOf(a).compareTo(kAllFdi.indexOf(b)));
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.list_alt_rounded, size: 20, color: kPrimary),
          const SizedBox(width: 8),
          Expanded(
              child: mat.Text(L('تشخيص اليوم', 'Today’s diagnosis'),
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: kInk))),
          if (totalTeeth.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(color: kPrimary.withAlpha(24), borderRadius: BorderRadius.circular(999)),
              child: mat.Text('${totalTeeth.length}', style: TextStyle(color: kPrimaryDark, fontWeight: FontWeight.w900, fontSize: 12)),
            ),
        ]),
        const SizedBox(height: 4),
        mat.Text(
            L('سطر = تشخيص + السن اللي عليه (اختياري). التشخيص إجباري، والسن ممكن يكون أكتر من واحد. إنتر ينزّل سطر جديد جاهز.',
                'One line = a diagnosis plus its tooth (optional). The diagnosis is required, and a line can carry several teeth. Enter opens a fresh line.'),
            style: TextStyle(fontSize: 11.5, color: kMuted, height: 1.5)),
        const SizedBox(height: 9),
        mat.Text(L('تشخيص جاهز — دوسة واحدة', 'Quick diagnosis — one tap'),
            style: TextStyle(fontSize: 10.5, color: kMuted, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final c in chips)
            InkWell(
              onTap: () => _applyChip(c),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F2FD),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: kPrimary.withAlpha(70)),
                ),
                child: Text(c, style: TextStyle(fontSize: 12, color: kPrimaryDark, fontWeight: FontWeight.w700)),
              ),
            ),
        ]),
        const SizedBox(height: 11),
        for (final line in lines) _row(line),
        Row(children: [
          TextButton.icon(
            onPressed: () => _addLine(focus: true),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: mat.Text(L('سطر جديد', 'New line')),
          ),
          const Spacer(),
          if (totalTeeth.isNotEmpty)
            Row(children: [
              const Icon(Icons.check_circle_rounded, size: 14, color: Color(0xFF16A34A)),
              const SizedBox(width: 5),
              mat.Text(L('${totalTeeth.length} أسنان — الحفظ مع «حفظ الكشف»', '${totalTeeth.length} teeth — saved with “Save visit”'),
                  style: TextStyle(fontSize: 11, color: const Color(0xFF16A34A), fontWeight: FontWeight.w700)),
            ]),
        ]),
        if (!gStaffMode && widget.patientId != null && widget.patientId!.isNotEmpty) ...[
          const SizedBox(height: 6),
          const Divider(height: 18),
          Row(children: [
            const Icon(Icons.alt_route_rounded, size: 17, color: kPrimary),
            const SizedBox(width: 7),
            Expanded(
                child: mat.Text(L('مراحل العلاج لكل سن', 'Treatment stages per tooth'),
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: kInk))),
          ]),
          const SizedBox(height: 3),
          mat.Text(L('من خطط العلاج وجلساتها — كل سن لوحده.', 'From treatment plans and their sessions — each tooth on its own.'),
              style: TextStyle(fontSize: 11, color: kMuted)),
          const SizedBox(height: 7),
          ToothStages(patientId: widget.patientId!, teeth: staged),
        ],
      ]),
    );
  }
}

/* «الجلسة الجاية»: لكل سن لسه ماتعالجش، أول جلسة مش متعمولة في ترتيب خطته.
   قراءة بس — مفيش تواريخ ومفيش أي كتابة على الداتابيز. */
class NextSessions extends StatefulWidget {
  final String patientId;
  const NextSessions({super.key, required this.patientId});
  @override
  State<NextSessions> createState() => _NextSessionsState();
}

class _NextSessionsState extends State<NextSessions> {
  List<Map<String, String>> rows = []; // {tooth, title, n, total}
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.patientId.isEmpty) {
      if (mounted) setState(() => loading = false);
      return;
    }
    try {
      final plans = List<dynamic>.from(await sb
          .from('treatment_plans')
          .select('id, tooth, status, plan_sessions(session_no, title, done)')
          .eq('patient_id', widget.patientId)
          .eq('status', 'active')
          .order('created_at', ascending: true));
      final out = <Map<String, String>>[];
      for (final p in plans) {
        final tooth = txt(p['tooth']);
        if (tooth.isEmpty) continue;
        final sess = (p['plan_sessions'] is List) ? List<dynamic>.from(p['plan_sessions'] as List) : <dynamic>[];
        sess.sort((a, b) => num.tryParse(txt(a['session_no']))?.compareTo(num.tryParse(txt(b['session_no'])) ?? 0) ?? 0);
        Map? next;
        for (final x in sess) {
          if (x['done'] != true) {
            next = Map<String, dynamic>.from(x as Map);
            break;
          }
        }
        if (next == null) continue; // كل جلساته خلصت
        out.add({
          'tooth': tooth,
          'title': txt(next['title']),
          'n': txt(next['session_no']),
          'total': '${sess.length}',
        });
      }
      if (!mounted) return;
      setState(() {
        rows = out;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading || rows.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF2),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFDE3B8)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.event_repeat_rounded, size: 15, color: Color(0xFFB45309)),
          const SizedBox(width: 5),
          Text(L('الجلسة الجاية', 'Next session'),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Color(0xFF92400E))),
        ]),
        for (final r in rows)
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(6)),
                child: Text('سن ' + r['tooth']!,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Color(0xFF92400E))),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                    (r['title']!.isEmpty ? L('جلسة', 'Session') : r['title']!) +
                        '  ·  ' +
                        L('جلسة ', 'session ') +
                        (r['n'] ?? '') +
                        ' ' +
                        L('من ', 'of ') +
                        (r['total'] ?? ''),
                    style: TextStyle(fontSize: 11.5, color: kInk, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
      ]),
    );
  }
}


// =================== شاشة التقويم للمريض (قراءة بس) ===================
/* المريض بيشوف حالته في التقويم: هو في شهر كام، دفع كام وباقي كام، الأقساط
   (اللي دفعها واللي جاي)، والزيارات اللي اتعملت واتعمل فيها إيه.
   كلها قراءة — مفيش أي زرار بيكتب. نفس أرقام شاشة الدكتور بالظبط. */
class PatientOrthoPage extends StatefulWidget {
  final String clinicId;
  final String patientId;
  const PatientOrthoPage({super.key, required this.clinicId, required this.patientId});
  @override
  State<PatientOrthoPage> createState() => _PatientOrthoPageState();
}

class _PatientOrthoPageState extends State<PatientOrthoPage> {
  bool loading = true;
  String error = '';
  Map<String, dynamic>? c; // ortho_cases
  Map<String, dynamic>? ch; // patient_charges
  List<dynamic> visits = [];
  InstPlan? plan;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final cs = List<dynamic>.from(await sb
          .from('ortho_cases')
          .select()
          .eq('clinic_id', widget.clinicId)
          .eq('patient_id', widget.patientId)
          .order('created_at', ascending: false)
          .limit(1));
      if (cs.isEmpty) {
        if (mounted) setState(() => loading = false);
        return;
      }
      c = Map<String, dynamic>.from(cs.first as Map);
      visits = List<dynamic>.from(await sb
          .from('ortho_visits')
          .select()
          .eq('case_id', c!['id'])
          .order('visit_date', ascending: false)
          .order('created_at', ascending: false));
      Map<String, dynamic>? charge;
      if (c!['charge_id'] != null) {
        final r = await sb.from('patient_charges').select().eq('id', c!['charge_id']).maybeSingle();
        if (r != null) charge = Map<String, dynamic>.from(r as Map);
      }
      ch = charge;
      final visitsPaid = visits.fold<double>(0, (a, v) => a + amt(v['paid']));
      plan = buildInstPlan(c!, ch, visitsPaid);
      if (mounted) setState(() => loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  String _kindName(String k) {
    switch (k) {
      case 'metal':
        return L('معدني', 'Metal');
      case 'ceramic':
        return L('سيراميك', 'Ceramic');
      case 'clear':
        return L('شفاف', 'Clear');
      case 'lingual':
        return L('من ورا', 'Lingual');
      default:
        return L('تقويم', 'Braces');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (error.isNotEmpty) {
      return Scaffold(appBar: pageBar(context, L('التقويم', 'Orthodontics')), body: Empty(Icons.error_outline, error));
    }
    if (c == null) {
      return Scaffold(
        appBar: pageBar(context, L('التقويم', 'Orthodontics')),
        body: const Empty(Icons.sentiment_satisfied_alt_rounded, 'مفيش حالة تقويم ليك لحد دلوقتي.'),
      );
    }
    final start = dt(c!['start_date']);
    final months = int.tryParse(txt(c!['months'])) ?? 18;
    // الشهر الحالي = عدد الشهور اللي عدت من البداية + ١، وبسقف عدد شهور الخطة.
    final now = DateTime.now();
    var monthNo = (now.year - start.year) * 12 + (now.month - start.month) + 1;
    if (monthNo < 1) monthNo = 1;
    if (monthNo > months) monthNo = months;
    final total = ch == null ? 0.0 : amt(ch!['amount']);
    final paid = ch == null ? 0.0 : amt(ch!['paid_amount']);
    final left = (total - paid) > 0 ? total - paid : 0.0;
    final monthly = amt(c!['monthly_amount']);
    final covered = plan?.covered ?? 0;
    final leftCount = plan == null ? 0 : (plan!.n - covered).clamp(0, plan!.n);
    final next = plan?.nextDue;

    Widget stat(String label, String value, Color col) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(color: col.withAlpha(22), borderRadius: BorderRadius.circular(14)),
            child: Column(children: [
              Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: col)),
              const SizedBox(height: 2),
              Text(label, style: TextStyle(fontSize: 10.5, color: kMuted, fontWeight: FontWeight.w700)),
            ]),
          ),
        );

    return Scaffold(
      appBar: pageBar(context, L('التقويم', 'Orthodontics')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 32), children: [
        // ١) هو فين في الخطة
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFFF3E8FF), borderRadius: BorderRadius.circular(999)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.sentiment_satisfied_alt_rounded, size: 14, color: Color(0xFF7C3AED)),
                  const SizedBox(width: 4),
                  Text(_kindName(txt(c!['kind'])), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Color(0xFF6D28D9))),
                ]),
              ),
              const Spacer(),
              Text(L('بدأت ', 'Started ') + fmtDay(start), style: TextStyle(fontSize: 11.5, color: kMuted)),
            ]),
            const SizedBox(height: 10),
            Text(L('الشهر $monthNo من $months', 'Month $monthNo of $months'),
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: kInk)),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: months == 0 ? 0 : (monthNo / months).clamp(0, 1).toDouble(),
                minHeight: 9,
                backgroundColor: kPrimary.withAlpha(24),
                valueColor: const AlwaysStoppedAnimation(Color(0xFF7C3AED)),
              ),
            ),
            if (next != null) ...[
              const SizedBox(height: 9),
              Row(children: [
                Icon(Icons.event_available_rounded, size: 14, color: kMuted),
                const SizedBox(width: 5),
                Text(L('الجلسة الجاية: ', 'Next visit: ') + fmtDay(next), style: TextStyle(fontSize: 12, color: kInk, fontWeight: FontWeight.w700)),
              ]),
            ],
            if (txt(c!['goal']).isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(txt(c!['goal']), style: TextStyle(fontSize: 11.5, color: kMuted, height: 1.5)),
            ],
          ]),
        ),
        const SizedBox(height: 10),
        // ٢) الفلوس
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.payments_rounded, size: 17, color: kPrimary),
              const SizedBox(width: 6),
              Text(L('الحساب', 'Money'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5, color: kInk)),
            ]),
            const SizedBox(height: 9),
            Row(children: [
              stat(L('الإجمالي', 'Total'), money(total), kPrimaryDark),
              stat(L('دفعت', 'Paid'), money(paid), const Color(0xFF16A34A)),
              stat(L('الباقي', 'Left'), money(left), const Color(0xFFDC2626)),
            ]),
            if (monthly > 0) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(color: const Color(0xFFF8F7FE), borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  const Icon(Icons.event_repeat_rounded, size: 15, color: kPrimaryDark),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                        L('القسط الشهري ${money(monthly)}', 'Monthly installment ${money(monthly)}') +
                            (leftCount > 0 ? L('  ·  باقي $leftCount قسط', '  ·  $leftCount left') : L('  ·  خلّصت الأقساط', '  ·  all paid')),
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kInk)),
                  ),
                ]),
              ),
            ],
          ]),
        ),
        // ٣) الأقساط
        if (plan != null) ...[
          const SectionTitle('الأقساط'),
          Panel(
            child: Column(children: [
              for (int k = 1; k <= plan!.n; k++)
                Builder(builder: (_) {
                  final d = plan!.due(k);
                  final isPaid = k <= covered;
                  final isNext = k == covered + 1;
                  final amount = k == plan!.n ? (plan!.total - plan!.down - plan!.monthly * (plan!.n - 1)) : plan!.monthly;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(children: [
                      Icon(isPaid ? Icons.check_circle_rounded : (isNext ? Icons.radio_button_checked_rounded : Icons.circle_outlined),
                          size: 16,
                          color: isPaid ? const Color(0xFF16A34A) : (isNext ? kPrimary : kMuted.withAlpha(120))),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(L('القسط $k', 'Installment $k') + '  ·  ' + fmtDay(d),
                            style: TextStyle(
                                fontSize: 12,
                                fontWeight: isNext ? FontWeight.w900 : FontWeight.w600,
                                color: isPaid ? kMuted : kInk)),
                      ),
                      Text(money(amount),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: isPaid ? kMuted : kInk)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: isPaid ? const Color(0xFFEAF7EF) : (isNext ? kPrimary.withAlpha(26) : const Color(0xFFF4F5F8)),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(isPaid ? L('مدفوع', 'Paid') : (isNext ? L('الجاي', 'Next') : L('لسه', 'Later')),
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                color: isPaid ? const Color(0xFF15803D) : (isNext ? kPrimaryDark : kMuted))),
                      ),
                    ]),
                  );
                }),
            ]),
          ),
        ],
        // ٤) الزيارات
        const SectionTitle('زيارات التقويم'),
        if (visits.isEmpty)
          const Empty(Icons.event_busy_outlined, 'مفيش زيارات تقويم مسجلة لسه.')
        else
          Panel(
            child: Column(children: [
              for (final v in visits)
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(top: 6, left: 6),
                      decoration: const BoxDecoration(color: Color(0xFF7C3AED), shape: BoxShape.circle),
                    ),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Text(fmtDay(v['visit_date']), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: kInk)),
                          const SizedBox(width: 8),
                          if (txt(v['step']).isNotEmpty)
                            Flexible(
                              child: Text(txt(v['step']),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11.5, color: kInk, fontWeight: FontWeight.w700)),
                            ),
                          const Spacer(),
                          if (amt(v['paid']) > 0)
                            Text(L('دفعت ', 'Paid ') + money(amt(v['paid'])),
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF15803D))),
                        ]),
                        if (txt(v['next_date']).isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(L('الجلسة اللي بعدها: ', 'Next: ') + fmtDay(dt(v['next_date'])),
                                style: TextStyle(fontSize: 10.5, color: kMuted)),
                          ),
                      ]),
                    ),
                  ]),
                ),
            ]),
          ),
        const SizedBox(height: 12),
        Text(L('الأرقام دي من ملفك في العيادة، ولو حابب تعدّل أي حاجة كلّم العيادة.', 'These numbers come from your clinic file. Ask the clinic for any change.'),
            textAlign: TextAlign.center, style: TextStyle(fontSize: 10.5, color: kMuted, height: 1.5)),
      ]),
    );
  }
}

/* مراحل العلاج لكل سن: treatment_plans (فيه tooth) + plan_sessions بتاعته. */
class ToothStages extends StatefulWidget {
  final String patientId;
  final List<String> teeth;
  const ToothStages({super.key, required this.patientId, required this.teeth});
  @override
  State<ToothStages> createState() => _ToothStagesState();
}

class _ToothStagesState extends State<ToothStages> {
  List<dynamic> plans = [];
  bool loading = true;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = List<dynamic>.from(await sb
          .from('treatment_plans')
          .select('id, title, tooth, status, total, created_at, plan_sessions(id, session_no, title, done, scheduled_on, amount)')
          .eq('patient_id', widget.patientId)
          .order('created_at', ascending: false));
      if (!mounted) return;
      setState(() {
        plans = rows;
        loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        failed = true;
        loading = false;
      });
    }
  }

  /* الشريحة بتتكبس: تعلّم الجلسة خلصت (done + done_at) وتتحفظ، والدوس تاني يشيلها.
     العلامة بتتقلب على الشاشة فوراً، ولو الحفظ فشل بترجع زي ما كانت. */
  Future<void> _toggleSession(dynamic raw) async {
    if (raw is! Map) return;
    final m = raw; // نفس الخريطة اللي في القائمة: التغيير بيبان على طول
    final id = txt(m['id']);
    if (id.isEmpty) return;
    final next = m['done'] != true;
    final at = DateTime.now().toUtc().toIso8601String();
    setState(() {
      m['done'] = next;
      m['done_at'] = next ? at : null;
    });
    try {
      await sb.from('plan_sessions').update({'done': next, 'done_at': next ? at : null}).eq('id', id);
      if (!mounted) return;
      final price = amt(m['amount']);
      if (next && price > 0) {
        // الجلسة ليها سعر: مبنحسبش فلوس لوحدنا. التسجيل من شاشة الخطة.
        toast(context, L('الجلسة اتعلّمت خلصت ✓ — سجّل المدفوع من شاشة الخطة.', 'Session marked done ✓ — record the payment from the plan screen.'));
      } else {
        toast(context, next ? L('الجلسة اتعلّمت خلصت ✓', 'Session marked done ✓') : L('العلامة اتشالت', 'Mark removed'));
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        m['done'] = !next;
        m['done_at'] = next ? null : at;
      });
      toast(context, L('مقدرتش أحفظ. جرّب تاني.', 'Could not save. Try again.'));
    }
  }

  Widget _sessionChip(dynamic s) {
    final m = s is Map ? s : const <String, dynamic>{};
    final done = m['done'] == true;
    final title = txt(m['title']);
    final label = title.isNotEmpty ? title : 'جلسة ${txt(m['session_no'])}';
    return InkWell(
      onTap: txt(m['id']).isEmpty ? null : () => _toggleSession(s),
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 4, 9, 4),
        decoration: BoxDecoration(
          color: done ? const Color(0xFFEAF7EF) : const Color(0xFFF4F5F8),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: done ? const Color(0xFFBBE5C9) : kLine),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
              size: 13, color: done ? const Color(0xFF16A34A) : kMuted),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 11, color: done ? const Color(0xFF15803D) : kInk, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }

  Widget _planTile(Map p) {
    final ss = ((p['plan_sessions'] as List?) ?? const []);
    final done = ss.where((s) => s is Map && s['done'] == true).length;
    final active = txt(p['status']) == 'active';
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFF8F7FE) : const Color(0xFFFBFCFE),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: active ? kPrimary.withAlpha(80) : kLine),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text(txt(p['title']), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: kInk))),
          if (ss.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(color: kPrimary.withAlpha(22), borderRadius: BorderRadius.circular(999)),
              child: Text('$done/${ss.length}', style: TextStyle(fontSize: 11, color: kPrimaryDark, fontWeight: FontWeight.w900)),
            ),
        ]),
        if (ss.isNotEmpty) ...[
          const SizedBox(height: 5),
          Wrap(spacing: 5, runSpacing: 5, children: [
            for (final s in ss) _sessionChip(s),
          ]),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: 8),
          mat.Text(L('بيحمّل المراحل…', 'Loading stages…'), style: TextStyle(fontSize: 11.5, color: kMuted)),
        ]),
      );
    }
    if (failed) {
      return mat.Text(L('مش قادر أقرا خطط العلاج دلوقتي.', 'Could not read treatment plans right now.'),
          style: TextStyle(fontSize: 11.5, color: kMuted));
    }
    // كل خططة ليها سن -> مجموعة بالسن. أسنان السطور الأول، وبعدين أي سن عنده خطة شغالة.
    final byTooth = <String, List<Map>>{};
    for (final p in plans) {
      if (p is! Map) continue;
      final t = txt(p['tooth']);
      // خطة من غير سن (حالة عامة): مفتاحها عنوانها، وبتتعرض زي أي خطة.
      final key = t.isEmpty ? ('gen:' + txt(p['title'])) : t;
      byTooth.putIfAbsent(key, () => <Map>[]).add(Map<String, dynamic>.from(p));
    }
    final order = <String>[];
    for (final t in widget.teeth) {
      if (byTooth.containsKey(t) && !order.contains(t)) order.add(t);
    }
    final rest = byTooth.keys.where((t) => !order.contains(t) && byTooth[t]!.any((p) => txt(p['status']) == 'active')).toList()
      ..sort((a, b) {
        final ga = a.startsWith('gen:'), gb = b.startsWith('gen:');
        if (ga != gb) return ga ? 1 : -1; // الخطط العامة في الآخر
        final ia = kAllFdi.indexOf(a), ib = kAllFdi.indexOf(b);
        return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
      });
    order.addAll(rest);
    if (order.isEmpty) {
      return mat.Text(
          L('مفيش خطط علاج مسجّلة لأسنان الكشف ده. لو محتاج مرحلة، افتح «خطة علاج لهذا السن» من صفحة الأسنان.',
              'No treatment plans recorded for these teeth. If you need a stage, open “Plan for this tooth” from the tooth chart.'),
          style: TextStyle(fontSize: 11.5, color: kMuted, height: 1.5));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final t in order)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: kPrimary.withAlpha(26), borderRadius: BorderRadius.circular(8)),
                child: Text(t.startsWith('gen:') ? L('من غير سن', 'No tooth') : 'سن $t',
                    style: TextStyle(fontSize: 11.5, color: kPrimaryDark, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 7),
              Expanded(
                  child: Text(t.startsWith('gen:') ? t.substring(4) : toothName(t),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: kMuted))),
            ]),
            const SizedBox(height: 5),
            for (final p in byTooth[t]!) _planTile(p),
          ]),
        ),
    ]);
  }
}

class AddVisit extends StatefulWidget {
  final String clinicId, patientId, patientName;
  final String? appointmentId;
  // "زيارة بالشارت": the tooth chart sits on top of the same visit form.
  final bool withChart;
  const AddVisit({super.key, required this.clinicId, required this.patientId, required this.patientName, this.appointmentId, this.withChart = false});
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
  Timer? draftTimer;
  bool saved = false;
  bool restored = false;
  bool _diagSeeded = false;
  // النص اللي الجدول كتبه في «تشخيص الزيارة» بنفسه (سطور من غير سن).
  String _autoDiag = '';
  // تشخيص اليوم لكل سن (سن -> نص). بيندمج في visit_teeth.note وقت الحفظ.
  final Map<String, String> diagNotes = {};
  final Map<String, bool> diagTreated = {}; // سن -> خلصت
  List<Map<String, dynamic>> diagPlans = []; // الخطط وأيامها (سن أو من غير سن)

  // التشخيص بيتولد من حالات الشارت — كل سن بيتكتب في حالته، والدكتور يعدله براحته.
  static const List<String> _diagOrder = ['cavity', 'root_canal', 'extraction', 'filling', 'crown', 'implant', 'missing'];

  Future<void> seedDiagnosisFromChart() async {
    if (!widget.withChart || _diagSeeded) return;
    _diagSeeded = true;
    try {
      final cached = gDiagCache[widget.patientId];
      final text = cached ?? await chartDiagnosis(widget.patientId);
      if (cached == null) gDiagCache[widget.patientId] = text;
      if (text.isEmpty || !mounted) return;
      if (diagnosis.text.trim().isEmpty) {
        setState(() => diagnosis.text = text);
        saveDraft();
      }
    } catch (_) {}
  }

  String get dkey => 'visit_draft|' + widget.patientId + '|' + (widget.appointmentId ?? '');

  String snap() => jsonEncode({
        'c': complaint.text,
        'd': diagnosis.text,
        'n': notes.text,
        'p': priv.text,
        'f': fee.text,
        'pn': paidNow.text,
        'fs': followUpSlot,
        'm': [for (final m in meds) {'a': m.medicine.text, 'b': m.dose.text, 'c': m.freq.text, 'd': m.duration.text, 'e': m.note.text, 't': m.times}],
        'x': [for (final x in extras) {'a': x.title.text, 'b': x.amount.text}],
      });

  bool hasContent() {
    if ([complaint, diagnosis, notes, priv, paidNow].any((c) => c.text.trim().isNotEmpty)) return true;
    if (meds.any((m) => m.medicine.text.trim().isNotEmpty || m.dose.text.trim().isNotEmpty || m.freq.text.trim().isNotEmpty || m.duration.text.trim().isNotEmpty)) return true;
    if (extras.any((x) => x.title.text.trim().isNotEmpty || x.amount.text.trim().isNotEmpty)) return true;
    return followUpSlot != null;
  }

  void saveDraft() {
    if (saved) return;
    if (!hasContent()) {
      gVisitDrafts.remove(dkey);
      lsDel(dkey);
      return;
    }
    final s = snap();
    if (gVisitDrafts[dkey] == s) return;
    gVisitDrafts[dkey] = s;
    lsSet(dkey, s);
  }

  void restoreDraft() {
    final s = gVisitDrafts[dkey] ?? lsGet(dkey);
    if (s == null || s.isEmpty) return;
    try {
      final m = jsonDecode(s) as Map;
      complaint.text = txt(m['c']);
      diagnosis.text = txt(m['d']);
      notes.text = txt(m['n']);
      priv.text = txt(m['p']);
      if (txt(m['f']).isNotEmpty) fee.text = txt(m['f']);
      paidNow.text = txt(m['pn']);
      if (m['fs'] != null) {
        followUpSlot = txt(m['fs']);
        followUp = DateTime.tryParse(followUpSlot!);
      }
      final ml = (m['m'] as List?) ?? [];
      if (ml.isNotEmpty) {
        meds.clear();
        for (final e in ml) {
          final md = _Med();
          md.medicine.text = txt(e['a']);
          md.dose.text = txt(e['b']);
          md.freq.text = txt(e['c']);
          md.duration.text = txt(e['d']);
          md.note.text = txt(e['e']);
          md.times = [for (final x in (e['t'] as List? ?? [])) x.toString()];
          meds.add(md);
        }
      }
      for (final e in (m['x'] as List? ?? [])) {
        final ex = _Ex();
        ex.title.text = txt(e['a']);
        ex.amount.text = txt(e['b']);
        extras.add(ex);
      }
      restored = hasContent();
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    restoreDraft();
    Future.microtask(seedDiagnosisFromChart);
    draftTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (gAppVisible) saveDraft();
    });
    if (restored) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) toast(context, L('رجّعنا اللي كنت كاتبه ✍️', 'Restored what you had typed ✍️'));
      });
    }
  }

  @override
  void dispose() {
    draftTimer?.cancel();
    saveDraft();
    super.dispose();
  }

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
        // الوقت بيتحفظ كامل: isoDate كانت بترمي الساعة فيبقى الميعاد ١٢ بالليل.
        'follow_up_date': followUp == null ? null : followUp!.toUtc().toIso8601String(),
        'fee': double.tryParse(fee.text.trim().replaceAll(',', '.')) ?? 0,
        /* زي ما هو مطلوب: حفظ الكشف بيسجله مدفوع بالكامل بسعر الكشف لو خانة
           «المدفوع فعلا» فاضية — مفيش كتابة يدوية مطلوبة. */
        'paid': (double.tryParse(paidNow.text.trim().replaceAll(',', '.')) ?? (double.tryParse(fee.text.trim().replaceAll(',', '.')) ?? 0)) >= (double.tryParse(fee.text.trim().replaceAll(',', '.')) ?? 0),
        'paid_amount': double.tryParse(paidNow.text.trim().replaceAll(',', '.')) ?? (double.tryParse(fee.text.trim().replaceAll(',', '.')) ?? 0),
      }).select('id').single();
      gLastFee = fee.text.trim();
      // سجل أسنان الزيارة: زيارة + سن + حالة + شكوى/ملاحظة/خطة
      try {
        final vid = v['id'];
        final byTooth = <String, Map<String, dynamic>>{
          for (final t in gChartTeeth) (t['tooth'] ?? '').toString(): t
        };
        const allFdi = [
          '18', '17', '16', '15', '14', '13', '12', '11', '21', '22', '23', '24', '25', '26', '27', '28',
          '48', '47', '46', '45', '44', '43', '42', '41', '31', '32', '33', '34', '35', '36', '37', '38'
        ];
        // الزيارة بتتسجل بكل الأسنان: اللي اتفحص بحالته، واللي مش متلمس = سليم
        final rows = <Map<String, dynamic>>[
          if (widget.withChart)
            for (final f in allFdi) byTooth[f] ?? {'tooth': f, 'status': 'healthy'}
          else
            ...gChartTeeth,
        ];
        // تشخيص اليوم: كل سن في صفه -> visit_teeth.note
        if (diagNotes.isNotEmpty) {
          final dn = {for (final e in diagNotes.entries) if (e.value.trim().isNotEmpty) e.key: e.value.trim()};
          for (var i = 0; i < rows.length; i++) {
            final t = (rows[i]['tooth'] ?? '').toString();
            if (dn.containsKey(t)) rows[i] = {...rows[i], 'note': dn[t]};
          }
          final present = rows.map((r) => (r['tooth'] ?? '').toString()).toSet();
          for (final e in dn.entries) {
            if (present.contains(e.key)) continue;
            rows.add({'tooth': e.key, 'status': 'healthy', 'note': e.value});
          }
        }
        if (vid != null && rows.isNotEmpty) {
          final payload = <Map<String, dynamic>>[
            for (final t in rows)
              {
                'visit_id': vid,
                'clinic_id': widget.clinicId,
                'patient_id': widget.patientId,
                'tooth': (t['tooth'] ?? '').toString(),
                'status': (t['status'] ?? 'healthy').toString(),
                'complaint': (t['complaint'] ?? '').toString().trim().isEmpty ? null : t['complaint'],
                'note': (t['note'] ?? '').toString().trim().isEmpty ? null : t['note'],
                'plan': (t['plan'] ?? '').toString().trim().isEmpty ? null : t['plan'],
                if (diagTreated[(t['tooth'] ?? '').toString()] != null) 'treated': diagTreated[(t['tooth'] ?? '').toString()],
              }
          ];
          // لو عمود treated مش موجود في قاعدة البيانات، الكتابة كلها كانت هتقع
          // وبالتالي أسنان النهاردة بتضيع. فبنجرّب بالعمود، ولو اترفض نكتب من غيره.
          try {
            await sb.from('visit_teeth').insert(payload);
          } catch (_) {
            await sb.from('visit_teeth').insert([
              for (final m in payload) ({for (final e in m.entries) if (e.key != 'treated') e.key: e.value}),
            ]);
          }
        }
        gChartTeeth = [];
      } catch (_) {}
      // خطط الأسنان اللي لسه ماتعالجتش: خطة لكل سن + أيامها (المراحل)
      try {
        for (final plan in diagPlans) {
          final toothKey = plan['tooth'] == null ? null : txt(plan['tooth']);
          final days = (plan['days'] is List) ? List<dynamic>.from(plan['days'] as List) : <dynamic>[];
          if (days.isEmpty) continue;
          final pl = await sb.from('treatment_plans').insert({
            'clinic_id': widget.clinicId,
            'patient_id': widget.patientId,
            'title': txt(plan['title']),
            'tooth': toothKey,
            'total': 0,
          }).select('id').single();
          final planId = txt(pl['id']);
          if (planId.isEmpty) continue;
          await sb.from('plan_sessions').insert([
            for (var i = 0; i < days.length; i++)
              {
                'plan_id': planId,
                'clinic_id': widget.clinicId,
                'patient_id': widget.patientId,
                'session_no': i + 1,
                'title': txt(days[i]),
                'amount': 0,
              }
          ]);
        }
      } catch (_) {}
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
                'slot_notes': m.slotNotes(),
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
          // بنبعت الوقت كامل مع فرق التوقيت، مش تاريخ بس.
          final wantIso = fullLocalIso(followUpSlot!) ?? followUpSlot!;
          final want = DateTime.tryParse(wantIso);
          final aid = txt(await sb.rpc('doctor_book_appointment', params: {
            'p_clinic': widget.clinicId,
            'p_doctor': me,
            'p_patient': widget.patientId,
            'p_start': wantIso,
            'p_kind': 'followup',
            'p_reason': 'متابعة',
          }));
          /* لو الحجز حفظ الساعة 12 بالليل بدل الوقت اللي الدكتور اختاره، بنصلّحها
             على طول: إعادة جدولة بنفس الوقت، ولو مااتظبطتش، تعديل مباشر على الموعد.
             وبعد كل خطوة بنقرا الموعد من السيرفر عشان نتأكد. */
          var got = await apptStartOf(aid);
          var fixed = got != null && want != null && got.difference(want).inMinutes.abs() <= 1;
          if (!fixed && aid.isNotEmpty && want != null) {
            try {
              await sb.rpc('doctor_reschedule_appointment', params: {'p_appt': aid, 'p_start': wantIso});
            } catch (_) {}
            got = await apptStartOf(aid);
            fixed = got != null && got.difference(want).inMinutes.abs() <= 1;
            if (!fixed) {
              try {
                await sb.from('appointments').update({'starts_at': wantIso}).eq('id', aid);
              } catch (_) {}
              got = await apptStartOf(aid);
              fixed = got != null && got.difference(want).inMinutes.abs() <= 1;
            }
          }
          if (mounted) {
            if (fixed) {
              toast(context, 'ميعاد المتابعة اتحجز ' + fmtFull(wantIso) + ' ✅');
            } else {
              toast(context, 'الميعاد اتحجز بس الساعة اتحفظت ' +
                  (got == null ? 'مش معروفة' : fmtTime(got)) +
                  ' بدل ' + (want == null ? followUpSlot! : fmtTime(want)) +
                  '. محتاج تعريف دالة الحجز عشان يتصلح من الأصل.');
            }
          }
        } catch (e) {
          if (mounted) toast(context, 'اتحفظ الكشف لكن حجز المتابعة مااتمش: ' + e.toString());
        }
      }
      if (widget.appointmentId != null) {
        await sb.from('appointments').update({'status': 'completed'}).eq('id', widget.appointmentId!);
      }
      saved = true;
      gVisitDrafts.remove(dkey);
      lsDel(dkey);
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

  // mic: true = زرار ميكروفون جوه الخانة نفسها، بيكتب اللي بتقوله فيها.
  Widget field(TextEditingController c, String l, IconData icon, {int lines = 1, bool mic = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          minLines: lines,
          maxLines: lines + 2,
          decoration: deco(l, icon).copyWith(suffixIcon: mic && kIsWeb ? MicButton(controller: c) : null),
        ),
      );

  @override
   Widget build(BuildContext context) {
     // السكرتيرة ملهاش دعوة بالكشف ولا بالشارت ولا بالتقويم.
     if (gStaffMode) return const StaffBlocked();
     return _buildPage(context);
   }
   
  /* سطور تشخيص اليوم: نفس الجدول اللي تحت الشارت، ومعروض في كل شاشة كشف. */
  Widget _diagTable() => ToothDiagTable(
        notes: diagNotes,
        patientId: widget.patientId,
        onChanged: (m) => setState(() {
          diagNotes
            ..clear()
            ..addAll(m);
        }),
        // السطر اللي من غير سن ملهوش مكان في visit_teeth: بيتكتب في
        // «تشخيص عام للزيارة». بنستبدل اللي كتبناه إحنا بس، ومش بنلمس
        // أي حاجة الدكتور كتبها بإيده.
        onTreated: (m) => setState(() {
          diagTreated
            ..clear()
            ..addAll(m);
        }),
        onPlans: (m) => setState(() {
          diagPlans
            ..clear()
            ..addAll(m);
        }),
        onToothless: (list) {
          final v = list.join(' · ');
          if (v == _autoDiag) return;
          final cur = diagnosis.text.trim();
          if (cur.isEmpty || cur == _autoDiag) {
            diagnosis.text = v;
          } else if (_autoDiag.isNotEmpty && cur.endsWith(_autoDiag)) {
            final head = cur.substring(0, cur.length - _autoDiag.length).trim();
            diagnosis.text = (head.isEmpty ? v : (v.isEmpty ? head : head + ' · ' + v)).trim();
          } else if (v.isNotEmpty) {
            diagnosis.text = cur + ' · ' + v;
          }
          _autoDiag = v;
          saveDraft();
        },
      );

   Widget _buildPage(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text('كشف: ' + widget.patientName, style: const TextStyle(fontWeight: FontWeight.w800)),
          backgroundColor: Colors.transparent,
          foregroundColor: kInk,
          elevation: 0,
          scrolledUnderElevation: 0,
          actions: [
            IconButton(
              tooltip: 'استهلك من المخزون',
              icon: const Icon(Icons.inventory_2_outlined),
              onPressed: () => consumeStockQuick(context, widget.clinicId,
                  patientName: widget.patientName, appointmentId: widget.appointmentId),
            ),
          ],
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
          if (widget.withChart) ...[
            const SectionTitle('خريطة الأسنان'),
            LayoutBuilder(builder: (context, lc) {
              final chart = ChartBlock(clinicId: widget.clinicId, patientId: widget.patientId, patient: {'id': widget.patientId, 'full_name': widget.patientName});
              // اللاب: الجدول جنب الشارت. الموبايل: الجدول تحت الشارت.
              if (lc.maxWidth >= 1000 && !gPhoneScreen) {
                return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: chart),
                  const SizedBox(width: 16),
                  SizedBox(width: 440, child: _diagTable()),
                ]);
              }
              return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [chart, const SizedBox(height: 12), _diagTable()]);
            }),
            const SectionTitle('التفاصيل'),
          ] else ...[
            PatientQuickRow(key: ValueKey('vqr' + widget.patientId), clinicId: widget.clinicId, patientId: widget.patientId),
            IntakeCard(key: ValueKey('vic' + widget.patientId), clinicId: widget.clinicId, patientId: widget.patientId),
            /* تشخيص اليوم بيتعرض في كل شاشة كشف — بالشارت أو من غيره.
               ده اللي كان ناقص لما الدكتور يبدأ الكشف من زرار «ابدأ الكشف». */
            const SectionTitle('تشخيص اليوم'),
            _diagTable(),
            const SectionTitle('التفاصيل'),
          ],
          Panel(
            child: Column(children: [
              field(complaint, 'الشكوى', Icons.sick_outlined, lines: 2, mic: true),
              field(diagnosis, 'تشخيص عام للزيارة (اختياري)', Icons.fact_check_outlined, lines: 1, mic: true),
              field(notes, 'ملاحظات (المريض يشوفها)', Icons.notes_rounded, lines: 2, mic: true),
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
              if (widget.patientId.isNotEmpty) NextSessions(patientId: widget.patientId),
            ]),
          ),
          const SectionTitle('الحساب'),
          Panel(
            child: Column(children: [
              TextField(
                controller: fee,
                keyboardType: TextInputType.number,
                decoration: deco('سعر الكشف (جنيه)', Icons.payments_outlined).copyWith(
                  suffixIcon: IconButton(
                    tooltip: L('الأسعار', 'Prices'),
                    icon: const Icon(Icons.price_change_rounded, color: kPrimary),
                    onPressed: () async {
                      final r = await pickProcedure(context, widget.clinicId);
                      if (r != null) setState(() => fee.text = amt(r['price']) == amt(r['price']).roundToDouble() ? amt(r['price']).toStringAsFixed(0) : amt(r['price']).toString());
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(controller: paidNow, keyboardType: TextInputType.number, decoration: deco('المدفوع فعلا (سيبه فاضي = دفع كامل)', Icons.price_check_rounded)),
              Padding(padding: EdgeInsets.only(top: 6), child: Text('لو دفع أقل، الباقي بيتسجل عليه ديون للمريض.', style: TextStyle(color: kMuted, fontSize: 12.5))),
              const SizedBox(height: 10),
              for (int k = 0; k < extras.length; k++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Expanded(
                        flex: 3,
                        child: TextField(
                          controller: extras[k].title,
                          decoration: deco('عملية / رسوم إضافية', Icons.medical_services_outlined).copyWith(
                            suffixIcon: IconButton(
                              tooltip: L('الأسعار', 'Prices'),
                              icon: const Icon(Icons.price_change_rounded, color: kPrimary),
                              onPressed: () async {
                                final r = await pickProcedure(context, widget.clinicId);
                                if (r != null) {
                                  setState(() {
                                    extras[k].title.text = txt(r['name']);
                                    extras[k].amount.text = amt(r['price']) == amt(r['price']).roundToDouble() ? amt(r['price']).toStringAsFixed(0) : amt(r['price']).toString();
                                  });
                                }
                              },
                            ),
                          ),
                        ),
                      ),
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
                  DoseTimes(meds[k], clinicId: widget.clinicId, key: ObjectKey(meds[k])),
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
                      Text('حجز المتابعة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: kInk)),
                      const SizedBox(height: 4),
                      Text('اليوم مضبوط على بعد 5 أيام، وممكن تغيّره', style: TextStyle(color: kMuted)),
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
                          if (list.isEmpty) return Padding(padding: EdgeInsets.all(12), child: Text('مفيش مواعيد فاضية في اليوم ده، اختار يوم تاني', style: TextStyle(color: kMuted)));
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
  final TextEditingController controller;
  final String label;
  final String clinicId;
  const MedNoteField({super.key, required this.controller, required this.label, required this.clinicId});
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
                        widget.controller.text = txt(t['text']);
                        Navigator.pop(ctx);
                      },
                    ),
                ]),
        ),
      ),
    );
  }

  Future<void> savePhrase() async {
    final s = widget.controller.text.trim();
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
            controller: widget.controller,
            decoration: deco(widget.label, Icons.message_outlined),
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
  bool? mustChange;
  // تاب «تقويمي» بيظهر بس لو المريض عنده حالة تقويم.
  bool hasOrtho = false;
  bool orthoFailed = false; // الاستعلام فشل: بنقول للمريض، مش بنخفي في السكوت
  String myPatientId = '';
  @override
  void initState() {
    super.initState();
    loadMustChange();
    loadOrtho();
    reg = _registerPatient();
    reg.then((_) {
      Future.delayed(const Duration(milliseconds: 900), () {
        if (mounted) maybeAskPush(context);
      });
    }).catchError((_) {});
  }

  // هل المريض ده عنده حالة تقويم؟ لو أيوه بيظهر له تاب «تقويمي».
  Future<void> loadOrtho() async {
    try {
      final uid = sb.auth.currentUser?.id;
      if (uid == null) return;
      final clinicId = txt(widget.clinic['id']);
      // limit(1) مش maybeSingle: لو الحساب عنده أكتر من صف مريض، maybeSingle بيرمي
      // error و«جرّب تاني» هيفضل يرمي نفس الخطأ. بناخد أول صف في العيادة دي.
      final rows = List<dynamic>.from(await sb
          .from('patients')
          .select('id')
          .eq('clinic_id', clinicId)
          .eq('user_id', uid)
          .limit(1));
      final pid = rows.isEmpty ? '' : txt(rows.first['id']);
      if (pid.isEmpty) return;
      final cs = List<dynamic>.from(await sb
          .from('ortho_cases')
          .select('id')
          .eq('patient_id', pid)
          .eq('clinic_id', clinicId)
          .limit(1));
      if (!mounted) return;
      setState(() {
        myPatientId = pid;
        hasOrtho = cs.isNotEmpty;
        orthoFailed = false;
      });
    } catch (_) {
      // فشل قراءة: التاب مايظهرش، بس بنقول للمريض إن فيه حاجة مش قادرة تحمّل.
      if (!mounted) return;
      setState(() => orthoFailed = true);
    }
  }

  /* تسجيل حساب مريض: مفيش أي قراءة ومفيش أي إدخال احتياطي من التطبيق.
     بننادي الدالة على السيرفر، ولو رجعت unique violation (23505) معناها فيه ملف
     بنفس الرقم خلاص: الحساب بيفضل مش مربوط، والرئيسية بتقول للمريض يكلّم العيادة. */
  Future<dynamic> _registerPatient() async {
    final m = sb.auth.currentUser?.userMetadata ?? {};
    try {
      return await sb.rpc('register_as_patient', params: {
        'p_clinic': widget.clinic['id'],
        'p_name': m['full_name'] ?? '',
        'p_phone': m['phone'] ?? '',
      });
    } catch (e) {
      if (isDupErr(e)) return 'existing_file';
      return 'register_failed';
    }
  }

  // أول دخول: المريض لازم يغيّر الباسورد اللي اتعمله.
  Future<void> loadMustChange() async {
    try {
      final uid = sb.auth.currentUser?.id;
      if (uid == null) return;
      /* limit(1) مش maybeSingle: الحساب ممكن يكون عنده ملف في أكتر من عيادة،
         وmaybeSingle بيرمي error وبيخلّي تنبيه «غيّر باسوردك» يسقط في السكوت.
         بنقرا صف العيادة اللي بيتصفحها بس. */
      final rows = List<dynamic>.from(await sb
          .from('patients')
          .select('must_change_password')
          .eq('clinic_id', txt(widget.clinic['id']))
          .eq('user_id', uid)
          .order('created_at', ascending: true)
          .limit(1));
      final row = rows.isEmpty ? null : rows.first;
      if (mounted) setState(() => mustChange = row != null && row['must_change_password'] == true);
    } catch (_) {
      if (mounted) setState(() => mustChange = false);
    }
  }

  Widget _orthoBanner() => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
        color: const Color(0xFFFFF7ED),
        child: Row(children: [
          const Icon(Icons.sync_problem_rounded, size: 18, color: kAmber),
          const SizedBox(width: 8),
          Expanded(
            child: Text(L('مش قادرين نحمّل بيانات التقويم دلوقتي.', 'We could not load your orthodontic data right now.'),
                style: TextStyle(fontSize: 12.5, color: kInk, fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () {
              // بنشيل البانر وبنعيد المحاولة
              setState(() {
                orthoFailed = false;
                hasOrtho = false;
              });
              loadOrtho();
            },
            child: Text(L('جرّب تاني', 'Retry')),
          ),
        ]),
      );

  Widget _pwBanner() => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        color: const Color(0xFFFFF4E5),
        child: Row(children: [
          const Icon(Icons.lock_reset_rounded, color: Color(0xFFB45309)),
          const SizedBox(width: 10),
          Expanded(
            child: mat.Text(
              L('غيّر باسوردك الأول عشان حسابك يبقى آمن.', 'Change your password first to keep your account safe.'),
              style: const TextStyle(color: Color(0xFF92400E), fontSize: 13, fontWeight: FontWeight.w700, height: 1.4),
            ),
          ),
          TextButton(
            onPressed: () async {
              final done = await changeMyPassword(context);
              if (done && mounted) {
                setState(() => mustChange = false);
                toast(context, L('تم تغيير الباسورد ✅', 'Password changed ✅'));
              }
            },
            child: mat.Text(L('تغيير', 'Change'), style: const TextStyle(color: Color(0xFF92400E), fontWeight: FontWeight.w900)),
          ),
        ]),
      );

  /* شريط العيادة: اسم العيادة اللي بيتصفحها + تبديل.
     بيظهر بس لو الحساب عنده أكتر من عيادة — مفيش زحمة لحساب عيادة واحدة. */
  Widget _clinicBar(BuildContext context) => InkWell(
        onTap: _pickClinic,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          color: kSoft,
          child: Row(children: [
            const Icon(Icons.storefront_rounded, size: 16, color: kPrimaryDark),
            const SizedBox(width: 6),
            Expanded(
              child: mat.Text(txt(widget.clinic['name']),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: kPrimaryDark)),
            ),
            mat.Text('تبديل العيادة', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: kPrimaryDark)),
          ]),
        ),
      );

  Future<void> _pickClinic() async {
    final cur = txt(widget.clinic['id']);
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: kSoft,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            mat.Text('اختار العيادة', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: kInk)),
            const SizedBox(height: 10),
            for (final c in gMyClinics)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  onTap: () => Navigator.pop(ctx, txt(c['id'])),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    Icon(txt(c['id']) == cur ? Icons.check_circle_rounded : Icons.storefront_rounded,
                        color: txt(c['id']) == cur ? kPrimary : kMuted, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: mat.Text(txt(c['name']), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kInk))),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    );
    if (picked == null || picked.isEmpty) return;
    setViewClinic(picked);
    gClinicSwitch.value++;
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
            if (hasOrtho) PatientOrthoPage(clinicId: txt(widget.clinic['id']), patientId: myPatientId),
          ];
          // لو التاب اختفى والشاشة مفتوحة عليه، بنرجع لأول تاب.
          if (i >= pages.length) i = 0;
          return Scaffold(
            body: Column(children: [
              if (gMyClinics.length > 1) _clinicBar(context),
              if (mustChange == true) _pwBanner(),
              if (orthoFailed) _orthoBanner(),
              Expanded(child: pages[i]),
            ]),
            bottomNavigationBar: NotchNav(
              index: i,
              onTap: (v) => setState(() => i = v),
              items: [
                const NavItem(Icons.home_rounded, 'الرئيسية'),
                const NavItem(Icons.add_circle_rounded, 'احجز'),
                const NavItem(Icons.event_rounded, 'مواعيدي'),
                const NavItem(Icons.history_rounded, 'سجلي'),
                if (hasOrtho) const NavItem(Icons.sentiment_satisfied_alt_rounded, 'تقويمي'),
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
  static bool askedIntake = false;
  @override
  void initState() {
    super.initState();
    f = load();
    WidgetsBinding.instance.addPostFrameCallback((_) => askIntakeOnce());
    // كل فتحة للتطبيق: نعيد جدولة إشعارات الموبايل من بيانات السيرفر.
    WidgetsBinding.instance.addPostFrameCallback((_) => syncLocalNotifications());
  }

  // First open: if the medical intake is still empty, ask for it right away (once per app run).
  Future<void> askIntakeOnce() async {
    if (askedIntake) return;
    askedIntake = true;
    try {
      final me = await myPatientRow(widget.clinic['id'].toString());
      if (me == null) return;
      final row = await sb.from('patient_intake').select('id').eq('patient_id', me['id']).maybeSingle();
      if (row != null || !mounted) return;
      final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => IntakeFormPage(clinicId: widget.clinic['id'].toString(), patientId: me['id'].toString())));
      if (ok == true && mounted) toast(context, L('اتحفظت بياناتك الطبية ✅', 'Medical info saved ✅'));
    } catch (_) {}
  }

  Future<Map<String, dynamic>> load() async {
    final now = DateTime.now().toUtc().toIso8601String();
    // مريض واحد بس: «ميعادي الجاي» و«آخر زيارة» بتاعته هو، مش أول صف في العيادة.
    final me = await myPatientRow(widget.clinic['id'].toString());
    final pid = me == null ? '' : txt(me['id']);
    if (pid.isEmpty) {
      return {'next': <dynamic>[], 'last': <dynamic>[]}; // مش مربوط: مفيش بيانات تتعرض
    }
    final next = await sb.from('appointments').select().eq('status', 'booked').eq('patient_id', pid).gte('starts_at', now).order('starts_at').limit(1);
    final last = await sb.from('visits').select('*, prescription_items(*)').eq('patient_id', pid).order('visit_date', ascending: false).limit(1);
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
              boxShadow: const [BoxShadow(color: Color(0x146C5CE7), blurRadius: 14, offset: Offset(0, 5))],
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
          extra: RoundBtn(Icons.settings_rounded, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PatientSettingsPage())), tooltip: L('الإعدادات', 'Settings')),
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
                  mat.Text(L('أهلاً', 'Hello'), style: TextStyle(fontSize: 26, color: kInk, fontWeight: FontWeight.w300)),
                  mat.Text(first.isEmpty ? '👋' : first + ' 👋', style: TextStyle(fontSize: 30, color: kInk, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  Row(children: [
                    chip(Icons.add_rounded, 'احجز ميعاد', widget.goBook, primary: true),
                    const SizedBox(width: 10),
                    chip(Icons.event_rounded, 'مواعيدي', widget.goAppts),
                    const SizedBox(width: 10),
                    chip(Icons.history_rounded, 'زياراتي', widget.goVisits),
                  ]),
                  PatientIntakeTile(clinicId: widget.clinic['id'].toString()),
                  const SectionTitle('ميعادك الجاي'),
                  if (next.isEmpty)
                    Panel(child: Text('مفيش ميعاد محجوز. اضغط احجز ميعاد.', style: TextStyle(color: kMuted)))
                  else
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.topRight, end: Alignment.bottomLeft),
                        boxShadow: const [BoxShadow(color: Color(0x336C5CE7), blurRadius: 18, offset: Offset(0, 8))],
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
                          mat.Text(doctorName(c), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: kInk)),
                          mat.Text(doctorSpecialty(c), style: TextStyle(color: kMuted, fontSize: 13)),
                          mat.Text(clinicName(c), style: const TextStyle(color: kPrimary, fontSize: 12.5, fontWeight: FontWeight.w600)),
                        ]),
                      ),
                      Icon(Icons.chevron_left_rounded, color: kMuted),
                    ]),
                  ),
                  const SectionTitle('آخر زيارة'),
                  if (last.isEmpty) Panel(child: Text('لسه مفيش زيارات متسجلة.', style: TextStyle(color: kMuted))) else VisitCard(v: last.first, patientName: name),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}

// ===== بند ٢: اختيار المريض قبل ما الدكتور يحجز ميعاد متابعة =====
class PatientPickSheet extends StatefulWidget {
  final String clinicId;
  const PatientPickSheet({super.key, required this.clinicId});
  @override
  State<PatientPickSheet> createState() => _PatientPickSheetState();
}

class _PatientPickSheetState extends State<PatientPickSheet> {
  String q = '';
  late Future<List<dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = sb.from('patients').select('id, full_name, phone').eq('clinic_id', widget.clinicId).order('full_name').then((r) => List<dynamic>.from(r));
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom + 16),
          child: SizedBox(
            height: 460,
            child: Column(children: [
              Text('اختار المريض', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: kInk)),
              const SizedBox(height: 8),
              TextField(onChanged: (v) => setState(() => q = v.trim()), decoration: deco('ابحث باسم المريض أو رقمه', Icons.search_rounded)),
              const SizedBox(height: 8),
              Expanded(
                child: FutureBuilder<List<dynamic>>(
                  future: f,
                  builder: (c, s) {
                    if (!s.hasData) return const Center(child: CircularProgressIndicator());
                    final list = s.data!.where((p) => q.isEmpty || txt(p['full_name']).contains(q) || txt(p['phone']).contains(q)).toList();
                    if (list.isEmpty) return const Empty(Icons.search_off_rounded, 'مفيش نتايج.');
                    return ListView(children: [
                      for (final p in list)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Panel(
                            onTap: () => Navigator.pop(context, p),
                            child: Row(children: [
                              Avatar(txt(p['full_name']), size: 34),
                              const SizedBox(width: 10),
                              Expanded(child: Text(txt(p['full_name']), style: TextStyle(fontWeight: FontWeight.w800, color: kInk))),
                              Text(txt(p['phone']), style: TextStyle(color: kMuted, fontSize: 12.5)),
                            ]),
                          ),
                        ),
                    ]);
                  },
                ),
              ),
            ]),
          ),
        ),
      );
}

class BookPage extends StatefulWidget {
  final String clinicId, doctorId;
  final VoidCallback onBooked;
  final String? rescheduleId;
  final bool asDoctor;
  final bool embedded;
  // لما الدكتور هو اللي بيحجز: المريض بيتحدد قبلها، والحجز بيتسجل "متابعة".
  final String? patientId;
  final String patientName;
  const BookPage({super.key, required this.clinicId, required this.doctorId, required this.onBooked, this.rescheduleId, this.asDoctor = false, this.embedded = false, this.patientId, this.patientName = ''});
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
      } else if (widget.asDoctor && widget.patientId != null && txt(widget.patientId).isNotEmpty) {
        // الدكتور بيحجز للمريض بنفسه: نفس الدالة اللي بتستخدمها المتابعة بعد الكشف.
        await sb.rpc('doctor_book_appointment', params: {
          'p_clinic': widget.clinicId,
          'p_doctor': widget.doctorId,
          'p_patient': widget.patientId,
          'p_start': slot,
          'p_kind': 'followup',
          'p_reason': reason.text.trim().isEmpty ? 'متابعة' : reason.text.trim(),
        });
      } else {
        if (!widget.asDoctor) {
          Map? me;
          bool has = true;
          try {
            me = await myPatientRow(widget.clinicId);
            if (me != null) has = (await sb.from('patient_intake').select('id').eq('patient_id', me['id']).limit(1) as List).isNotEmpty;
          } catch (_) {
            has = true;
          }
          if (!has && me != null) {
            if (!mounted) return;
            final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => IntakeFormPage(clinicId: widget.clinicId, patientId: me!['id'].toString())));
            if (ok != true) {
              if (mounted) setState(() => busy = false);
              return;
            }
          }
        }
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
                    if (widget.asDoctor && widget.patientName.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Panel(
                          child: Row(children: [
                            const Icon(Icons.person_rounded, color: kPrimary),
                            const SizedBox(width: 8),
                            Expanded(child: Text('حجز متابعة للمريض: ' + widget.patientName, style: TextStyle(fontWeight: FontWeight.w800, color: kInk))),
                          ]),
                        ),
                      ),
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
                        child: Panel(color: kSoft, child: Text('ميعادك: ' + fmtFull(slot), style: const TextStyle(fontWeight: FontWeight.w800, color: kPrimaryDark))),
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
  Map<String, List<Map<String, dynamic>>> plans = {}; // سن -> خطته العلاجية
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async {
    final r = await sb.from('visits').select('*, prescription_items(*)').order('visit_date', ascending: false);
    final list = List<dynamic>.from(r);
    // أسنان كل زيارة (السن + الحالة + خلصت/لسه) — قراءة بس.
    try {
      final ids = [for (final v in list) if (v['id'] != null) txt(v['id'])];
      if (ids.isNotEmpty) {
        final tt = List<dynamic>.from(await sb
            .from('visit_teeth')
            .select('visit_id, tooth, status, note, treated')
            .inFilter('visit_id', ids));
        final byVisit = <String, List<dynamic>>{};
        for (final t in tt) {
          byVisit.putIfAbsent(txt(t['visit_id']), () => <dynamic>[]).add(t);
        }
        for (final v in list) {
          if (v is Map) v['_teeth'] = byVisit[txt(v['id'])] ?? <dynamic>[];
        }
      }
    } catch (_) {
      // لو العمود treated لسه مش موجود أو الجدول مش متاح: الكارت بيشتغل من غيره.
      try {
        final ids = [for (final v in list) if (v['id'] != null) txt(v['id'])];
        final tt = List<dynamic>.from(await sb.from('visit_teeth').select('visit_id, tooth, status, note').inFilter('visit_id', ids));
        final byVisit = <String, List<dynamic>>{};
        for (final t in tt) {
          byVisit.putIfAbsent(txt(t['visit_id']), () => <dynamic>[]).add(t);
        }
        for (final v in list) {
          if (v is Map) v['_teeth'] = byVisit[txt(v['id'])] ?? <dynamic>[];
        }
      } catch (_) {}
    }
    // خطط العلاج لكل سن (دالة السيرفر، ولو لسه مش متشغّلة بترجع فاضي).
    try {
      plans = await loadToothPlans(mine: true);
    } catch (_) {}
    return list;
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
                for (final v in s.data!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: VisitCard(
                      v: v,
                      patientView: true,
                      plans: plans,
                      patientName: txt((sb.auth.currentUser?.userMetadata ?? {})['full_name']),
                    ),
                  ),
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
        .select('id, follow_up_date, diagnosis, clinic_id, patients(id, full_name, phone)')
        // بداية اليوم بتوقيت القاهرة، محوّلة UTC — عشان ميعاد بعد نص الليل بشوية مايتقصّش
        .gte('follow_up_date', from.toUtc().toIso8601String())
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
                    // dt() بتحوّل لوقت القاهرة المحلي. قبل كده DateTime.parse كانت
                    // بتقرا UTC، فميعاد ٦:٣٠ م كان بيتحسب على اليوم اللي قبله.
                    final d = dt(v['follow_up_date']);
                    final diff = DateTime(d.year, d.month, d.day).difference(today).inDays;
                    final label = diff == 0 ? 'النهاردة' : (diff > 0 ? 'بعد ' + diff.toString() + ' يوم' : 'فات ' + (-diff).toString() + ' يوم');
                    final color = diff < 0 ? const Color(0xFFDC2626) : (diff == 0 ? const Color(0xFFEA580C) : const Color(0xFF2563EB));
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Panel(
                        onTap: p is Map ? () => openPatient(context, txt(v['clinic_id']), p['id']) : null,
                        child: Row(children: [
                          Avatar(name),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(name, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
                              Text(fmtFullYear(v['follow_up_date']) + (txt(v['diagnosis']).isEmpty ? '' : '  •  ' + txt(v['diagnosis'])),
                                  style: TextStyle(color: kMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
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
          decoration: BoxDecoration(color: kChip, borderRadius: BorderRadius.circular(20)),
          child: Column(children: [
            Icon(icon, color: kPrimary, size: 22),
            const SizedBox(height: 6),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: kInk))),
            Text(label, style: TextStyle(color: kMuted, fontSize: 11)),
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
                Text(doctorName(c), style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: kInk, height: 1.25)),
                const SizedBox(height: 10),
                Row(children: [
                  const Icon(Icons.local_hospital_rounded, color: kPrimary, size: 18),
                  const SizedBox(width: 6),
                  Expanded(child: Text(clinicName(c), style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w700, fontSize: 13))),
                ]),
                if (clinicAddress(c).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: GestureDetector(onTap: () => openMap(clinicAddress(c)), child: Text(clinicAddress(c), style: TextStyle(color: kMuted, fontSize: 12))),
                  ),
              ]),
            ),
          ]),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 120),
          decoration: BoxDecoration(
            color: kSurface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
            boxShadow: [BoxShadow(color: Color(0x146C5CE7), blurRadius: 30, offset: Offset(0, -10))],
          ),
          child: FutureBuilder<List<dynamic>>(
            future: sched,
            builder: (ctx, s) {
              final rows = s.data ?? [];
              final days = <int>{for (final r in rows) (r['weekday'] as num).toInt()};
              var hours = clinicField(c, 'hours_text', 'hours_text_en');
              if (hours.isEmpty && rows.isNotEmpty) hours = hm(txt(rows.first['start_time'])) + ' - ' + hm(txt(rows.first['end_time']));
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(L('معلومات الدكتور', 'Doctor information'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
                const SizedBox(height: 12),
                Row(children: [
                  infoChip(Icons.work_outline_rounded, years.isEmpty ? '-' : L(years + ' سنين', years + ' years'), L('خبرة', 'Experience')),
                  const SizedBox(width: 10),
                  infoChip(Icons.translate_rounded, L('العربية • English', 'Arabic • English'), L('اللغات', 'Languages')),
                  const SizedBox(width: 10),
                  infoChip(Icons.schedule_rounded, hours.isEmpty ? '-' : hours, L('مواعيد العمل', 'Working hours')),
                ]),
                const SizedBox(height: 16),
                Text(L('أيام العمل', 'Working days'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: kInk)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final wd in [6, 0, 1, 2, 3, 4, 5])
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: days.contains(wd) ? kPrimary : kChip,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: mat.Text(dayName(wd), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: days.contains(wd) ? Colors.white : kMuted)),
                    ),
                ]),
                const SizedBox(height: 22),
                Text(L('احجز ميعاد', 'Appointment'), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kInk)),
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
// =================== النسخة الاحتياطية (ملف واحد على جهاز الدكتور) ===================
const kBackupFormat = 1;

// الجداول اللي بتتحفظ. اللي بيتقرا بـclinic_id مباشرة، والولاد من الآباء.
const kBackupTables = <String>[
  'patients',
  'appointments',
  'visits',
  'patient_charges',
  'payments',
  'patient_intake',
  'treatment_plans',
  'ortho_cases',
  'ortho_visits',
  'procedures',
  'stock_items',
  'stock_usage',
  'purchases',
  'cash_drawer',
  'clinic_expenses',
  'day_closings',
  'month_closings',
  'doctor_schedules',
  'med_reminders',
  'message_templates',
  'tooth_status',
  'chart_events',
  'clinic_members',
];
const kBackupChildOf = <String, String>{
  'prescription_items': 'visit_id',
  'visit_teeth': 'visit_id',
  'visit_private_notes': 'visit_id',
  'plan_sessions': 'plan_id',
};

String backupTwo(int n) => n.toString().padLeft(2, '0');

// اسم الملف: اسم العيادة + التاريخ والساعة، عشان يتفرّق بينهم بعد شهور
String backupFileName(String clinicName) {
  final d = DateTime.now();
  final nm = clinicName.trim().isEmpty ? 'العيادة' : clinicName.trim().replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '-');
  return 'نسخة-' + nm + '-' + d.year.toString() + '-' + backupTwo(d.month) + '-' + backupTwo(d.day) + '-' + backupTwo(d.hour) + backupTwo(d.minute) + '.json';
}

String backupStampKey(String clinicId) => 'backup_at_' + clinicId;
DateTime? lastBackupAt(String clinicId) => DateTime.tryParse(lsGet(backupStampKey(clinicId)) ?? '');

Future<Map<String, dynamic>> buildClinicBackup(Map clinic) async {
  final cid = txt(clinic['id']);
  final data = <String, dynamic>{};
  final skipped = <String>[];

  Future<List<dynamic>> byClinic(String t) async => List<dynamic>.from(await sb.from(t).select().eq('clinic_id', cid));

  Future<List<dynamic>> byParent(String t, String col, List<String> ids) async {
    if (ids.isEmpty) return const [];
    final out = <dynamic>[];
    for (var i = 0; i < ids.length; i += 80) {
      final end = i + 80 > ids.length ? ids.length : i + 80;
      out.addAll(List<dynamic>.from(await sb.from(t).select().inFilter(col, ids.sublist(i, end))));
    }
    return out;
  }

  for (final t in kBackupTables) {
    try {
      data[t] = await byClinic(t);
    } catch (_) {
      skipped.add(t);
    }
  }
  final visitIds = [for (final v in (data['visits'] as List? ?? const [])) if (v is Map) txt(v['id'])];
  final planIds = [for (final p in (data['treatment_plans'] as List? ?? const [])) if (p is Map) txt(p['id'])];
  for (final e in kBackupChildOf.entries) {
    try {
      data[e.key] = await byParent(e.key, e.value, e.value == 'plan_id' ? planIds : visitIds);
    } catch (_) {
      skipped.add(e.key);
    }
  }

  return {
    'app': 'clinic',
    'format': kBackupFormat,
    'created_at': DateTime.now().toIso8601String(),
    'clinic': {'id': cid, 'name': txt(clinic['name'])},
    'counts': {for (final e in data.entries) e.key: (e.value as List).length},
    'skipped': skipped,
    'data': data,
  };
}

class ClinicBackupPage extends StatefulWidget {
  final Map clinic;
  const ClinicBackupPage({super.key, required this.clinic});
  @override
  State<ClinicBackupPage> createState() => _ClinicBackupPageState();
}

class _ClinicBackupPageState extends State<ClinicBackupPage> {
  bool busy = false;
  DateTime? last;

  @override
  void initState() {
    super.initState();
    last = lastBackupAt(txt(widget.clinic['id']));
  }

  int get daysSince {
    final l = last;
    if (l == null) return 9999;
    return DateTime.now().difference(l).inDays;
  }

  Future<void> takeBackup() async {
    setState(() => busy = true);
    try {
      final data = await buildClinicBackup(widget.clinic);
      final name = backupFileName(txt(widget.clinic['name']));
      final saved = await saveTextFile(name, jsonEncode(data));
      if (!saved) {
        if (mounted) {
          setState(() => busy = false);
          toast(context, L('النسخة مااتحفظتش — جرّب تاني واختار مكان على الجهاز.', 'The backup was not saved — try again and pick a folder on the device.'));
        }
        return;
      }
      final now = DateTime.now();
      lsSet(backupStampKey(txt(widget.clinic['id'])), now.toIso8601String());
      if (mounted) {
        setState(() {
          last = now;
          busy = false;
        });
        final total = (data['counts'] as Map).values.fold<int>(0, (a, b) => a + (b is int ? b : 0));
        toast(context, L('النسخة اتحفظت: ' + name + ' (' + '$total' + ' صف)', 'Backup saved: ' + name));
      }
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        toast(context, L('مقدرتش أعمل النسخة: ', 'Backup failed: ') + e.toString());
      }
    }
  }

  Future<void> restore() async {
    final text = await pickTextFile();
    if (text == null || text.trim().isEmpty) return;
    Map<String, dynamic> payload;
    try {
      payload = Map<String, dynamic>.from(jsonDecode(text) as Map);
    } catch (_) {
      if (mounted) toast(context, L('الملف مش نسخة احتياطية صالحة.', 'This is not a valid backup file.'));
      return;
    }
    if (txt(payload['app']) != 'clinic' || payload['data'] is! Map) {
      if (mounted) toast(context, L('الملف مش نسخة احتياطية صالحة.', 'This is not a valid backup file.'));
      return;
    }
    final counts = payload['counts'] is Map ? payload['counts'] as Map : const {};
    final created = txt(payload['created_at']);
    final clinicName = payload['clinic'] is Map ? txt((payload['clinic'] as Map)['name']) : '';
    final total = counts.values.fold<int>(0, (a, b) => a + (b is int ? b : 0));
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(L('استرجاع نسخة', 'Restore a backup')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(L('العيادة: ', 'Clinic: ') + clinicName, style: TextStyle(color: kInk, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(L('تاريخ النسخة: ', 'Taken: ') + (created.isEmpty ? '-' : fmtFullYear(created)), style: TextStyle(color: kMuted)),
          const SizedBox(height: 4),
          Text(L('عدد الصفوف: ', 'Rows: ') + '$total', style: TextStyle(color: kMuted)),
          const SizedBox(height: 10),
          Text(L('الاسترجاع بيضيف اللي مش موجود بس، ومابيمسحش أي حاجة عندك. حسابات دخول المرضى مش بترجع — الملفات والتاريخ والفلوس بترجع.', 'Restore only adds what is missing and never deletes anything. Patient logins are not restored; files, history and money are.'),
              style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(L('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(L('استرجع', 'Restore'))),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => busy = true);
    try {
      final r = await sb.rpc('clinic_restore', params: {'p_payload': payload, 'p_mode': 'merge'});
      if (!mounted) return;
      setState(() => busy = false);
      final added = r is Map ? r.toString() : '';
      toast(context, L('الاسترجاع خلص ✅ ', 'Restore done ✅ ') + added);
    } catch (e) {
      if (mounted) {
        setState(() => busy = false);
        toast(context, L('الاسترجاع فشل — مفيش أي حاجة اتغيّرت. ', 'Restore failed — nothing changed. ') + e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, L('النسخة الاحتياطية', 'Backup')),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              mat.Text(L('نسخة كاملة لبيانات العيادة', 'A full backup of the clinic data'),
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: kInk)),
              const SizedBox(height: 6),
              mat.Text(
                  L('ملف واحد فيه المرضى والمواعيد والزيارات والروشتات والفلوس والتقويم والمخزن. بيتحفظ على جهازك إنت، مفيش سيرفر ولا حساب.',
                      'One file with patients, appointments, visits, prescriptions, money, ortho and stock. It saves to your own device — no server, no account.'),
                  style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                onPressed: busy ? null : takeBackup,
                icon: const Icon(Icons.download_rounded),
                label: mat.Text(L('خد نسخة احتياطية دلوقتي', 'Take a backup now'), style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 8),
              mat.Text(
                  last == null
                      ? L('مفيش نسخة متاخدة قبل كده.', 'No backup taken yet.')
                      : L('آخر نسخة: ', 'Last backup: ') + fmtFullYear(last!.toIso8601String()),
                  style: TextStyle(color: last == null ? kCoral : kMuted, fontSize: 12.5, fontWeight: FontWeight.w700)),
            ]),
          ),
          if (daysSince >= 30) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFFED7AA))),
              child: Row(children: [
                const Icon(Icons.shield_outlined, size: 20, color: kAmber),
                const SizedBox(width: 8),
                Expanded(
                  child: mat.Text(
                      last == null
                          ? L('خد نسخة واحدة على الأقل — لو حصل حاجة في البيانات، النسخة هي اللي ترجّعها.', 'Take at least one backup — it is what brings the data back if anything happens.')
                          : L('آخر نسخة كانت من ' + '$daysSince' + ' يوم. خد نسخة دلوقتي.', 'Last backup was $daysSince days ago. Take one now.'),
                      style: const TextStyle(color: kAmber, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.5)),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 16),
          const SectionTitle('استرجاع نسخة'),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              mat.Text(L('استرجاع من ملف نسخة', 'Restore from a backup file'),
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: kInk)),
              const SizedBox(height: 6),
              mat.Text(
                  L('بيضيف اللي مش موجود بس، ومابيمسحش أي حاجة. حسابات دخول المرضى مش بترجع — الملفات والزيارات والفلوس بترجع كلها.',
                      'Only adds what is missing, never deletes. Patient logins are not restored; files, visits and money all come back.'),
                  style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: busy ? null : restore,
                icon: const Icon(Icons.upload_file_rounded),
                label: mat.Text(L('اختار ملف النسخة', 'Choose the backup file')),
              ),
            ]),
          ),
          if (busy) const Padding(padding: EdgeInsets.only(top: 20), child: Center(child: CircularProgressIndicator())),
        ]),
      );
}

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
                Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 15)),
                Text(sub, style: TextStyle(color: kMuted, fontSize: 12.5)),
              ]),
            ),
            Icon(Icons.chevron_left_rounded, color: kMuted),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(L('الإعدادات', 'Settings'), style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          // النسخة الاحتياطية: أول حاجة تحت كارت العيادة — عشان تبقى قدامه دايماً.
          item(context, Icons.shield_outlined, L('النسخة الاحتياطية', 'Backup'),
              L('نسخة كاملة على جهازك + استرجاع', 'A full copy on your device + restore'),
              () => ClinicBackupPage(clinic: clinic)),
          // أول حاجة في الإعدادات: كارت العيادة واللينك، عشان الدكتور يلاقيه لوحده.
          Panel(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ClinicLinkPage(clinic: clinic))),
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: kPrimary.withAlpha(24), shape: BoxShape.circle),
                  child: const Icon(Icons.qr_code_2_rounded, color: kPrimary, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(L('كارت العيادة والـQR', 'Clinic card and QR'), style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 15.5)),
                    Text(L('اطبع الكارت أو ابعت اللينك لمرضاك', 'Print the card or send the link to your patients'),
                        style: TextStyle(color: kMuted, fontSize: 12.5)),
                  ]),
                ),
                Icon(Icons.chevron_left_rounded, color: kMuted),
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  QrCodeView(data: clinicJoinLink(txt(clinic['id'])), size: 64),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(L('المريض بيصور الكود بموبايله ويفتح عيادتك على طول — من غير بحث.', 'The patient scans the code and lands in your clinic, with no search.'),
                        style: TextStyle(color: kMuted, fontSize: 12, height: 1.45)),
                  ),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          item(context, Icons.badge_outlined, L('بيانات الدكتور والعيادة', 'Doctor and clinic profile'), L('الاسم، الصورة، العنوان، سنين الخبرة', 'Name, photo, address, experience'), () => ProfileEditPage(clinic: clinic)),
          item(context, Icons.workspace_premium_rounded, L('الاشتراك والتجديد', 'Subscription and renewal'), L('السعر والمدة وطلباتي', 'Price, duration and my requests'), () => SubscriptionPricingPage(clinic: clinic)),
          item(context, Icons.event_available_outlined, L('أيام وساعات الشغل', 'Working days and hours'), L('حدد أيام الشغل والإجازات في أي وقت', 'Set working days and days off any time'), () => ScheduleEditPage(clinic: clinic)),
          item(context, Icons.badge_rounded, L('السكرتارية', 'Secretaries'), L('إضافة وحذف حسابات السكرتارية', 'Add or remove secretary accounts'), () => StaffPage(clinic: clinic)),
          item(context, Icons.badge_rounded, L('حساب السكرتيرة', 'Secretary account'), L('صلاحيات وبيانات السكرتيرة', 'Secretary access and details'), () => StaffPage(clinic: clinic)),
          item(context, Icons.history_rounded, L('سجل التعديلات', 'Audit log'), L('كل تعديل ووقت حدوثه ومين عمله', 'Every change, when and by whom'), () => RouteScaffold(child: AuditPage(clinicId: clinic['id'].toString()))),
          item(context, Icons.bar_chart_rounded, L('التقارير وتصدير Excel', 'Reports & Excel'), L('تقارير الشهر وتصديرها', 'Monthly reports and export'), () => RouteScaffold(child: ReportsPage(clinicId: clinic['id'].toString()))),
          item(context, Icons.manage_accounts_rounded, L('المرضى والباسوردات', 'Patients & passwords'), L('إنشاء حساب مريض أو باسورد جديد', 'Create a patient login or reset a password'), () => PatientPasswordsPage(clinicId: clinic['id'].toString())),
          if (gIsPlatformAdmin)
            item(context, Icons.shield_moon_rounded, 'لوحة فولتكس', 'العيادات والاشتراكات والطلبات والفلوس', () => VoltixDashboard(clinic: clinic)),
          if (gIsPlatformAdmin)
            item(context, Icons.workspace_premium_rounded, 'الاشتراكات (تمدّد)', 'تاريخ انتهاء كل عيادة وتمدّد بضغطة', () => const SubscriptionsAdminPage()),
          item(context, Icons.alarm_rounded, L('تذكيراتي', 'Reminders'), L('تذكيرات الأدوية والإشعارات', 'Medicine reminders and notifications'), () => const RemindersPage()),
          Panel(
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: kPrimary.withAlpha(24), shape: BoxShape.circle),
                child: const Icon(Icons.translate_rounded, color: kPrimary),
              ),
              const SizedBox(width: 14),
              Expanded(child: Text(L('اللغة', 'Language'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 15))),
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
          const SizedBox(height: 22),
          const AutomexFooter(),
        ]),
      );
}

// سطر الاعتماد الصغير في آخر شاشات الإعدادات: علامة أوتوميكس + الاسم.
class AutomexFooter extends StatelessWidget {
  final bool dense;
  const AutomexFooter({super.key, this.dense = false});
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: dense ? 4 : 18, bottom: dense ? 12 : 10),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Image.asset(
              'assets/automix-mark.png',
              height: 56,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 6),
            const Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                'Developed by Automix',
                style: TextStyle(color: Color(0xFFA0A7B2), fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 0.2),
              ),
            ),
          ]),
        ),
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
  String logo = '';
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
  /* سعر الاشتراك ومدته ومحفظة التحويل بتاعة الشركة — مش شغل الدكتور.
     مكانها لوحة الأونر بس، ومابتظهرش هنا خالص (مش مخفية ولا مقفولة: مش موجودة). */

  @override
  void initState() {
    super.initState();
    for (final f in fields) {
      c[f[0]] = TextEditingController(text: txt(widget.clinic[f[0]]));
    }
    photo = txt(widget.clinic['photo_url']);
    logo = txt(widget.clinic['logo_url']);
    _moveLogoToPublic();
  }

  // اللوجو اللي اترفع زمان على bucket خاص بيتنقل مرة واحدة على الـ bucket العام
  // عشان يظهر في شاشة الدخول من غير ما الدكتور يرفعه تاني.
  Future<void> _moveLogoToPublic() async {
    final ok = await ensurePublicLogo(widget.clinic);
    if (ok && mounted) setState(() => logo = txt(widget.clinic['logo_url']));
  }

  Future<void> pickPhoto() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 512, imageQuality: 78);
      if (x == null) return;
      setState(() => busy = true);
      final bytes = await x.readAsBytes();
      final path = widget.clinic['id'].toString() + '/doctor.jpg';
      await sb.storage.from('clinic-photos').uploadBinary(path, bytes, fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'));
      final url = sb.storage.from('clinic-photos').getPublicUrl(path) + '?v=' + DateTime.now().millisecondsSinceEpoch.toString();
      _signedCache.clear();
      _signedExpiry.clear();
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

  Future<void> pickLogo() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 512, imageQuality: 78);
      if (x == null) return;
      setState(() => busy = true);
      final bytes = await x.readAsBytes();
      // اللوجو بيروح على bucket عام (clinic-logo) عشان يظهر في شاشة الدخول
      // قبل تسجيل الدخول، وصورة الدكتور بتفضل على clinic-photos الخاص.
      final path = widget.clinic['id'].toString() + '/logo.jpg';
      await sb.storage.from('clinic-logo').uploadBinary(path, bytes,
          fileOptions: const FileOptions(upsert: true, contentType: 'image/jpeg'));
      final url = sb.storage.from('clinic-logo').getPublicUrl(path) + '?v=' + DateTime.now().millisecondsSinceEpoch.toString();
      _signedCache.clear();
      _signedExpiry.clear();
      await sb.from('clinics').update({'logo_url': url}).eq('id', widget.clinic['id']);
      widget.clinic['logo_url'] = url;
      gClinicLogo = url;
      if (mounted) {
        setState(() => logo = url);
        toast(context, L('اترفع لوجو العيادة ✅', 'Clinic logo uploaded ✅'));
      }
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أرفع اللوجو: ', "Couldn't upload the logo: ") + e.toString());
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
        } else if (f[0] == 'subscription_months') {
          upd[f[0]] = int.tryParse(_latin(v));
        } else if (f[0] == 'default_fee' || f[0] == 'subscription_price') {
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
      if (txt(widget.clinic['logo_url']).isNotEmpty) gClinicLogo = txt(widget.clinic['logo_url']);
      gClinicAddress = txt(widget.clinic['address']);
      gClinicPhone = txt(widget.clinic['phone']);
      gDefaultFee = amt(widget.clinic['default_fee']);
      gSubPriceSet = amt(widget.clinic['subscription_price']) > 0;
      gSubMonths = int.tryParse(txt(widget.clinic['subscription_months'])) ?? 1;
      if (gSubMonths < 1) gSubMonths = 1;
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
          Center(child: Text(L('اضغط على الكاميرا لرفع صورتك', 'Tap the camera to upload your photo'), style: TextStyle(color: kMuted, fontSize: 12.5))),
          const SizedBox(height: 16),
          Center(
            child: Column(children: [
              Stack(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: SizedBox(
                    width: 96,
                    height: 96,
                    child: logo.isEmpty
                        ? Container(color: kSoft, child: const Icon(Icons.storefront_rounded, color: kPrimary, size: 38))
                        : ClinicPhoto(logo, width: 96, height: 96, fallback: () => Container(color: kSoft, child: const Icon(Icons.storefront_rounded, color: kPrimary, size: 38))),
                  ),
                ),
                PositionedDirectional(
                  end: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onTap: busy ? null : pickLogo,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: kPrimary, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3)),
                      child: const Icon(Icons.image_rounded, color: Colors.white, size: 16),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              Text(L('لوجو العيادة — بيظهر في كل شاشات التطبيق', 'Clinic logo - shows across the app'), style: TextStyle(color: kMuted, fontSize: 12.5)),
            ]),
          ),
          const SizedBox(height: 14),
          Panel(
            child: Column(children: [
              for (final f in fields)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: c[f[0]],
                    keyboardType: (f[0] == 'years_experience' || f[0] == 'default_fee' || f[0] == 'subscription_price' || f[0] == 'subscription_months') ? TextInputType.number : TextInputType.text,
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
                  color: kSoft,
                  child: Text(
                    L('فعّل الأيام اللي بتشتغل فيها واقفل أيام الإجازة. تقدر تغيرها في أي وقت. المرضى هيشوفوا مواعيد فاضية في أيام الشغل بس. المواعيد المحجوزة قبل كده مش بتتلغي لوحدها، ألغيها من تاب المواعيد لو محتاج.',
                        'Turn on the days you work and turn off your days off. You can change this any time. Patients only see free slots on working days. Appointments already booked are not cancelled automatically; cancel them from the Appointments tab if needed.'),
                    style: TextStyle(color: kInk, height: 1.5),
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
                    Expanded(child: Text(L('مدة الكشف (دقيقة)', 'Visit length (minutes)'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk))),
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

// Patient settings: language, reminders. (Appearance is added next.)
// المريض بيغيّر باسووره بنفسه: أول دخول أو في أي وقت من الإعدادات.
Future<bool> changeMyPassword(BuildContext context) async {
  final a = TextEditingController(), b2 = TextEditingController();
  var busy = false;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: mat.Text(L('تغيير الباسورد', 'Change password'), style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: a, obscureText: true, decoration: deco(L('الباسورد الجديد', 'New password'), Icons.lock_outline_rounded)),
          const SizedBox(height: 12),
          TextField(controller: b2, obscureText: true, decoration: deco(L('تأكيد الباسورد', 'Confirm password'), Icons.lock_outline_rounded)),
          const SizedBox(height: 8),
          mat.Text(L('٦ حروف أو أرقام على الأقل.', 'At least 6 characters.'), style: TextStyle(color: kMuted, fontSize: 12)),
        ]),
        actions: [
          TextButton(onPressed: busy ? null : () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    final p = a.text.trim();
                    if (p.length < 6) {
                      toast(ctx, L('الباسورد لازم ٦ حروف على الأقل', 'At least 6 characters'));
                      return;
                    }
                    if (p != b2.text.trim()) {
                      toast(ctx, L('الباسوردين مش زي بعض', 'The two passwords do not match'));
                      return;
                    }
                    setD(() => busy = true);
                    try {
                      await sb.auth.updateUser(UserAttributes(password: p));
                      try {
                        await sb.from('patients').update({'must_change_password': false}).eq('user_id', sb.auth.currentUser!.id);
                      } catch (_) {}
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    } catch (e) {
                      setD(() => busy = false);
                      toast(ctx, L('مقدرتش أغيّر الباسورد، جرّب تاني.', 'Could not change the password, try again.'));
                    }
                  },
            child: busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : mat.Text(L('حفظ', 'Save')),
          ),
        ],
      ),
    ),
  );
  return ok == true;
}

class PatientSettingsPage extends StatelessWidget {
  const PatientSettingsPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(L('الإعدادات', 'Settings'), style: const TextStyle(fontWeight: FontWeight.w700)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0, scrolledUnderElevation: 0),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
          Panel(
            child: Row(children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: kPrimary.withAlpha(24), shape: BoxShape.circle), child: const Icon(Icons.translate_rounded, color: kPrimary)),
              const SizedBox(width: 14),
              Expanded(child: Text(L('اللغة', 'Language'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 15))),
              const LangToggle(),
            ]),
          ),
          const SizedBox(height: 10),
          Panel(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RemindersPage())),
            child: Row(children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: kPrimary.withAlpha(24), shape: BoxShape.circle), child: const Icon(Icons.alarm_rounded, color: kPrimary)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(L('تذكيراتي', 'Reminders'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 15)),
                  Text(L('تذكيرات الأدوية والإشعارات', 'Medicine reminders and notifications'), style: TextStyle(color: kMuted, fontSize: 12.5)),
                ]),
              ),
              Icon(Icons.chevron_left_rounded, color: kMuted),
            ]),
          ),
          const SizedBox(height: 10),
          Panel(
            onTap: () async {
              final done = await changeMyPassword(context);
              if (done && context.mounted) toast(context, L('تم تغيير الباسورد ✅', 'Password changed ✅'));
            },
            child: Row(children: [
              Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: kPrimary.withAlpha(24), shape: BoxShape.circle), child: const Icon(Icons.lock_reset_rounded, color: kPrimary)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(L('تغيير الباسورد', 'Change password'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 15)),
                  Text(L('اختار باسورد جديد لحسابك', 'Pick a new password for your account'), style: TextStyle(color: kMuted, fontSize: 12.5)),
                ]),
              ),
              Icon(Icons.chevron_left_rounded, color: kMuted),
            ]),
          ),
          const AutomexFooter(),
        ]),
      );
}

/* تذكيرات الموبايل نفسه (أندرويد). الويب مالوش دعوة — عنده Web Push.
   بتتنادى عند فتح التطبيق وعند أي تغيير في التذكيرات، وبتعيد الجدولة من الأول
   عشان مفيش تذكير قديم يفضل شغال. مفيش أي كتابة على الداتابيز هنا. */
Future<void> syncLocalNotifications({List<dynamic>? reminders}) async {
  try {
    final st = jsonDecode(await localNotifyStatusJson());
    if (st is! Map || st['native'] != true) return; // ويب: Web Push هو المسؤول
    if (st['granted'] != true) return; // الإذن مقفول: بنستنى المريض يفعّله
    final rem = reminders ??
        List<dynamic>.from(await sb.from('med_reminders').select().gte('end_date', isoDate(DateTime.now())));
    List<dynamic> appts = const [];
    try {
      appts = List<dynamic>.from(await sb
          .from('appointments')
          .select('id, starts_at, status')
          .eq('status', 'booked')
          .gte('starts_at', DateTime.now().toUtc().toIso8601String())
          .limit(20));
    } catch (_) {}
    await localNotifySchedule(jsonEncode({
      'clinic': gClinicName,
      'meds': [
        for (final r in rem)
          if (r is Map)
            {
              'times': [for (final t in (r['times'] as List? ?? const [])) txt(t)],
              'end_date': txt(r['end_date']),
            }
      ],
      'appts': [
        for (final a in appts)
          if (a is Map) {'starts_at': txt(a['starts_at'])}
      ],
    }));
  } catch (_) {}
}

class RemindersPage extends StatefulWidget {
  const RemindersPage({super.key});
  @override
  State<RemindersPage> createState() => _RemindersPageState();
}

class _RemindersPageState extends State<RemindersPage> {
  Map<String, dynamic> sup = {};
  bool subscribed = false, busy = false, loading = true;
  // إشعارات الجهاز (أندرويد): التطبيق بيجدولها على الموبايل نفسه.
  bool native = false, nativeGranted = false;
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
      sup = Map<String, dynamic>.from(jsonDecode(await pushSupportJson()));
    } catch (_) {
      sup = {'sw': false, 'push': false};
    }
    try {
      final st = jsonDecode(await localNotifyStatusJson());
      if (st is Map) {
        native = st['native'] == true;
        nativeGranted = st['granted'] == true;
      }
    } catch (_) {}
    try {
      final cur = await pushCurrentJson();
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
    // كل ما الشاشة تفتح: نعيد جدولة إشعارات الموبايل من التذكيرات الحالية.
    if (native && nativeGranted) await syncLocalNotifications(reminders: reminders);
  }

  /* تفعيل إشعارات الموبايل: طلب الإذن ثم جدولة كل حاجة. */
  Future<void> nativeEnable() async {
    setState(() => busy = true);
    try {
      if (!nativeGranted) {
        final r = jsonDecode(await localNotifyAsk());
        nativeGranted = r is Map && r['granted'] == true;
      }
      if (nativeGranted) await syncLocalNotifications(reminders: reminders);
      if (mounted) {
        toast(context, nativeGranted
            ? L('الإشعارات اتفعّلت ✅ هتوصلك حتى لو التطبيق مقفول.', 'Notifications are on ✅ You will get them even when the app is closed.')
            : L('الإشعارات مرفوضة. فعّلها من إعدادات الموبايل للتطبيق ده.', 'Notifications were blocked. Allow them in the phone settings for this app.'));
      }
      await load();
    } catch (_) {
      if (mounted) toast(context, L('مقدرتش أفعّل الإشعارات.', "Couldn't enable notifications."));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  /* كارت الإشعارات جوه التطبيق المثبت: بيقول الحقيقة بدل «المتصفح مش بيدعم». */
  Widget nativeCard() => Panel(
        color: nativeGranted ? const Color(0xFFECFDF5) : const Color(0xFFFFF7ED),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(nativeGranted ? Icons.notifications_active_rounded : Icons.notifications_off_rounded,
                color: nativeGranted ? const Color(0xFF16A34A) : const Color(0xFFD97706)),
            const SizedBox(width: 10),
            Expanded(
              child: mat.Text(
                  nativeGranted
                      ? L('التذكيرات شغالة على الموبايل ده', 'Reminders are on for this phone')
                      : L('الإشعارات مقفولة على الموبايل ده', 'Notifications are off on this phone'),
                  style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
            ),
          ]),
          const SizedBox(height: 8),
          mat.Text(
              L('التطبيق بيحفظ مواعيد الدوا والمواعيد على الموبايل نفسه، فالإشعار بيوصلك حتى لو التطبيق مقفول. افتح التطبيق مرة بعد أي تذكير جديد عشان يتسجل.',
                  'The app saves your medicine and appointment times on the phone itself, so reminders arrive even when the app is closed. Open the app once after any new reminder so it gets scheduled.'),
              style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: busy ? null : nativeEnable,
            child: mat.Text(nativeGranted ? L('حدّث التذكيرات', 'Refresh reminders') : L('فعّل الإشعارات', 'Enable notifications')),
          ),
        ]),
      );

  Future<void> enable() async {
    if (vapidKey.isEmpty) {
      toast(context, L('التذكيرات لسه متجهزتش من السيرفر. جرب بعد دقيقة.', 'Reminders are not ready on the server yet. Try again in a minute.'));
      return;
    }
    setState(() => busy = true);
    try {
      final res = await pushEnableJson(vapidKey);
      final sub = Map<String, dynamic>.from(jsonDecode(res));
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
      final ep = await pushDisableJson();
      if (ep.isNotEmpty) await sb.from('push_subscriptions').delete().eq('endpoint', ep);
    } catch (_) {}
    await load();
    if (mounted) setState(() => busy = false);
  }

  Future<void> localTest() async {
    try {
      await pushTestJson();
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
          Expanded(child: mat.Text(L(ar, en), style: TextStyle(color: kInk, height: 1.5))),
        ]),
      );

  Widget statusCard() {
    if (native) return nativeCard();
    final supported = sup['sw'] == true && sup['push'] == true;
    final ios = sup['ios'] == true;
    final standalone = sup['standalone'] == true;
    if (ios && !standalone) {
      return Panel(
        color: const Color(0xFFFFF7ED),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          mat.Text(L('عشان توصلك التذكيرات على الأيفون', 'To get reminders on iPhone'), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: kInk)),
          const SizedBox(height: 10),
          step(1, 'افتح الموقع من متصفح Safari (مش كروم).', 'Open this site in Safari (not Chrome).'),
          step(2, 'اضغط زر المشاركة (المربع اللي فيه سهم لفوق) في أسفل الشاشة.', 'Tap the Share button (square with an arrow) at the bottom.'),
          step(3, 'اختار "إضافة إلى الشاشة الرئيسية" (Add to Home Screen) ثم "إضافة".', 'Choose "Add to Home Screen", then "Add".'),
          step(4, 'اقفل Safari وافتح التطبيق من الأيقونة اللي على الشاشة الرئيسية.', 'Close Safari and open the app from the new Home Screen icon.'),
          step(5, 'ادخل على "تذكيراتي" واضغط "فعّل التذكيرات" ووافق على الإشعارات.', 'Open "Reminders", tap "Enable reminders" and allow notifications.'),
          mat.Text(L('لازم الأيفون يكون iOS 16.4 أو أحدث.', 'Needs iOS 16.4 or newer.'), style: TextStyle(color: kMuted, fontSize: 12.5)),
        ]),
      );
    }
    if (!supported) {
      return Panel(
        color: const Color(0xFFFEF2F2),
        child: mat.Text(L('المتصفح ده مش بيدعم الإشعارات. جرب كروم على الأندرويد، أو أضف الموقع للشاشة الرئيسية على الأيفون.', 'This browser does not support notifications. Try Chrome on Android, or add the site to the Home Screen on iPhone.'),
            style: TextStyle(color: kInk, height: 1.5)),
      );
    }
    if (subscribed) {
      return Panel(
        color: const Color(0xFFECFDF5),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.notifications_active_rounded, color: Color(0xFF16A34A)),
            const SizedBox(width: 10),
            Expanded(child: mat.Text(L('التذكيرات شغالة على الموبايل ده', 'Reminders are on for this phone'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk))),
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
        mat.Text(L('فعّل التذكيرات عشان يجيلك إشعار في ميعاد كل دواء.', 'Turn on reminders to get a notification at each medicine time.'), style: TextStyle(color: kInk, height: 1.5)),
        const SizedBox(height: 10),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: kPrimary, minimumSize: const Size.fromHeight(48)),
          onPressed: busy ? null : enable,
          icon: const Icon(Icons.notifications_rounded),
          label: Text(L('فعّل التذكيرات', 'Enable reminders')),
        ),
        const SizedBox(height: 8),
        mat.Text(L('ده تذكير مساعد وليس منبّه مضمون. ممكن يتأخر لو الموبايل في توفير الطاقة أو من غير إنترنت.', 'This is a helper reminder, not a guaranteed alarm. It can be late if the phone is in battery saver or offline.'), style: TextStyle(color: kMuted, fontSize: 12.5)),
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
                Panel(child: Row(children: [
                  Icon(Icons.event_available_rounded, color: kPrimary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      mat.Text(L('تذكير المواعيد', 'Appointment reminders'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 14.5)),
                      const SizedBox(height: 3),
                      mat.Text(L('لما الإشعارات تكون مفعّلة، بيوصلك تذكير قبل الموعد بيوم، وقبل الموعد بساعتين، وفي ميعاد الموعد نفسه.', 'With notifications on you get a reminder a day before, two hours before, and at the appointment time.'), style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
                    ]),
                  ),
                ])),
                SectionTitle(L('مواعيد الدواء من دكتورك', 'Medicine times from your doctor')),
                if (reminders.isEmpty) Empty(Icons.alarm_off_outlined, L('مفيش مواعيد دواء لسه. الدكتور هيسجلها لك.', 'No medicine times yet. Your doctor will add them.')),
                for (final r in reminders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Panel(
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            mat.Text(txt(r['medicine']), style: TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 15)),
                            const SizedBox(height: 4),
                            mat.Text((r['times'] as List).map((t) => _show12(t.toString())).join('  •  '), style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
                            mat.Text(L('لحد ', 'Until ') + txt(r['end_date']), style: TextStyle(color: kMuted, fontSize: 12)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
              ]),
      );
}

// =================== NEW IN v7: doctor sets dose times, patient is asked to allow notifications ===================

Future<void> saveSubscription(Map<String, dynamic> sub) async {
  final keys = Map<String, dynamic>.from(sub['keys'] ?? {});
  await sb.rpc('claim_push_subscription', params: {'p_endpoint': sub['endpoint'], 'p_p256dh': keys['p256dh'], 'p_auth': keys['auth']});
}

// Shown on every app open while notifications are not enabled yet (and on iPhone, explains the Home Screen step).
Future<void> shareAppLink(BuildContext context) async {
  try {
    /* اسم العيادة اللي في الإعدادات — كل دكتور بيشير تطبيقه باسمه هو،
       مش اسم ثابت في الكود. */
    final clinicName = gClinicName.trim();
    final ok = await shareText(
      title: clinicName.isEmpty ? L('تطبيق العيادة', 'Clinic app') : clinicName,
      text: L('تطبيق العيادة — احجز وشوف ملفك ومواعيدك', 'Clinic app — book and see your file and appointments'),
      url: kAppLink,
    );
    if (ok) return;
  } catch (_) {}
  await Clipboard.setData(const ClipboardData(text: kAppLink));
  if (context.mounted) toast(context, L('اتنسخ لينك التطبيق', 'App link copied'));
}

Future<void> maybeAskPush(BuildContext context) async {
  try {
    Map<String, dynamic> sup;
    try {
      sup = Map<String, dynamic>.from(jsonDecode(await pushSupportJson()));
    } catch (_) {
      return;
    }
    final ios = sup['ios'] == true, standalone = sup['standalone'] == true;
    final canPush = sup['sw'] == true && sup['push'] == true;
    if (!(ios && !standalone) && !canPush) return;
    if (canPush && sup['perm'] == 'granted') {
      // Already allowed on this phone: make sure this account owns the subscription.
      final s = await pushSubscriptionJson();
      if (s.isNotEmpty) {
        await saveSubscription(Map<String, dynamic>.from(jsonDecode(s)));
        return;
      }
    }
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kSurface,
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
      final res = await pushEnableJson(vapidKey);
      await saveSubscription(Map<String, dynamic>.from(jsonDecode(res)));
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
          Expanded(child: mat.Text(L(ar, en), style: TextStyle(color: kInk, height: 1.5))),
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
            Center(child: mat.Text(L('فعّل تذكيرات الدواء', 'Turn on medicine reminders'), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: kInk))),
            const SizedBox(height: 8),
            mat.Text(L('الدكتور هيحدد مواعيد الدواء وإحنا نبعتلك إشعار في كل ميعاد.', 'Your doctor sets the medicine times and we send you a notification at each one.'), textAlign: TextAlign.center, style: TextStyle(color: kMuted, height: 1.5)),
            const SizedBox(height: 16),
            if (needHome) ...[
              mat.Text(L('على الأيفون لازم الأول تضيف التطبيق للشاشة الرئيسية:', 'On iPhone, first add the app to the Home Screen:'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
              const SizedBox(height: 10),
              step(1, 'افتح الموقع من متصفح Safari (مش كروم).', 'Open this site in Safari (not Chrome).'),
              step(2, 'اضغط زر المشاركة (المربع اللي فيه سهم لفوق) في أسفل الشاشة.', 'Tap the Share button (square with an arrow) at the bottom.'),
              step(3, 'اختار "إضافة إلى الشاشة الرئيسية" (Add to Home Screen) ثم "إضافة".', 'Choose "Add to Home Screen", then "Add".'),
              step(4, 'اقفل Safari وافتح التطبيق من الأيقونة الجديدة، وهيسألك تفعّل الإشعارات.', 'Close Safari and open the app from the new icon. It will ask you to allow notifications.'),
              mat.Text(L('محتاج iOS 16.4 أو أحدث.', 'Needs iOS 16.4 or newer.'), style: TextStyle(color: kMuted, fontSize: 12.5)),
              const SizedBox(height: 12),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: () => Navigator.pop(context),
                child: Text(L('تمام', 'OK')),
              ),
            ] else if (denied) ...[
              mat.Text(L('الإشعارات مقفولة من المتصفح. فعّلها كده:', 'Notifications are blocked in the browser. Enable them like this:'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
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
              mat.Text(L('ده تذكير مساعد وليس منبّه مضمون.', 'This is a helper reminder, not a guaranteed alarm.'), textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 12)),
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
  final String clinicId;
  const DoseTimes(this.med, {super.key, required this.clinicId});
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
          Expanded(child: mat.Text(L('مواعيد الجرعات (تذكير للمريض)', 'Dose times (patient reminder)'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 13.5))),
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
            child: mat.Text(L('من غير مواعيد مفيش تذكير للمريض.', 'No times means no reminder for the patient.'), style: TextStyle(color: kMuted, fontSize: 12)),
          ),
        for (final t in widget.med.times)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: MedNoteField(key: ValueKey(t), controller: widget.med.slotNote(t), label: L('رسالة ميعاد ${hm(t)} (اختياري)', 'Message for ${hm(t)} (optional)'), clinicId: widget.clinicId),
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
                        mat.Text(txt(r['medicine']), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                        mat.Text((r['times'] as List).map((t) => hm(t.toString())).join('  •  ') + '   ' + L('لحد ', 'Until ') + txt(r['end_date']), style: TextStyle(color: kMuted, fontSize: 12.5)),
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


// =================== NEW IN v26: orthodontics (level 1) ===================
const kOrthoKinds = <String, List<String>>{
  'metal': ['معدني', 'Metal'],
  'clear': ['شفاف', 'Clear'],
  'removable': ['متحرك', 'Removable'],
};

String _ymd(DateTime d) => DateFormat('yyyy-MM-dd').format(d);
String _dayShort(dynamic v) => v == null ? '' : DateFormat('d MMM yyyy', loc).format(DateTime.tryParse(txt(v)) ?? DateTime.now());

class OrthoPage extends StatefulWidget {
  final String clinicId;
  final Map patient;
  const OrthoPage({super.key, required this.clinicId, required this.patient});
  @override
  State<OrthoPage> createState() => _OrthoPageState();
}

class _OrthoPageState extends State<OrthoPage> {
  late Future<Map<String, dynamic>?> f;
  String get pid => widget.patient['id'].toString();
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<Map<String, dynamic>?> load() async {
    final cs = List<dynamic>.from(await sb.from('ortho_cases').select().eq('patient_id', pid).order('created_at', ascending: false).limit(1));
    if (cs.isEmpty) return null;
    final c = Map<String, dynamic>.from(cs.first as Map);
    final vs = List<dynamic>.from(await sb.from('ortho_visits').select().eq('case_id', c['id']).order('visit_date', ascending: false).order('created_at', ascending: false));
    Map<String, dynamic>? ch;
    if (c['charge_id'] != null) {
      final r = await sb.from('patient_charges').select().eq('id', c['charge_id']).maybeSingle();
      if (r != null) ch = Map<String, dynamic>.from(r as Map);
    }
    return {'case': c, 'visits': vs, 'charge': ch};
  }

  void reload() => setState(() => f = load());

  Future<DateTime?> pick(DateTime? init, {bool future = false}) => showDatePicker(context: context, initialDate: init ?? DateTime.now(), firstDate: DateTime(2020), lastDate: DateTime(DateTime.now().year + 6), locale: Locale(gLang.value));

  Future<void> startCase() async {
    var kind = 'metal';
    var start = DateTime.now();
    final months = TextEditingController(text: '18');
    final goal = TextEditingController();
    final total = TextEditingController();
    final down = TextEditingController();
    final monthly = TextEditingController();
    final count = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: mat.Text(L('بدء حالة تقويم', 'Start orthodontic case')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 6, children: [for (final e in kOrthoKinds.entries) ChoiceChip(label: mat.Text(L(e.value[0], e.value[1])), selected: kind == e.key, onSelected: (_) => setD(() => kind = e.key))]),
              const SizedBox(height: 10),
              OutlinedButton.icon(onPressed: () async {
                final d = await pick(start);
                if (d != null) setD(() => start = d);
              }, icon: const Icon(Icons.event_rounded, size: 18), label: mat.Text(L('تاريخ البدء: ', 'Start: ') + _dayShort(_ymd(start)))),
              const SizedBox(height: 10),
              TextField(controller: months, keyboardType: TextInputType.number, decoration: deco(L('المدة المتوقعة (شهور)', 'Expected months'), Icons.timelapse_rounded)),
              const SizedBox(height: 10),
              TextField(controller: goal, decoration: deco(L('الهدف (اختياري)', 'Goal (optional)'), Icons.flag_outlined)),
              const SizedBox(height: 10),
              TextField(controller: total, keyboardType: TextInputType.number, decoration: deco(L('إجمالي سعر الحالة', 'Total price'), Icons.payments_outlined)),
              const SizedBox(height: 10),
              TextField(controller: down, keyboardType: TextInputType.number, decoration: deco(L('المقدم (اختياري)', 'Down payment (optional)'), Icons.savings_outlined)),
              const SizedBox(height: 10),
              TextField(controller: monthly, keyboardType: TextInputType.number, decoration: deco(L('القسط الشهري (اختياري)', 'Monthly installment (optional)'), Icons.event_repeat_rounded)),
              const SizedBox(height: 10),
              TextField(controller: count, keyboardType: TextInputType.number, decoration: deco(L('أو عدد الأقساط (بيحسب القسط لوحده)', 'Or number of installments (auto)'), Icons.calculate_outlined)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('ابدأ', 'Start'))),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      final t = double.tryParse(total.text.trim().replaceAll(',', '.')) ?? 0;
      var d = double.tryParse(down.text.trim().replaceAll(',', '.')) ?? 0;
      if (d > t) d = t;
      if (d < 0) d = 0;
      String? chargeId;
      if (t > 0) {
        final r = await sb.from('patient_charges').insert({'clinic_id': widget.clinicId, 'patient_id': pid, 'kind': 'procedure', 'title': L('تقويم أسنان', 'Orthodontics'), 'amount': t, 'paid_amount': d}).select('id').single();
        chargeId = txt(r['id']);
      }
      await sb.from('ortho_cases').insert({
        'clinic_id': widget.clinicId,
        'patient_id': pid,
        'kind': kind,
        'start_date': _ymd(start),
        'months': int.tryParse(months.text.trim()) ?? 18,
        'goal': goal.text.trim().isEmpty ? null : goal.text.trim(),
        'charge_id': chargeId,
        'down_amount': d,
        'monthly_amount': (double.tryParse(monthly.text.trim().replaceAll(',', '.')) ?? 0) > 0 ? double.tryParse(monthly.text.trim().replaceAll(',', '.')) : ((int.tryParse(count.text.trim()) ?? 0) > 0 && t > d ? ((t - d) / int.parse(count.text.trim())).ceilToDouble() : null),
      });
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أحفظ. شغّل ملف SQL بتاع النسخة دي.', 'Could not save. Run this version\'s SQL file.'));
    }
    reload();
  }

  Future<void> addVisit(Map<String, dynamic> c, Map<String, dynamic>? ch) async {
    final step = TextEditingController();
    final note = TextEditingController();
    final paid = TextEditingController(text: amt(c['monthly_amount']) > 0 ? amt(c['monthly_amount']).toStringAsFixed(amt(c['monthly_amount']) % 1 == 0 ? 0 : 2) : '');
    DateTime? next = DateTime.now().add(const Duration(days: 30));
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: mat.Text(L('زيارة تقويم', 'Ortho visit')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: step, decoration: deco(L('اللي اتعمل (سلك / تغيير / تنضيف)', 'What was done (wire / change)'), Icons.build_circle_outlined)),
              const SizedBox(height: 10),
              TextField(controller: note, decoration: deco(L('ملاحظة (اختياري)', 'Note (optional)'), Icons.notes_rounded)),
              if (ch != null) ...[
                const SizedBox(height: 10),
                TextField(controller: paid, keyboardType: TextInputType.number, decoration: deco(L('اللي دفعه النهارده', 'Paid today'), Icons.payments_outlined)),
              ],
              const SizedBox(height: 10),
              OutlinedButton.icon(onPressed: () async {
                final d = await pick(next);
                if (d != null) setD(() => next = d);
              }, icon: const Icon(Icons.event_available_rounded, size: 18), label: mat.Text(L('الزيارة الجاية: ', 'Next visit: ') + (next == null ? '-' : _dayShort(_ymd(next!))))),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('حفظ', 'Save'))),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      var p = double.tryParse(paid.text.trim().replaceAll(',', '.')) ?? 0;
      if (p < 0) p = 0;
      if (ch != null && p > 0) {
        final room = amt(ch['amount']) - amt(ch['paid_amount']);
        if (p > room) p = room < 0 ? 0 : room;
        if (p > 0) await sb.from('patient_charges').update({'paid_amount': amt(ch['paid_amount']) + p}).eq('id', ch['id']);
      }
      await sb.from('ortho_visits').insert({
        'case_id': c['id'],
        'clinic_id': widget.clinicId,
        'patient_id': pid,
        'visit_date': _ymd(DateTime.now()),
        'step': step.text.trim().isEmpty ? null : step.text.trim(),
        'note': note.text.trim().isEmpty ? null : note.text.trim(),
        'paid': p,
        'next_date': next == null ? null : _ymd(next!),
      });
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ، جرّب تاني.', 'Something went wrong, try again.'));
    }
    reload();
  }

  Future<void> collect(Map<String, dynamic> c, Map<String, dynamic> ch) async {
    final left = amt(ch['amount']) - amt(ch['paid_amount']);
    final m = amt(c['monthly_amount']);
    final v = m > 0 ? (m > left ? left : m) : 0.0;
    final ctl = TextEditingController(text: v > 0 ? v.toStringAsFixed(v % 1 == 0 ? 0 : 2) : '');
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: mat.Text(L('تحصيل قسط', 'Collect installment')),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        mat.Text(L('الباقي دلوقتي: ', 'Left now: ') + money(left), style: TextStyle(color: kMuted)),
        const SizedBox(height: 10),
        TextField(controller: ctl, autofocus: true, keyboardType: TextInputType.number, decoration: deco(L('المبلغ', 'Amount'), Icons.payments_outlined)),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('تحصيل', 'Collect')))],
    ));
    if (ok != true) return;
    var p = double.tryParse(ctl.text.trim().replaceAll(',', '.')) ?? 0;
    if (p > left) p = left;
    if (p <= 0) return;
    try {
      await sb.from('patient_charges').update({'paid_amount': amt(ch['paid_amount']) + p}).eq('id', ch['id']);
      await sb.from('ortho_visits').insert({'case_id': c['id'], 'clinic_id': widget.clinicId, 'patient_id': pid, 'visit_date': _ymd(DateTime.now()), 'step': L('تحصيل قسط', 'Installment'), 'paid': p});
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ، جرّب تاني.', 'Something went wrong, try again.'));
    }
    reload();
  }

  Future<void> editMonthly(Map<String, dynamic> c) async {
    final ctl = TextEditingController(text: amt(c['monthly_amount']) > 0 ? amt(c['monthly_amount']).toStringAsFixed(amt(c['monthly_amount']) % 1 == 0 ? 0 : 2) : '');
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: mat.Text(L('القسط الشهري', 'Monthly installment')),
      content: TextField(controller: ctl, autofocus: true, keyboardType: TextInputType.number, decoration: deco(L('المبلغ (فاضي = بدون قسط)', 'Amount (empty = none)'), Icons.event_repeat_rounded)),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('حفظ', 'Save')))],
    ));
    if (ok != true) return;
    final v = double.tryParse(ctl.text.trim().replaceAll(',', '.')) ?? 0;
    try {
      await sb.from('ortho_cases').update({'monthly_amount': v > 0 ? v : null}).eq('id', c['id']);
    } catch (_) {
      if (mounted) toast(context, L('مقدرتش أحفظ. شغّل ملف SQL بتاع النسخة دي.', 'Could not save. Run this version\'s SQL file.'));
    }
    reload();
  }

  Future<void> finish(Map<String, dynamic> c) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: mat.Text(L('إنهاء الحالة؟', 'Finish this case?')), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('لأ', 'No'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('تم الانتهاء', 'Finish')))]));
    if (ok != true) return;
    try {
      await sb.from('ortho_cases').update({'status': 'done'}).eq('id', c['id']);
    } catch (_) {}
    reload();
  }

  Widget stat(String label, String value, Color c) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(color: c.withAlpha(24), borderRadius: BorderRadius.circular(14)),
          child: Column(children: [mat.Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: c)), const SizedBox(height: 2), mat.Text(label, style: TextStyle(color: kMuted, fontSize: 11.5))]),
        ),
      );

  @override
   Widget build(BuildContext context) {
     // السكرتيرة ملهاش دعوة بالكشف ولا بالشارت ولا بالتقويم.
     if (gStaffMode) return const StaffBlocked();
     return _buildPage(context);
   }
   
   Widget _buildPage(BuildContext context) => Scaffold(
        appBar: AppBar(title: mat.Text(L('تقويم: ', 'Ortho: ') + txt(widget.patient['full_name']), style: const TextStyle(fontWeight: FontWeight.w800)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0),
        body: FutureBuilder<Map<String, dynamic>?>(
          future: f,
          builder: (context, s) {
            if (s.hasError) return Empty(Icons.error_outline, L('الشاشة مش جاهزة. شغّل ملف SQL بتاع النسخة دي الأول.', 'Not ready. Run this version\'s SQL file first.'));
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            final data = s.data;
            if (data == null) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.sentiment_satisfied_alt_rounded, size: 56, color: kPrimary),
                  const SizedBox(height: 12),
                  mat.Text(L('مفيش حالة تقويم للمريض ده', 'No ortho case yet'), style: TextStyle(color: kMuted)),
                  const SizedBox(height: 14),
                  FilledButton.icon(onPressed: startCase, icon: const Icon(Icons.add_rounded), label: mat.Text(L('ابدأ حالة تقويم', 'Start case'))),
                ]),
              );
            }
            final c = data['case'] as Map<String, dynamic>;
            final vs = data['visits'] as List;
            final ch = data['charge'] as Map<String, dynamic>?;
            final start = DateTime.tryParse(txt(c['start_date'])) ?? DateTime.now();
            final months = (c['months'] is num) ? (c['months'] as num).toInt() : 18;
            final elapsed = ((DateTime.now().difference(start).inDays) / 30.4).floor() + 1;
            final shown = elapsed.clamp(1, months < 1 ? 1 : months);
            final done = c['status'] == 'done';
            String? nextDate;
            for (final v in vs) {
              if (v['next_date'] != null) {
                nextDate = txt(v['next_date']);
                break;
              }
            }
            final k = kOrthoKinds[c['kind']] ?? kOrthoKinds['metal']!;
            return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 110), children: [
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: mat.Text(L('تقويم ', 'Braces: ') + L(k[0], k[1]) + (done ? L('  (منتهية)', '  (finished)') : ''), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: kInk))),
                    if (!done) TextButton(onPressed: () => finish(c), child: mat.Text(L('إنهاء الحالة', 'Finish'))),
                  ]),
                  mat.Text(L('بدأت ', 'Started ') + _dayShort(c['start_date']) + (txt(c['goal']).isEmpty ? '' : '  •  ' + txt(c['goal'])), style: TextStyle(color: kMuted, fontSize: 13)),
                  const SizedBox(height: 12),
                  ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(minHeight: 10, value: done ? 1 : shown / (months < 1 ? 1 : months), backgroundColor: kLine, color: kPrimary)),
                  const SizedBox(height: 6),
                  mat.Text(done ? L('اتممت', 'Completed') : L('الشهر $shown من $months', 'Month $shown of $months'), style: TextStyle(color: kMuted, fontSize: 12.5)),
                  if (ch != null) ...[
                    const SizedBox(height: 12),
                    Row(children: [
                      stat(L('الإجمالي', 'Total'), money(ch['amount']), kPrimary),
                      const SizedBox(width: 8),
                      stat(L('المدفوع', 'Paid'), money(ch['paid_amount']), const Color(0xFF16A34A)),
                      const SizedBox(width: 8),
                      stat(L('الباقي', 'Left'), money(amt(ch['amount']) - amt(ch['paid_amount'])), kCoral),
                    ]),
                    const SizedBox(height: 10),
                    Builder(builder: (_) {
                      final left = amt(ch['amount']) - amt(ch['paid_amount']);
                      final m = amt(c['monthly_amount']);
                      final n = m > 0 ? (left / m).ceil() : 0;
                      return Row(children: [
                        Expanded(child: InkWell(
                          onTap: done ? null : () => editMonthly(c),
                          child: mat.Text(m > 0 ? L('القسط الشهري ${money(m)}' + (left > 0 ? '  •  باقي $n قسط' : '  •  خلص السداد'), 'Monthly ${money(m)}' + (left > 0 ? '  •  $n left' : '  •  paid off')) : L('حدد قسط شهري', 'Set monthly installment'), style: TextStyle(color: m > 0 ? kInk : kPrimary, fontWeight: FontWeight.w700, fontSize: 13)),
                        )),
                        if (!done && left > 0) FilledButton.icon(onPressed: () => collect(c, ch), icon: const Icon(Icons.payments_rounded, size: 18), label: mat.Text(L('تحصيل قسط', 'Collect'))),
                      ]);
                    }),
                  ],
                  if (nextDate != null && !done) ...[
                    const SizedBox(height: 12),
                    Row(children: [const Icon(Icons.event_available_rounded, size: 18, color: kPrimary), const SizedBox(width: 6), mat.Text(L('الزيارة الجاية: ', 'Next visit: ') + _dayShort(nextDate), style: TextStyle(fontWeight: FontWeight.w800, color: kInk))]),
                  ],
                ]),
              ),
              Builder(builder: (_) {
                final plan = buildInstPlan(c, ch, vs.fold<double>(0, (a, e) => a + amt(e['paid'])));
                if (plan == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Panel(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      mat.Text(L('جدول الأقساط', 'Installment schedule'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: kInk)),
                      const SizedBox(height: 4),
                      mat.Text(plan.behind > 0 ? L('متأخر: ${money(plan.behind)}', 'Behind: ${money(plan.behind)}') : L('منتظم في الدفع ✓', 'Up to date ✓'), style: TextStyle(color: plan.behind > 0 ? kCoral : const Color(0xFF16A34A), fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (int k = 1; k <= plan.n; k++)
                          Builder(builder: (_) {
                            final paidK = k <= plan.covered;
                            final overdue = !paidK && !plan.due(k).isAfter(DateTime.now());
                            final col = paidK ? const Color(0xFF16A34A) : (overdue ? kCoral : kMuted);
                            return Container(
                              width: 78,
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              decoration: BoxDecoration(color: col.withAlpha(24), borderRadius: BorderRadius.circular(10), border: Border.all(color: col.withAlpha(90))),
                              child: Column(children: [
                                mat.Text(paidK ? '✓' : (overdue ? '!' : '•'), style: TextStyle(color: col, fontWeight: FontWeight.w900)),
                                mat.Text(DateFormat('d MMM', loc).format(plan.due(k)), style: TextStyle(color: col, fontSize: 11.5, fontWeight: FontWeight.w700)),
                                mat.Text(money(plan.monthly), style: TextStyle(color: kMuted, fontSize: 10.5)),
                              ]),
                            );
                          }),
                      ]),
                    ]),
                  ),
                );
              }),
              const SizedBox(height: 16),
              mat.Text(L('الزيارات', 'Visits'), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: kInk)),
              const SizedBox(height: 8),
              if (vs.isEmpty) mat.Text(L('لسه مفيش زيارات. اضغط "زيارة جديدة".', 'No visits yet. Tap "New visit".'), style: TextStyle(color: kMuted)),
              for (final v in vs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    padding: const EdgeInsets.all(12),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(width: 10, height: 10, margin: const EdgeInsets.only(top: 6, left: 4, right: 4), decoration: const BoxDecoration(color: kPrimary, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        mat.Text(_dayShort(v['visit_date']) + (txt(v['step']).isEmpty ? '' : '  •  ' + txt(v['step'])), style: TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                        if (txt(v['note']).isNotEmpty) mat.Text(txt(v['note']), style: TextStyle(color: kMuted, fontSize: 13)),
                        if (amt(v['paid']) > 0) mat.Text(L('دفع ', 'Paid ') + money(v['paid']), style: const TextStyle(color: Color(0xFF16A34A), fontSize: 12.5, fontWeight: FontWeight.w700)),
                      ])),
                    ]),
                  ),
                ),
            ]);
          },
        ),
        floatingActionButton: FutureBuilder<Map<String, dynamic>?>(
          future: f,
          builder: (context, s) {
            final d = s.data;
            if (d == null || (d['case'] as Map)['status'] == 'done') return const SizedBox.shrink();
            return FloatingActionButton.extended(onPressed: () => addVisit(d['case'] as Map<String, dynamic>, d['charge'] as Map<String, dynamic>?), icon: const Icon(Icons.add_rounded), label: mat.Text(L('زيارة جديدة', 'New visit')));
          },
        ),
      );
}

// =================== NEW IN v30: visit day detail ===================
class VisitDetailPage extends StatefulWidget {
  final Map v;
  final Map patient;
  final Future<void> Function(double) onPay;
  const VisitDetailPage({super.key, required this.v, required this.patient, required this.onPay});
  @override
  State<VisitDetailPage> createState() => _VisitDetailPageState();
}

class _VisitDetailPageState extends State<VisitDetailPage> {
  late Map v;
  late Future<Map<String, List<dynamic>>> f;
  @override
  void initState() {
    super.initState();
    v = widget.v;
    f = load();
  }

  Future<Map<String, List<dynamic>>> load() async {
    final pid = widget.patient['id'].toString();
    final d = dt(v['visit_date']);
    final s = DateTime(d.year, d.month, d.day);
    final e = DateTime(d.year, d.month, d.day + 1);
    String iso(DateTime x) => x.toUtc().toIso8601String();
    var charges = <dynamic>[], sessions = <dynamic>[], ortho = <dynamic>[], teeth = <dynamic>[];
    try {
      teeth = List<dynamic>.from(await sb.from('visit_teeth').select().eq('visit_id', v['id']).order('tooth'));
    } catch (_) {}
    try {
      charges = List<dynamic>.from(await sb.from('patient_charges').select().eq('patient_id', pid).gte('created_at', iso(s)).lt('created_at', iso(e)));
    } catch (_) {}
    try {
      sessions = List<dynamic>.from(await sb.from('plan_sessions').select('title, amount, treatment_plans(title, tooth)').eq('patient_id', pid).eq('done', true).gte('done_at', iso(s)).lt('done_at', iso(e)));
    } catch (_) {}
    try {
      ortho = List<dynamic>.from(await sb.from('ortho_visits').select().eq('patient_id', pid).eq('visit_date', DateFormat('yyyy-MM-dd').format(s)));
    } catch (_) {}
    return {'charges': charges, 'sessions': sessions, 'ortho': ortho, 'teeth': teeth};
  }

  Widget sec(String title, IconData i, List<Widget> kids) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(i, size: 20, color: kPrimary), const SizedBox(width: 8), mat.Text(title, style: TextStyle(fontWeight: FontWeight.w900, color: kInk))]),
            const SizedBox(height: 8),
            ...kids,
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: mat.Text(txt(widget.patient['full_name']) + '  •  ' + fmtDay(v['visit_date']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)), backgroundColor: Colors.transparent, foregroundColor: kInk, elevation: 0),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: [
          if (txt(widget.patient['id']).isNotEmpty && (txt(widget.patient['clinic_id']).isNotEmpty || txt(v['clinic_id']).isNotEmpty)) ...[
            PatientQuickRow(key: ValueKey('dqr' + txt(widget.patient['id'])), clinicId: txt(widget.patient['clinic_id']).isNotEmpty ? txt(widget.patient['clinic_id']) : txt(v['clinic_id']), patientId: txt(widget.patient['id']), patient: widget.patient),
            if (!gStaffMode) IntakeCard(key: ValueKey('dic' + txt(widget.patient['id'])), clinicId: txt(widget.patient['clinic_id']).isNotEmpty ? txt(widget.patient['clinic_id']) : txt(v['clinic_id']), patientId: txt(widget.patient['id'])),
            const SizedBox(height: 10),
          ],
          VisitCard(
            v: v,
            showPrivate: !gStaffMode,
            patientName: txt(widget.patient['full_name']),
            onPayAmount: (a) async {
              await widget.onPay(a);
              if (mounted) setState(() => v = {...v, 'paid_amount': a, 'paid': a >= amt(v['fee'])});
            },
          ),
          FutureBuilder<Map<String, List<dynamic>>>(
            future: f,
            builder: (c, s) {
              if (!s.hasData) return const SizedBox.shrink();
              final ch = s.data!['charges']!, se = s.data!['sessions']!, or = s.data!['ortho']!;
              final tt = s.data!['teeth'] ?? const <dynamic>[];
              final sick = [
                for (final x in tt)
                  if (txt(x['status']) != 'healthy') x
              ];
              final healthy = tt.where((x) => txt(x['status']) == 'healthy').length;
              return Column(children: [
                if (tt.isNotEmpty)
                  sec(L('تشخيص اليوم — الأسنان', 'Today’s teeth'), Icons.healing_rounded, [
                    mat.Text(
                      L('اتفحص ${tt.length} سن  •  سليم $healthy  •  فيه مشكلة ${sick.length}',
                          '${tt.length} teeth recorded  •  $healthy healthy  •  ${sick.length} with findings'),
                      style: TextStyle(color: kMuted, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    for (final x in sick)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: (kToothStatus[txt(x['status'])]?[2] as Color?) ?? kPrimary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            mat.Text(
                              L('سن ', 'Tooth ') + txt(x['tooth']) + '  •  ' + txt(kToothStatus[txt(x['status'])]?[0] ?? x['status']),
                              style: TextStyle(fontWeight: FontWeight.w800, color: kInk),
                            ),
                          ]),
                          for (final p in [
                            ['شكوى', txt(x['complaint'])],
                            ['ملاحظة', txt(x['note'])],
                            ['خطة', txt(x['plan'])],
                          ])
                            if (p[1].isNotEmpty)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(start: 16, top: 2),
                                child: mat.Text(p[0] + ': ' + p[1], style: TextStyle(color: kInk, fontSize: 13)),
                              ),
                        ]),
                      ),
                  ]),
                if (se.isNotEmpty)
                  sec(L('جلسات علاج اتعملت', 'Treatment sessions done'), Icons.healing_rounded, [
                    for (final x in se)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: mat.Text(txt(x['title']) + (x['treatment_plans'] is Map && txt((x['treatment_plans'] as Map)['tooth']).isNotEmpty ? '  •  ' + L('سن ', 'Tooth ') + txt((x['treatment_plans'] as Map)['tooth']) : '') + (amt(x['amount']) > 0 ? '  •  ' + money(x['amount']) : ''), style: TextStyle(color: kInk)),
                      ),
                  ]),
                if (or.isNotEmpty)
                  sec(L('تقويم', 'Orthodontics'), Icons.sentiment_satisfied_alt_rounded, [
                    for (final x in or)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: mat.Text([if (txt(x['step']).isNotEmpty) txt(x['step']), if (txt(x['note']).isNotEmpty) txt(x['note']), if (amt(x['paid']) > 0) L('دفع ', 'Paid ') + money(x['paid'])].join('  •  '), style: TextStyle(color: kInk)),
                      ),
                  ]),
                if (ch.isNotEmpty)
                  sec(L('رسوم اتسجلت', 'Charges added'), Icons.payments_outlined, [
                    for (final x in ch)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: mat.Text(txt(x['title']) + '  •  ' + money(x['amount']) + '  •  ' + L('مدفوع ', 'Paid ') + money(x['paid_amount']), style: TextStyle(color: kInk)),
                      ),
                  ]),
              ]);
            },
          ),
        ]),
      );
}

// =================== v35: charts, revenue and services pages, visit edit/delete ===================
class TapBars extends StatefulWidget {
  final List<double> values;
  final List<String> labels;
  final String unit;
  const TapBars({super.key, required this.values, required this.labels, this.unit = ''});
  @override
  State<TapBars> createState() => _TapBarsState();
}

class _TapBarsState extends State<TapBars> {
  int? sel;
  @override
  Widget build(BuildContext context) {
    final v = widget.values;
    final mx = v.fold<double>(0, (a, b) => b > a ? b : a);
    final step = v.length > 7 ? (v.length / 7).ceil() : 1;
    int best = 0;
    for (int i = 0; i < v.length; i++) {
      if (v[i] > v[best]) best = i;
    }
    final i = sel;
    String info;
    if (i == null) {
      info = mx <= 0 ? L('مفيش أرقام في الفترة دي', 'No numbers in this period') : L('الأعلى: ', 'Highest: ') + widget.labels[best] + '  •  ' + money(v[best]) + widget.unit + L('   (اضغط على أي عمود)', '   (tap any bar)');
    } else {
      info = widget.labels[i] + '  •  ' + money(v[i]) + widget.unit;
      if (i > 0 && v[i - 1] > 0) {
        final pct = ((v[i] - v[i - 1]) / v[i - 1] * 100).round();
        info += '  •  ' + (pct >= 0 ? '+' : '') + pct.toString() + '% ' + L('عن اللي قبله', 'vs previous');
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: kPrimary.withAlpha(20), borderRadius: BorderRadius.circular(12)),
        child: mat.Text(info, style: const TextStyle(color: kPrimaryDark, fontWeight: FontWeight.w700, fontSize: 13)),
      ),
      const SizedBox(height: 10),
      SizedBox(
        height: 150,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (int k = 0; k < v.length; k++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => sel = k),
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      height: mx <= 0 ? 3 : (v[k] / mx * 118 + 3),
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        color: sel == k ? kPrimaryDark : (k == best && mx > 0 ? kPrimary : const Color(0xFFB9B0F5)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(height: 16, child: k % step == 0 ? FittedBox(child: mat.Text(widget.labels[k], style: TextStyle(color: kMuted, fontSize: 10))) : null),
                  ]),
                ),
              ),
          ]),
        ),
      ),
    ]);
  }
}

class _Inc {
  final DateTime at;
  final double amount;
  final String kind;
  _Inc(this.at, this.amount, [this.kind = 'v']);
}

// Same money rule as the reports page: paid part of visits (not counted twice if a secretary payment exists) + payments + paid charges.
List<_Inc> collectIncome(List vis, List pays, List chg) {
  final payAppts = {for (final p in pays) if (p['voided'] != true && p['appointment_id'] != null) txt(p['appointment_id'])};
  final out = <_Inc>[];
  for (final v in vis) {
    if (!payAppts.contains(txt(v['appointment_id'])) && v['visit_date'] != null) out.add(_Inc(dt(v['visit_date']).toLocal(), vPaid(v)));
  }
  for (final p in pays) {
    if (p['voided'] != true && p['created_at'] != null) out.add(_Inc(dt(p['created_at']).toLocal(), amt(p['amount'])));
  }
  for (final c in chg) {
    if (c['created_at'] != null) out.add(_Inc(dt(c['created_at']).toLocal(), amt(c['paid_amount']), 'c'));
  }
  return out;
}

class RevenuePage extends StatefulWidget {
  final String clinicId;
  const RevenuePage({super.key, required this.clinicId});
  @override
  State<RevenuePage> createState() => _RevenuePageState();
}

class _RevenuePageState extends State<RevenuePage> {
  String mode = 'days';
  late Future<List<_Inc>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<_Inc>> load() async {
    final n = DateTime.now();
    final s = DateTime(n.year, n.month - 11, 1).toUtc().toIso8601String();
    final vis = List<dynamic>.from(await sb.from('visits').select('visit_date, appointment_id, fee, paid, paid_amount').eq('clinic_id', widget.clinicId).gte('visit_date', s));
    final pays = List<dynamic>.from(await sb.from('payments').select('created_at, amount, voided, appointment_id').eq('clinic_id', widget.clinicId).gte('created_at', s));
    final chg = List<dynamic>.from(await sb.from('patient_charges').select('created_at, amount, paid_amount').eq('clinic_id', widget.clinicId).gte('created_at', s));
    return collectIncome(vis, pays, chg);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, L('الإيراد والمقارنة', 'Revenue & comparison')),
        body: FutureBuilder<List<_Inc>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            final n = DateTime.now();
            final inc = s.data!;
            List<double> vals;
            List<String> labels;
            String sub;
            if (mode == 'hours') {
              vals = List<double>.filled(24, 0);
              final from = DateTime(n.year, n.month, n.day - 29);
              for (final x in inc) {
                if (!x.at.isBefore(from)) vals[x.at.hour] += x.amount;
              }
              labels = [for (int h = 0; h < 24; h++) h.toString()];
              sub = L('ساعات الذروة: الإيراد حسب ساعة اليوم، آخر 30 يوم', 'Rush hours: revenue by hour of day, last 30 days');
            } else if (mode == 'months') {
              vals = List<double>.filled(12, 0);
              labels = [for (int k = 0; k < 12; k++) DateFormat('MMM', loc).format(DateTime(n.year, n.month - 11 + k, 1))];
              for (final x in inc) {
                final idx = (x.at.year - n.year) * 12 + x.at.month - (n.month - 11);
                if (idx >= 0 && idx < 12) vals[idx] += x.amount;
              }
              sub = L('مقارنة الشهور: آخر 12 شهر', 'Months: last 12 months');
            } else {
              vals = List<double>.filled(14, 0);
              final start = DateTime(n.year, n.month, n.day - 13);
              labels = [for (int k = 0; k < 14; k++) DateFormat('d/M', loc).format(DateTime(n.year, n.month, n.day - 13 + k))];
              for (final x in inc) {
                final idx = DateTime(x.at.year, x.at.month, x.at.day).difference(start).inDays;
                if (idx >= 0 && idx < 14) vals[idx] += x.amount;
              }
              sub = L('مقارنة الأيام: آخر 14 يوم', 'Days: last 14 days');
            }
            final total = vals.fold<double>(0, (a, b) => a + b);
            return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              Wrap(spacing: 8, children: [
                for (final m in const ['days', 'months', 'hours'])
                  ChoiceChip(
                    label: mat.Text(m == 'days' ? L('الأيام', 'Days') : m == 'months' ? L('الشهور', 'Months') : L('ساعات الذروة', 'Rush hours')),
                    selected: mode == m,
                    onSelected: (_) => setState(() => mode = m),
                  ),
              ]),
              const SizedBox(height: 12),
              Panel(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  mat.Text(sub, style: TextStyle(color: kMuted, fontSize: 13)),
                  const SizedBox(height: 4),
                  mat.Text(money(total), style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: kInk)),
                  const SizedBox(height: 14),
                  TapBars(key: ValueKey(mode), values: vals, labels: labels),
                ]),
              ),
            ]);
          },
        ),
      );
}

class ServicesPage extends StatefulWidget {
  final String clinicId;
  const ServicesPage({super.key, required this.clinicId});
  @override
  State<ServicesPage> createState() => _ServicesPageState();
}

class _ServicesPageState extends State<ServicesPage> {
  int days = 30;
  late Future<Map<String, List<Map>>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<Map<String, List<Map>>> load() async {
    final n = DateTime.now();
    final s = DateTime(n.year, n.month, n.day - days + 1).toUtc().toIso8601String();
    final chg = List<dynamic>.from(await sb.from('patient_charges').select('created_at, title, amount, patient_id, patients(full_name)').eq('clinic_id', widget.clinicId).gte('created_at', s).order('created_at', ascending: false));
    final vis = List<dynamic>.from(await sb.from('visits').select('visit_date, fee, patient_id, patients(full_name)').eq('clinic_id', widget.clinicId).gte('visit_date', s).order('visit_date', ascending: false));
    final out = <String, List<Map>>{};
    for (final c in chg) {
      final t = txt(c['title']).split(' - ').first.trim();
      if (t.isEmpty) continue;
      out.putIfAbsent(t, () => []).add({'at': c['created_at'], 'amount': amt(c['amount']), 'pid': c['patient_id'], 'name': c['patients'] is Map ? txt(c['patients']['full_name']) : ''});
    }
    for (final v in vis) {
      if (amt(v['fee']) <= 0) continue;
      out.putIfAbsent('كشف', () => []).add({'at': v['visit_date'], 'amount': amt(v['fee']), 'pid': v['patient_id'], 'name': v['patients'] is Map ? txt(v['patients']['full_name']) : ''});
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    const cols = [Color(0xFF8B7CF6), Color(0xFF93C5FD), Color(0xFFF5C98B), Color(0xFF86D9B5), Color(0xFFF9A8D4), Color(0xFFA5B4FC)];
    return Scaffold(
      appBar: pageBar(context, L('تفاصيل الخدمات', 'Services in detail')),
      body: FutureBuilder<Map<String, List<Map>>>(
        future: f,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
          double tot(List<Map> l) => l.fold<double>(0, (a, e) => a + amt(e['amount']));
          final entries = s.data!.entries.toList()..sort((a, b) => tot(b.value).compareTo(tot(a.value)));
          return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
            Wrap(spacing: 8, children: [
              for (final d in const [7, 30, 90, 365])
                ChoiceChip(
                  label: mat.Text(d == 7 ? L('أسبوع', 'Week') : d == 30 ? L('شهر', 'Month') : d == 90 ? L('3 شهور', '3 months') : L('سنة', 'Year')),
                  selected: days == d,
                  onSelected: (_) => setState(() {
                    days = d;
                    f = load();
                  }),
                ),
            ]),
            const SizedBox(height: 12),
            if (entries.isEmpty) const Empty(Icons.pie_chart_outline_rounded, 'مفيش خدمات في الفترة دي'),
            if (entries.isNotEmpty)
              Panel(
                child: Center(
                  child: SizedBox(
                    width: 170,
                    height: 170,
                    child: Stack(alignment: Alignment.center, children: [
                      CustomPaint(size: const Size(170, 170), painter: _DonutPainter([for (final e in entries) tot(e.value)], cols)),
                      Column(mainAxisSize: MainAxisSize.min, children: [
                        mat.Text(money(entries.fold<double>(0, (a, e) => a + tot(e.value))), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: kInk)),
                        mat.Text(L('${entries.length} خدمات', '${entries.length} services'), style: TextStyle(color: kMuted, fontSize: 12)),
                      ]),
                    ]),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            for (int i = 0; i < entries.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(
                  padding: EdgeInsets.zero,
                  child: Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      leading: Container(width: 12, height: 12, decoration: BoxDecoration(color: cols[i % cols.length], shape: BoxShape.circle)),
                      title: mat.Text(entries[i].key, style: TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                      subtitle: mat.Text(L('${entries[i].value.length} مرة', '${entries[i].value.length} times') + '  •  ' + money(tot(entries[i].value)), style: TextStyle(color: kMuted, fontSize: 12.5)),
                      children: [
                        for (final e in entries[i].value)
                          ListTile(
                            dense: true,
                            leading: Avatar(txt(e['name'])),
                            title: mat.Text(txt(e['name']).isEmpty ? '-' : txt(e['name']), style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: mat.Text(fmtDay(e['at'])),
                            trailing: mat.Text(money(e['amount']), style: const TextStyle(fontWeight: FontWeight.w800, color: kPrimaryDark)),
                            onTap: e['pid'] == null ? null : () => openPatient(context, widget.clinicId, e['pid']),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }
}

Future<bool> editVisitDialog(BuildContext context, Map v) async {
  final comp = TextEditingController(text: txt(v['complaint']));
  final diag = TextEditingController(text: txt(v['diagnosis']));
  final notes = TextEditingController(text: txt(v['notes']));
  String n0(dynamic x) => amt(x) == amt(x).roundToDouble() ? amt(x).toStringAsFixed(0) : amt(x).toString();
  final fee = TextEditingController(text: n0(v['fee']));
  final paid = TextEditingController(text: n0(vPaid(v)));
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: mat.Text(L('تعديل الزيارة', 'Edit visit')),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 360,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: comp, decoration: deco(L('الشكوى', 'Complaint'), Icons.sick_outlined)),
            const SizedBox(height: 10),
            TextField(controller: diag, decoration: deco(L('التشخيص', 'Diagnosis'), Icons.fact_check_outlined)),
            const SizedBox(height: 10),
            TextField(controller: notes, decoration: deco(L('ملاحظات', 'Notes'), Icons.notes_rounded)),
            const SizedBox(height: 10),
            TextField(controller: fee, keyboardType: TextInputType.number, decoration: deco(L('سعر الكشف', 'Fee'), Icons.payments_outlined)),
            const SizedBox(height: 10),
            TextField(controller: paid, keyboardType: TextInputType.number, decoration: deco(L('المدفوع', 'Paid'), Icons.price_check_rounded)),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('حفظ', 'Save'))),
      ],
    ),
  );
  if (ok != true) return false;
  final fv = double.tryParse(fee.text.trim().replaceAll(',', '.')) ?? 0;
  final pv = double.tryParse(paid.text.trim().replaceAll(',', '.')) ?? 0;
  try {
    await sb.from('visits').update({'complaint': comp.text.trim(), 'diagnosis': diag.text.trim(), 'notes': notes.text.trim(), 'fee': fv, 'paid_amount': pv, 'paid': pv >= fv}).eq('id', v['id']);
    if (context.mounted) toast(context, L('تم التعديل ✅', 'Saved ✅'));
    return true;
  } catch (e) {
    if (context.mounted) toast(context, L('مقدرتش أعدل الزيارة. شغّل ملف SQL بتاع النسخة دي.', 'Could not edit. Run this version\'s SQL file.'));
    return false;
  }
}

Future<bool> deleteVisitDialog(BuildContext context, Map v) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: mat.Text(L('حذف الزيارة؟', 'Delete this visit?')),
      content: mat.Text(L('هتتحذف الزيارة بتاريخ ' + fmtDay(v['visit_date']) + ' مع الروشتة بتاعتها نهائيا، ومينفعش ترجعها.', 'The visit of ' + fmtDay(v['visit_date']) + ' and its prescription will be deleted for good.')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('لا', 'No'))),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)), onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('احذف', 'Delete'))),
      ],
    ),
  );
  if (ok != true) return false;
  try {
    await sb.from('visits').delete().eq('id', v['id']);
    if (context.mounted) toast(context, L('اتحذفت الزيارة', 'Visit deleted'));
    return true;
  } catch (e) {
    if (context.mounted) toast(context, L('مقدرتش أحذف الزيارة. شغّل ملف SQL بتاع النسخة دي.', 'Could not delete. Run this version\'s SQL file.'));
    return false;
  }
}

// =================== v36: installment schedule + monthly alert ===================
/// بند ٧: رسالة تأخير القسط — من غير أي مبلغ ومن غير إجمالي المديونية.
String orthoLateMsg(String name) {
  final clinic = gClinicName.trim().isEmpty ? '' : gClinicName.trim();
  return 'السلام عليكم يا $name، أتمنى تكون بخير 🌷\n'
      'بنفكرك بلطف إن قسط التقويم الشهري مستحق ومحتاج تحويله في أقرب وقت يناسبك.\n'
      'ولو حوّلته فعلاً، ابعتلنا صورة التحويل علشان نسجّله.\n'
      'شكراً لتعاونك وثقتك فينا 🙏' + (clinic.isEmpty ? '' : '\n' + clinic);
}

class InstPlan {
  final double total, paid, down, monthly;
  final DateTime start;
  final int n;
  InstPlan(this.total, this.paid, this.down, this.monthly, this.start, this.n);
  DateTime due(int k) => DateTime(start.year, start.month + k, start.day > 28 ? 28 : start.day);
  int get dueCount {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    int c = 0;
    for (int k = 1; k <= n; k++) {
      if (!due(k).isAfter(today)) c++;
    }
    return c;
  }
  double get expected {
    final e = down + monthly * dueCount;
    return e > total ? total : e;
  }
  double get behind => (expected - paid) > 0.5 ? expected - paid : 0;
  int get behindCount => monthly <= 0 ? 0 : (behind / monthly).ceil();
  double get left => total - paid > 0 ? total - paid : 0;
  // How many installments are fully covered by what was paid beyond the down payment.
  int get covered => monthly <= 0 ? 0 : ((paid - down) / monthly + 0.0001).floor().clamp(0, n);
  DateTime? get nextDue {
    for (int k = covered + 1; k <= n; k++) {
      return due(k);
    }
    return null;
  }
  int get overdueDays {
    if (behind <= 0) return 0;
    final k = covered + 1;
    final d = due(k <= n ? k : n);
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).difference(d).inDays;
  }
}

InstPlan? buildInstPlan(Map c, Map? ch, double visitsPaid) {
  if (ch == null) return null;
  final m = amt(c['monthly_amount']);
  if (m <= 0) return null;
  final total = amt(ch['amount']);
  final paid = amt(ch['paid_amount']);
  var down = c['down_amount'] != null ? amt(c['down_amount']) : (paid - visitsPaid);
  if (down < 0) down = 0;
  if (down > total) down = total;
  final n = ((total - down) / m).ceil();
  final start = DateTime.tryParse(txt(c['start_date'])) ?? DateTime.now();
  return InstPlan(total, paid, down, m, start, n < 1 ? 1 : n);
}

class InstallmentsCard extends StatefulWidget {
  final String clinicId;
  const InstallmentsCard({super.key, required this.clinicId});
  @override
  State<InstallmentsCard> createState() => _InstallmentsCardState();
}

class _InstallmentsCardState extends State<InstallmentsCard> {
  late Future<List<Map<String, dynamic>>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<Map<String, dynamic>>> load() async {
    final out = <Map<String, dynamic>>[];
    try {
      final cs = List<dynamic>.from(await sb
          .from('ortho_cases')
          .select(gStaffMode
              ? 'id, clinic_id, patient_id, monthly_amount, start_date, down_amount, charge_id, patients(id, full_name, phone)'
              : '*, patients(*)')
          .eq('clinic_id', widget.clinicId)
          .neq('status', 'done'));
      for (final c in cs) {
        if (amt(c['monthly_amount']) <= 0 || c['charge_id'] == null) continue;
        final ch = await sb.from('patient_charges').select(gStaffMode ? 'id, amount, paid_amount' : '*').eq('id', c['charge_id']).maybeSingle();
        if (ch == null) continue;
        double vp = 0;
        if (c['down_amount'] == null) {
          final vs = List<dynamic>.from(await sb.from('ortho_visits').select('paid').eq('case_id', c['id']));
          vp = vs.fold<double>(0, (a, e) => a + amt(e['paid']));
        }
        final plan = buildInstPlan(c as Map, ch as Map, vp);
        if (plan == null || plan.left <= 0) continue;
        out.add({'case': c, 'charge': ch, 'plan': plan});
      }
    } catch (_) {}
    out.sort((a, b) => (b['plan'] as InstPlan).behind.compareTo((a['plan'] as InstPlan).behind));
    return out;
  }

  // بند ٧: السكرتيرة بتشوف فلوس القسط بس — مفيش كشف ولا خطة علاج.
  void staffSheet(Map<String, dynamic> e, InstPlan p, Map pt) {
    final name = txt(pt['full_name']);
    final left = p.n - p.covered;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: kSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(left: 18, right: 18, top: 18, bottom: MediaQuery.of(context).viewInsets.bottom + 18),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          mat.Text(name, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: kInk)),
          const SizedBox(height: 10),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              mat.Text(L('متأخر: ${money(p.behind)}', 'Behind: ${money(p.behind)}'), style: const TextStyle(color: kCoral, fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 6),
              mat.Text(L('القسط الشهري: ${money(p.monthly)}  •  باقي $left قسط', 'Monthly: ${money(p.monthly)}  •  $left left'), style: TextStyle(color: kInk, fontWeight: FontWeight.w700)),
              if (p.overdueDays > 0) Padding(padding: const EdgeInsets.only(top: 4), child: mat.Text(L('من ${p.overdueDays} يوم', '${p.overdueDays} days late'), style: TextStyle(color: kMuted, fontSize: 12.5))),
            ]),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              receive(e);
            },
            icon: const Icon(Icons.payments_rounded),
            label: mat.Text(L('تحصيل القسط', 'Collect installment')),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: txt(pt['phone']).trim().isEmpty
                ? null
                : () => openUrl('https://wa.me/' + waPhone(txt(pt['phone'])) + '?text=' + Uri.encodeComponent(orthoLateMsg(name))),
            icon: const Icon(Icons.chat_rounded, color: Color(0xFF16A34A)),
            label: mat.Text(L('رسالة واتساب (من غير أي مبلغ)', 'WhatsApp message (no amounts)')),
          ),
        ]),
      ),
    );
  }

  Future<void> receive(Map<String, dynamic> e) async {
    final plan = e['plan'] as InstPlan;
    final c = e['case'] as Map;
    final ch = e['charge'] as Map;
    final a = plan.monthly > plan.left ? plan.left : plan.monthly;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: mat.Text(L('تأكيد استلام قسط', 'Confirm installment received')),
        content: mat.Text(L('${txt(c['patients']['full_name'])} حوّل ${money(a)}؟', 'Did ${txt(c['patients']['full_name'])} pay ${money(a)}?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('لأ', 'No'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('أيوه، استلمت', 'Yes, received'))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await sb.from('patient_charges').update({'paid_amount': amt(ch['paid_amount']) + a}).eq('id', ch['id']);
      await sb.from('ortho_visits').insert({'case_id': c['id'], 'clinic_id': widget.clinicId, 'patient_id': c['patient_id'], 'visit_date': _ymd(DateTime.now()), 'step': L('تحصيل قسط', 'Installment'), 'paid': a});
    } catch (_) {
      if (mounted) toast(context, L('حصل خطأ، جرّب تاني.', 'Something went wrong, try again.'));
    }
    if (mounted) setState(() => f = load());
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<Map<String, dynamic>>>(
        future: f,
        builder: (c, s) {
          final list = s.data ?? [];
          if (list.isEmpty) return const SizedBox.shrink();
          final late = list.where((e) => (e['plan'] as InstPlan).behind > 0).toList();
          final ok = list.length - late.length;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Panel(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: gStaffMode ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => InstallmentsOverviewPage(clinicId: widget.clinicId))).then((_) => setState(() => f = load())),
                  child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: (late.isEmpty ? const Color(0xFF16A34A) : kCoral).withAlpha(30), borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.event_repeat_rounded, color: late.isEmpty ? const Color(0xFF16A34A) : kCoral, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: mat.Text(L('أقساط التقويم', 'Ortho installments'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk))),
                  if (late.isNotEmpty) mat.Text(L('${late.length} مستحق', '${late.length} due'), style: const TextStyle(color: kCoral, fontWeight: FontWeight.w800)),
                  if (!gStaffMode) Icon(Icons.chevron_left_rounded, color: kMuted),
                ])),
                const SizedBox(height: 8),
                if (late.isEmpty) mat.Text(L('كل المرضى دافعين أقساطهم ✓', 'Everyone is up to date ✓'), style: const TextStyle(color: Color(0xFF16A34A), fontWeight: FontWeight.w700)),
                for (final e in late)
                  Builder(builder: (_) {
                    final p = e['plan'] as InstPlan;
                    final pt = (e['case'] as Map)['patients'];
                    final name = pt is Map ? txt(pt['full_name']) : '';
                    final days = p.overdueDays;
                    return Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(children: [
                        Expanded(
                          child: InkWell(
                            onTap: pt is Map
                                ? () {
                                    if (gStaffMode) {
                                      staffSheet(e, p, pt);
                                      return;
                                    }
                                    Navigator.push(context, MaterialPageRoute(builder: (_) => OrthoPage(clinicId: widget.clinicId, patient: pt))).then((_) => setState(() => f = load()));
                                  }
                                : null,
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              mat.Text(name, style: TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                              mat.Text(
                                  L('لسه ماحولش ${money(p.behind)}', 'Not paid yet: ${money(p.behind)}') + (days > 0 ? L('  •  من $days يوم', '  •  $days days ago') : L('  •  مستحق النهاردة', '  •  due today')),
                                  style: const TextStyle(color: kCoral, fontSize: 12.5, fontWeight: FontWeight.w600)),
                            ]),
                          ),
                        ),
                        if (pt is Map && txt(pt['phone']).trim().isNotEmpty)
                          IconButton(
                            tooltip: L('رسالة واتساب', 'WhatsApp message'),
                            onPressed: () => openUrl('https://wa.me/' + waPhone(txt(pt['phone'])) + '?text=' + Uri.encodeComponent(orthoLateMsg(name))),
                            icon: const Icon(Icons.chat_rounded, color: Color(0xFF16A34A)),
                          ),
                        FilledButton(onPressed: () => receive(e), style: FilledButton.styleFrom(visualDensity: VisualDensity.compact), child: mat.Text(L('حوّل ✓', 'Paid ✓'))),
                      ]),
                    );
                  }),
                if (late.isNotEmpty && ok > 0)
                  Padding(padding: const EdgeInsets.only(top: 10), child: mat.Text(L('$ok مريض تانيين منتظمين ✓', '$ok others are up to date ✓'), style: TextStyle(color: kMuted, fontSize: 12.5))),
              ]),
            ),
          );
        },
      );
}

Future<List<Map<String, dynamic>>> loadInstallments(String clinicId) async {
  final out = <Map<String, dynamic>>[];
  try {
    final cs = List<dynamic>.from(await sb
        .from('ortho_cases')
        .select(gStaffMode
            ? 'id, clinic_id, patient_id, monthly_amount, start_date, down_amount, charge_id, patients(id, full_name, phone)'
            : '*, patients(*)')
        .eq('clinic_id', clinicId)
        .neq('status', 'done'));
    for (final c in cs) {
      if (amt(c['monthly_amount']) <= 0 || c['charge_id'] == null) continue;
      final ch = await sb.from('patient_charges').select(gStaffMode ? 'id, amount, paid_amount' : '*').eq('id', c['charge_id']).maybeSingle();
      if (ch == null) continue;
      double vp = 0;
      if (c['down_amount'] == null) {
        final vs = List<dynamic>.from(await sb.from('ortho_visits').select('paid').eq('case_id', c['id']));
        vp = vs.fold<double>(0, (a, e) => a + amt(e['paid']));
      }
      final plan = buildInstPlan(c as Map, ch as Map, vp);
      if (plan == null || plan.left <= 0) continue;
      out.add({'case': c, 'charge': ch, 'plan': plan});
    }
  } catch (_) {}
  return out;
}

class InstallmentsOverviewPage extends StatefulWidget {
  final String clinicId;
  const InstallmentsOverviewPage({super.key, required this.clinicId});
  @override
  State<InstallmentsOverviewPage> createState() => _InstallmentsOverviewPageState();
}

class _InstallmentsOverviewPageState extends State<InstallmentsOverviewPage> {
  late Future<List<Map<String, dynamic>>> f;
  @override
  void initState() {
    super.initState();
    f = loadInstallments(widget.clinicId);
  }

  Widget row(Map<String, dynamic> e, Color col, String line) {
    final p = e['plan'] as InstPlan;
    final pt = (e['case'] as Map)['patients'];
    final name = pt is Map ? txt(pt['full_name']) : '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        onTap: pt is Map ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => OrthoPage(clinicId: widget.clinicId, patient: pt))).then((_) => setState(() => f = loadInstallments(widget.clinicId))) : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: mat.Text(name, style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 15))),
            mat.Text(money(p.monthly) + L(' / شهر', ' / mo'), style: TextStyle(color: kMuted, fontSize: 12.5)),
          ]),
          const SizedBox(height: 4),
          mat.Text(line, style: TextStyle(color: col, fontWeight: FontWeight.w700, fontSize: 13)),
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(minHeight: 8, value: p.total <= 0 ? 0 : (p.paid / p.total).clamp(0.0, 1.0), backgroundColor: kLine, color: col)),
          const SizedBox(height: 4),
          mat.Text(L('مدفوع ${money(p.paid)} من ${money(p.total)}', 'Paid ${money(p.paid)} of ${money(p.total)}'), style: TextStyle(color: kMuted, fontSize: 12)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, L('أقساط التقويم', 'Ortho installments')),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            final list = s.data ?? [];
            if (list.isEmpty) return const Empty(Icons.event_repeat_rounded, 'مفيش أقساط تقويم شغالة دلوقتي');
            final now = DateTime.now();
            final late = list.where((e) => (e['plan'] as InstPlan).behind > 0).toList()..sort((a, b) => (b['plan'] as InstPlan).behind.compareTo((a['plan'] as InstPlan).behind));
            final okList = list.where((e) => (e['plan'] as InstPlan).behind <= 0).toList()..sort((a, b) => ((a['plan'] as InstPlan).nextDue ?? DateTime(2100)).compareTo((b['plan'] as InstPlan).nextDue ?? DateTime(2100)));
            // expected collections for this month and the next two
            final months = [for (int k = 0; k < 3; k++) DateTime(now.year, now.month + k, 1)];
            final sums = List<double>.filled(3, 0);
            for (final e in list) {
              final p = e['plan'] as InstPlan;
              for (int k = p.covered + 1; k <= p.n; k++) {
                final d = p.due(k);
                for (int i = 0; i < 3; i++) {
                  if (d.year == months[i].year && d.month == months[i].month) sums[i] += k == p.n ? (p.total - p.down - p.monthly * (p.n - 1)) : p.monthly;
                }
              }
            }
            return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              Row(children: [
                for (int i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(color: kPrimary.withAlpha(i == 0 ? 36 : 18), borderRadius: BorderRadius.circular(14)),
                      child: Column(children: [
                        mat.Text(DateFormat('MMMM', loc).format(months[i]), style: TextStyle(color: kMuted, fontSize: 12)),
                        mat.Text(money(sums[i]), style: const TextStyle(fontWeight: FontWeight.w900, color: kPrimaryDark, fontSize: 14)),
                        mat.Text(L('المتوقع', 'Expected'), style: TextStyle(color: kMuted, fontSize: 10.5)),
                      ]),
                    ),
                  ),
                ],
              ]),
              if (late.isNotEmpty) SectionTitle(L('عليهم قسط مستحق', 'Due now')),
              for (final e in late) row(e, kCoral, L('لسه ماحولش ${money((e['plan'] as InstPlan).behind)}', 'Not paid: ${money((e['plan'] as InstPlan).behind)}')),
              if (okList.isNotEmpty) SectionTitle(L('دافعين ومنتظمين', 'Paid and up to date')),
              for (final e in okList)
                row(e, const Color(0xFF16A34A), (e['plan'] as InstPlan).nextDue == null ? L('خلّص السداد', 'Paid off') : L('القسط الجاي ', 'Next installment ') + DateFormat('d MMMM', loc).format((e['plan'] as InstPlan).nextDue!) + L('  •  باقي ${(e['plan'] as InstPlan).n - (e['plan'] as InstPlan).covered} قسط', '  •  ${(e['plan'] as InstPlan).n - (e['plan'] as InstPlan).covered} left')),
            ]);
          },
        ),
      );
}

// =================== v38: inventory + purchases (inside Accounts) ===================
// استهلاك سريع من شاشة الكشف: صنف + كمية، وبيتسجل مربوطة بالمريض/الموعد لو موجودين.
Future<void> consumeStockQuick(BuildContext context, String clinicId,
    {String? patientName, String? appointmentId}) async {
  List<dynamic> items = [];
  try {
    items = List<dynamic>.from(await sb.from('stock_items').select().eq('clinic_id', clinicId).order('name'));
  } catch (_) {}
  if (!context.mounted) return;
  if (items.isEmpty) {
    toast(context, L('مفيش أصناف في المخزون. ضيفها من الإعدادات ← المخزون.', 'No items in stock. Add them in Settings → Inventory.'));
    return;
  }
  Map? item;
  final qty = TextEditingController(text: '1');
  String fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setD) => AlertDialog(
        title: mat.Text(L('استهلك من المخزون', 'Use from stock')),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            if ((patientName ?? '').isNotEmpty)
              mat.Text(L('هيتسجل على: $patientName', 'Recorded for: $patientName'), style: TextStyle(color: kMuted, fontSize: 12.5)),
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final it in items)
                ChoiceChip(
                  label: mat.Text(txt(it['name']) + ' (' + fmt(amt(it['qty'])) + ')', style: const TextStyle(fontSize: 12)),
                  selected: item != null && item!['id'] == it['id'],
                  onSelected: (v) => setD(() => item = v ? it as Map : null),
                ),
            ]),
            const SizedBox(height: 10),
            TextField(controller: qty, keyboardType: TextInputType.number, decoration: deco(L('الكمية المستخدمة', 'Quantity used'), Icons.numbers_rounded)),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))),
          FilledButton(onPressed: item == null ? null : () => Navigator.pop(ctx, true), child: mat.Text(L('خصم', 'Deduct'))),
        ],
      ),
    ),
  );
  if (ok != true || item == null) return;
  final q = double.tryParse(qty.text.trim().replaceAll(',', '.')) ?? 0;
  if (q <= 0) {
    if (context.mounted) toast(context, L('اكتب كمية صح', 'Enter a valid quantity'));
    return;
  }
  final have = amt(item!['qty']);
  if (q > have) {
    if (!context.mounted) return;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: mat.Text(L('الكمية أكبر من المتاح', 'Not enough in stock')),
        content: mat.Text(L('المتاح ${fmt(have)} بس، وانت بتسجل ${fmt(q)}. لو كملت، المتاح هيتصفّر.',
            'Only ${fmt(have)} in stock, and you are recording ${fmt(q)}. If you continue, stock will be set to zero.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('رجوع', 'Back'))),
          FilledButton(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
              onPressed: () => Navigator.pop(ctx, true),
              child: mat.Text(L('كمّل وصفّر المتاح', 'Continue and zero it'))),
        ],
      ),
    );
    if (go != true) return;
  }
  final left = have - q < 0 ? 0.0 : have - q;
  final bits = <String>['استهلاك من شاشة الكشف'];
  if ((patientName ?? '').isNotEmpty) bits.add(patientName!);
  if ((appointmentId ?? '').isNotEmpty) bits.add('موعد ' + appointmentId!);
  try {
    await sb.from('stock_usage').insert({
      'clinic_id': clinicId,
      'item_id': item!['id'],
      'qty': q,
      'note': bits.join(' • '),
      'used_on': isoDate(DateTime.now()),
    });
    await sb.from('stock_items').update({'qty': left}).eq('id', item!['id']);
    if (context.mounted) {
      final mn = amt(item!['min_qty']);
      toast(
          context,
          mn > 0 && left <= mn
              ? L('⚠ ${txt(item!['name'])} قرّب يخلص: فاضل ${fmt(left)}', '⚠ ${txt(item!['name'])} running low: ${fmt(left)} left')
              : L('اتخصم من المخزون ✅', 'Deducted from stock ✅'));
    }
  } catch (e) {
    if (context.mounted) toast(context, L('مقدرناش نسجل الاستهلاك', "Couldn't record the usage"));
  }
}

// ---------------- أقساط التقويم (تاب السكرتيرة) ----------------
// بتقرا من view `ortho_dues` (ميجريشن v47): قسط برقم وتاريخ استحقاق ومبلغ وحالة.
// لو v47 لسه مش متشغّل، الشاشة بتفضل شغالة وبتقول كده، وبتودّي على صفحة الأقساط القديمة.
class OrthoDuesPage extends StatefulWidget {
  final String clinicId;
  const OrthoDuesPage({super.key, required this.clinicId});
  @override
  State<OrthoDuesPage> createState() => _OrthoDuesPageState();
}

class _OrthoDuesPageState extends State<OrthoDuesPage> {
  late Future<Map<String, dynamic>> f;
  String mode = 'late'; // late | week | next | all
  final Map<String, String> _pendingRef = {};   // مرجع ثابت لكل محاولة تحصيل
  Timer? _auto;
  AppLifecycleListener? _life;

  @override
  void initState() {
    super.initState();
    f = load();
    _autoStart();
  }

  void _autoStart() {
    _auto?.cancel();
    _auto = Timer.periodic(const Duration(seconds: 90), (_) {
      if (autoAllowed('ortho')) _autoReload();
    });
    _life?.dispose();
    _life = AppLifecycleListener(onResume: _autoReload);
  }

  void _autoReload() {
    if (!mounted) return;
    setState(() => f = load());
  }

  @override
  void dispose() {
    _auto?.cancel();
    _life?.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> load() async {
    List<Map<String, dynamic>> rows = [];
    String? e;
    try {
      final r = await sb.from('ortho_dues').select().eq('clinic_id', widget.clinicId).order('due_on');
      rows = List<Map<String, dynamic>>.from(r);
    } catch (x) {
      e = x.toString();
    }
    int legacy = 0;
    if (rows.isEmpty) {
      try {
        legacy = (await loadInstallments(widget.clinicId)).length;
      } catch (_) {}
    }
    return {'rows': rows, 'legacy': legacy, 'err': e};
  }

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool isLate(Map r) => r['is_late'] == true;
  double remaining(Map r) => amt(r['amount']) - amt(r['paid_amount']);

  Future<void> collect(Map r) async {
    final rem = remaining(r);
    if (rem <= 0.009) {
      toast(context, L('القسط ده متسدد بالكامل.', 'This installment is fully paid.'));
      return;
    }
    final ctl = TextEditingController(text: rem.toStringAsFixed(rem % 1 == 0 ? 0 : 2));
    String method = 'cash';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: mat.Text(L('تحصيل قسط ${txt(r['seq'])}', 'Collect installment ${txt(r['seq'])}')),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            mat.Text(txt(r['full_name']) + '  •  ' + L('باقي ', 'Left ') + money(rem), style: TextStyle(color: kMuted, fontSize: 12.5)),
            const SizedBox(height: 12),
            TextField(controller: ctl, autofocus: true, keyboardType: TextInputType.number, decoration: deco(L('المبلغ', 'Amount'), Icons.payments_outlined)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (final m in [['cash', L('كاش', 'Cash')], ['card', L('فيزا', 'Card')], ['wallet', L('محفظة', 'Wallet')], ['transfer', L('تحويل', 'Transfer')]])
                ChoiceChip(
                  label: Text(m[1] as String),
                  selected: method == m[0],
                  onSelected: (_) => setD(() => method = m[0] as String),
                ),
            ]),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('تحصيل', 'Collect'))),
          ],
        ),
      ),
    );
    if (ok != true) return;
    var paid = double.tryParse(ctl.text.trim().replaceAll(',', '.')) ?? 0;
    if (paid <= 0) return;
    /* مش بنقص المبلغ هنا: لو أكبر من الباقي السيرفر بيرفض وبيقول الباقي كام. */
    /* عملية واحدة على السيرفر (RPC collect_installment): الدفعة وتحديث القسط
       في نفس المعاملة، ومستحيل تتكرر لو الزرار اتضغط مرتين أو الشبكة قطعت. */
    /* مرجع ثابت للمحاولة دي: لو الزرار اتضغط تاني أو الشبكة قطعت،
       السيرفر بيرجّع نفس الدفعة بدل ما يضيف واحدة جديدة. */
    final ref = _pendingRef[txt(r['id'])] ?? ('inst:' + txt(r['id']) + ':' + DateTime.now().microsecondsSinceEpoch.toString());
    _pendingRef[txt(r['id'])] = ref;
    try {
      final res = await sb.rpc('collect_installment', params: {
        'p_installment_id': r['id'],
        'p_method': method,
        'p_amount': paid,
        'p_ref': ref,
      });
      _pendingRef.remove(txt(r['id']));
      final already = (res is Map && res['already'] == true);
      if (mounted) {
        toast(context, already
            ? L('الدفعة دي كانت مسجلة خلاص، مش اتضاعفت.', 'That payment was already recorded, not duplicated.')
            : L('اتسجل القسط ✅', 'Installment recorded ✅'));
      }
    } catch (x) {
      final m = x.toString();
      String msg;
      if (m.contains('الباقي')) {
        msg = m.substring(m.indexOf('المبلغ أكبر'));
        final cut = msg.indexOf('\",');
        if (cut > 0) msg = msg.substring(0, cut);
      } else if (m.contains('installment_already_paid')) {
        msg = L('القسط ده متسدد بالكامل.', 'This installment is already fully paid.');
      } else if (m.contains('installment_waived')) {
        msg = L('القسط ده ملغي (إعفاء).', 'This installment is waived.');
      } else if (m.contains('not_allowed')) {
        msg = L('مش مسموح.', 'Not allowed.');
      } else {
        msg = L('مقدرتش أسجل القسط: ', 'Could not record the installment: ') + m;
      }
      if (mounted) toast(context, msg);
    }
    if (mounted) setState(() => f = load());
  }

  Future<void> edit(Map r) async {
    final amtCtl = TextEditingController(text: amt(r['amount']).toStringAsFixed(amt(r['amount']) % 1 == 0 ? 0 : 2));
    final whyCtl = TextEditingController();
    DateTime due = dt(r['due_on']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: mat.Text(L('تعديل القسط ${txt(r['seq'])}', 'Edit installment ${txt(r['seq'])}')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              TextField(controller: amtCtl, keyboardType: TextInputType.number, decoration: deco(L('المبلغ', 'Amount'), Icons.payments_outlined)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: mat.Text(L('الاستحقاق: ', 'Due: ') + DateFormat('d MMMM y', loc).format(due), style: TextStyle(color: kMuted, fontSize: 12.5))),
                TextButton.icon(
                  onPressed: () async {
                    final picked = await showDatePicker(context: ctx, initialDate: due, firstDate: DateTime(2020), lastDate: DateTime(2100));
                    if (picked != null) setD(() => due = picked);
                  },
                  icon: const Icon(Icons.event_rounded, size: 18),
                  label: mat.Text(L('غيّر التاريخ', 'Change date')),
                ),
              ]),
              const SizedBox(height: 6),
              TextField(controller: whyCtl, decoration: deco(L('السبب (مطلوب)', 'Reason (required)'), Icons.notes_rounded)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('حفظ', 'Save'))),
          ],
        ),
      ),
    );
    if (ok != true) return;
    if (whyCtl.text.trim().isEmpty) {
      toast(context, L('اكتب سبب التعديل الأول.', 'Write the reason first.'));
      return;
    }
    final newAmt = double.tryParse(amtCtl.text.trim().replaceAll(',', '.')) ?? amt(r['amount']);
    try {
      await sb.rpc('edit_installment', params: {
        'p_installment_id': r['id'],
        'p_amount': newAmt,
        'p_due_on': isoDate(due),
        'p_reason': whyCtl.text.trim(),
      });
      if (mounted) toast(context, L('اتحفظ التعديل ✅', 'Saved ✅'));
    } catch (x) {
      final m = x.toString();
      if (mounted) {
        toast(context, m.contains('reason_required')
            ? L('السبب مطلوب.', 'Reason is required.')
            : m.contains('below what was already paid')
                ? L('المبلغ الجديد أقل من اللي اتدفع بالفعل.', 'The new amount is below what was already paid.')
                : L('مقدرتش أحفظ التعديل: ', 'Could not save: ') + m);
      }
    }
    if (mounted) setState(() => f = load());
  }

  Future<void> waive(Map r, {bool undo = false}) async {
    final whyCtl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: mat.Text(undo ? L('تراجع عن إعفاء القسط ${txt(r['seq'])}', 'Un-waive installment ${txt(r['seq'])}') : L('إعفاء القسط ${txt(r['seq'])}', 'Waive installment ${txt(r['seq'])}')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          mat.Text(
            undo
                ? L('القسط هيرجع مستحق تاني.', 'The installment becomes due again.')
                : L('القسط هيتشال من المستحق، والسبب هيفضل مسجل.', 'The installment leaves the amount due; the reason stays on record.'),
            style: TextStyle(color: kMuted, fontSize: 12.5),
          ),
          const SizedBox(height: 10),
          TextField(controller: whyCtl, decoration: deco(L('السبب (مطلوب)', 'Reason (required)'), Icons.notes_rounded)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('تأكيد', 'Confirm'))),
        ],
      ),
    );
    if (ok != true) return;
    if (whyCtl.text.trim().isEmpty) {
      toast(context, L('اكتب السبب الأول.', 'Write the reason first.'));
      return;
    }
    try {
      await sb.rpc('waive_installment', params: {
        'p_installment_id': r['id'],
        'p_reason': whyCtl.text.trim(),
        'p_undo': undo,
      });
      if (mounted) toast(context, undo ? L('القسط رجع مستحق ✅', 'Installment is due again ✅') : L('القسط اتعفى ✅', 'Installment waived ✅'));
    } catch (x) {
      if (mounted) toast(context, L('مقدرتش أنفذ: ', 'Could not apply: ') + x.toString());
    }
    if (mounted) setState(() => f = load());
  }

  void remind(Map r) {
    final name = txt(r['full_name']);
    final phone = waPhone(txt(r['phone']));
    final msg = L(
      'السلام عليكم يا $name، تذكير بسيط بقسط التقويم (قسط ${txt(r['seq'])}) اللي استحق في ${DateFormat('d MMMM', loc).format(dt(r['due_on']))} والمتبقي ${money(remaining(r))}. شكراً لحضرتك.',
      'Hello $name, a friendly reminder about ortho installment ${txt(r['seq'])}, due ${DateFormat('d MMMM', loc).format(dt(r['due_on']))}, ${money(remaining(r))} remaining. Thank you.',
    );
    openUrl('https://wa.me/' + phone + '?text=' + Uri.encodeComponent(msg));
  }

  Widget card(Map r, Map<String, double> patientRemaining, Map<String, int> caseCounts) {
    final late = isLate(r);
    final rem = remaining(r);
    final due = dt(r['due_on']);
    final daysLate = _today.difference(DateTime(due.year, due.month, due.day)).inDays;
    final pid = txt(r['patient_id']);
    final cid = txt(r['case_id']);
    final n = caseCounts[cid] ?? 0;
    final waived = txt(r['status']) == 'waived';
    final chipColor = waived
        ? kMuted
        : late
            ? const Color(0xFFDC2626)
            : (daysLate >= -7 ? kAmber : const Color(0xFF16A34A));
    final chipText = waived
        ? L('معفي', 'Waived')
        : late
            ? L('متأخر $daysLate يوم', 'Late $daysLate d')
            : L('بعد ${-daysLate} يوم', 'In ${-daysLate} d');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: mat.Text(txt(r['full_name']), style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 15))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: chipColor.withAlpha(28), borderRadius: BorderRadius.circular(99)),
              child: mat.Text(chipText, style: TextStyle(color: chipColor, fontWeight: FontWeight.w800, fontSize: 11)),
            ),
          ]),
          if (txt(r['phone']).isNotEmpty) mat.Text(txt(r['phone']), style: TextStyle(color: kMuted, fontSize: 11.5)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _cell(L('القسط', 'Installment'), money(amt(r['amount'])), kInk)),
            Expanded(child: _cell(L('استحق في', 'Due'), DateFormat('d MMMM', loc).format(due), kInk)),
            Expanded(child: _cell(L('مستحق عليه', 'Owed'), money(patientRemaining[pid] ?? rem), late ? const Color(0xFFDC2626) : kInk)),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
              onPressed: (!waived && rem > 0.009) ? () => collect(r) : null,
              icon: const Icon(Icons.payments_rounded, size: 18),
              label: mat.Text(rem > 0.009 ? L('تحصيل قسط', 'Collect') : L('متسدد', 'Paid')),
            ),
            OutlinedButton.icon(
              onPressed: (!waived && rem > 0.009) ? () => remind(r) : null,
              icon: const Icon(Icons.chat_rounded, size: 18),
              label: mat.Text(L('تذكير واتساب', 'WhatsApp')),
            ),
            OutlinedButton.icon(
              onPressed: waived ? null : () => edit(r),
              icon: const Icon(Icons.edit_calendar_rounded, size: 18),
              label: mat.Text(L('تعديل', 'Edit')),
            ),
            TextButton.icon(
              onPressed: () => waive(r, undo: waived),
              icon: Icon(waived ? Icons.undo_rounded : Icons.block_rounded, size: 18),
              label: mat.Text(waived ? L('تراجع عن الإعفاء', 'Un-waive') : L('إعفاء', 'Waive')),
            ),
          ]),
          if (r['months_assumed'] == true)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(color: kAmber.withAlpha(24), borderRadius: BorderRadius.circular(10)),
                child: mat.Text(
                  L('عدد الشهور مفترض ١٢ — عدّله من ملف الحالة عشان الأقساط تبقى مضبوطة.', 'Month count is assumed 12 - fix it in the case file so the installments are right.'),
                  style: TextStyle(color: kAmber, fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          const SizedBox(height: 6),
          mat.Text(L('قسط ${txt(r['seq'])} من $n  •  ${money(amt(r['paid_amount']))} اتدفع من ${money(amt(r['amount']))}', 'Installment ${txt(r['seq'])} of $n  •  ${money(amt(r['paid_amount']))} paid of ${money(amt(r['amount']))}'), style: TextStyle(color: kMuted, fontSize: 11.5)),
        ]),
      ),
    );
  }

  Widget _cell(String k, String v, Color c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        mat.Text(k, style: TextStyle(color: kMuted, fontSize: 10.5)),
        const SizedBox(height: 2),
        mat.Text(v, style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 14)),
      ]);

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, L('أقساط التقويم', 'Ortho installments')),
        body: FutureBuilder<Map<String, dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return LoadError(onRetry: () => setState(() => f = load()));
            final d = s.data ?? {};
            final rows = List<Map<String, dynamic>>.from((d['rows'] ?? []) as List);
            final legacy = (d['legacy'] ?? 0) as int;
            final err = d['err'] as String?;
            if (rows.isEmpty) {
              return ListView(padding: const EdgeInsets.all(16), children: [
                Empty(Icons.event_repeat_rounded, err != null ? L('محتاج تشغيل ميجريشن v47 الأول عشان الأقساط تظهر.', 'Run migration v47 first so installments show up.') : L('مفيش أقساط تقويم مستحقة.', 'No ortho installments due.')),
                if (legacy > 0)
                  Center(
                    child: FilledButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => InstallmentsOverviewPage(clinicId: widget.clinicId))),
                      child: mat.Text(L('فيه $legacy حالة قديمة — افتح صفحة الأقساط القديمة', '$legacy older cases — open the old installments page')),
                    ),
                  ),
                if (err != null) Padding(padding: const EdgeInsets.only(top: 12), child: mat.Text(err, style: const TextStyle(color: kCoral, fontSize: 11))),
              ]);
            }
            final patientRemaining = <String, double>{};
            final caseCounts = <String, int>{};
            for (final r in rows) {
              if (txt(r['status']) == 'waived') continue;
              final pid = txt(r['patient_id']);
              patientRemaining[pid] = (patientRemaining[pid] ?? 0) + remaining(r);
              final cid = txt(r['case_id']);
              caseCounts[cid] = (caseCounts[cid] ?? 0) + 1;
            }
            double sumOf(Iterable<Map<String, dynamic>> l) => l.fold(0.0, (a, r) => a + remaining(r));
            final active = rows.where((r) => txt(r['status']) != 'waived').toList();
            final lateRows = active.where(isLate).toList();
            final weekRows = active.where((r) {
              if (isLate(r)) return false;
              final due = dt(r['due_on']);
              final diff = DateTime(due.year, due.month, due.day).difference(_today).inDays;
              return diff >= 0 && diff <= 7;
            }).toList();
            final nextRows = active.where((r) => !isLate(r)).toList();
            final shown = mode == 'late' ? lateRows : mode == 'week' ? weekRows : mode == 'next' ? nextRows : rows;
            return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              Row(children: [
                Expanded(child: _kpi(L('متأخر', 'Late'), money(sumOf(lateRows)), const Color(0xFFDC2626), lateRows.length)),
                const SizedBox(width: 8),
                Expanded(child: _kpi(L('الأسبوع', 'This week'), money(sumOf(weekRows)), kAmber, weekRows.length)),
                const SizedBox(width: 8),
                Expanded(child: _kpi(L('إجمالي المستحق', 'Total due'), money(sumOf(active)), kPrimaryDark, active.length)),
              ]),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in [['late', L('المتأخر', 'Late')], ['week', L('الأسبوع', 'Week')], ['next', L('القادم كله', 'Upcoming')], ['all', L('كل المرضى', 'Everyone')]])
                  ChoiceChip(
                    label: mat.Text(m[1] as String),
                    selected: mode == m[0],
                    onSelected: (_) => setState(() => mode = m[0] as String),
                  ),
              ]),
              const SizedBox(height: 8),
              if (shown.isEmpty) const Empty(Icons.check_circle_outline, 'مفيش حاجة هنا'),
              for (final r in shown) card(r, patientRemaining, caseCounts),
            ]);
          },
        ),
      );

  Widget _kpi(String label, String value, Color c, int count) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(color: c.withAlpha(22), borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          mat.Text(label, style: TextStyle(color: kMuted, fontSize: 11)),
          const SizedBox(height: 2),
          mat.Text(value, style: TextStyle(color: c, fontWeight: FontWeight.w900, fontSize: 14)),
          mat.Text(L('$count قسط', '$count inst.'), style: TextStyle(color: kMuted, fontSize: 10)),
        ]),
      );
}

// ---------------- إقفال اليوم ----------------
// كل الأرقام من payments على السيرفر (clinic_period_totals)، والإقفال نفسه بيتحسب على السيرفر
// في close_day. مفيش رقم بيتجمع هنا في الواجهة.
class DayClosingPage extends StatefulWidget {
  final String clinicId;
  const DayClosingPage({super.key, required this.clinicId});
  @override
  State<DayClosingPage> createState() => _DayClosingPageState();
}

class _DayClosingPageState extends State<DayClosingPage> {
  late Future<Map<String, dynamic>> f;
  final handedCtl = TextEditingController();
  final noteCtl = TextEditingController();
  bool busy = false;
  bool handedTouched = false;

  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<Map<String, dynamic>> load() async {
    Map<String, dynamic> t = {};
    try {
      final r = await sb.rpc('clinic_period_totals', params: {'p_clinic': widget.clinicId});
      if (r is Map) t = Map<String, dynamic>.from(r);
    } catch (_) {}
    List<Map<String, dynamic>> today = [];
    List<Map<String, dynamic>> log = [];
    try {
      final d = DateTime.now();
      final day = DateTime(d.year, d.month, d.day);
      final rows = await sb
          .from('day_closings')
          .select()
          .eq('clinic_id', widget.clinicId)
          .gte('closed_on', isoDate(DateTime(d.year, d.month, d.day - 60)))
          .order('closed_at', ascending: false)
          .limit(200);
      for (final r in List<dynamic>.from(rows)) {
        final m = Map<String, dynamic>.from(r as Map);
        final c = DateTime.tryParse(txt(m['closed_on'])) ?? DateTime(2000);
        if (DateTime(c.year, c.month, c.day) == day) today.add(m);
        log.add(m);
      }
    } catch (_) {}
    return {'totals': t, 'today': today, 'log': log};
  }

  double _d(dynamic v) => amt(v);

  Future<void> close() async {
    final t = (await f)['totals'] as Map<String, dynamic>;
    final cash = _d(t['cash']);
    final handed = handedTouched ? (double.tryParse(handedCtl.text.trim().replaceAll(',', '.')) ?? cash) : cash;
    final total = _d(t['total']);
    final diff = total - handed;
    if (diff.abs() > 0.009 && noteCtl.text.trim().isEmpty) {
      toast(context, L('الفرق مش صفر — اكتب ملاحظة توضح السبب.', 'The difference is not zero - add a note explaining why.'));
      return;
    }
    setState(() => busy = true);
    try {
      final res = await sb.rpc('close_day', params: {
        'p_clinic': widget.clinicId,
        'p_handed': handed,
        'p_note': noteCtl.text.trim().isEmpty ? null : noteCtl.text.trim(),
      });
      if (!mounted) return;
      setState(() {
        busy = false;
        handedTouched = false;
        handedCtl.clear();
        noteCtl.clear();
        f = load();
      });
      final m = res is Map ? res : const {};
      toast(context, L('اتقفل اليوم ✅ اتحصّل ${money(m['total'] ?? total)} واتسلّم ${money(m['handed'] ?? handed)}', 'Day closed'));
    } catch (x) {
      if (!mounted) return;
      setState(() => busy = false);
      final m = x.toString();
      toast(context, m.contains('note_required')
          ? L('الفرق مش صفر — الملاحظة مطلوبة.', 'Difference is not zero - a note is required.')
          : m.contains('nothing_to_close')
              ? L('مفيش أي مبلغ يتقفل في الفترة دي.', 'Nothing to close in this period.')
              : L('مقدرتش أقفل اليوم: ', 'Could not close: ') + m);
    }
  }

  Widget _methodRow(String label, double v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(children: [
          Expanded(child: Text(label, style: TextStyle(color: kMuted, fontSize: 12.5))),
          Text(money(v), style: TextStyle(color: kInk, fontWeight: FontWeight.w700, fontSize: 13)),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, L('إقفال اليوم', 'Day closing')),
        body: FutureBuilder<Map<String, dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return LoadError(onRetry: () => setState(() => f = load()));
            final d = s.data ?? {};
            final t = (d['totals'] ?? {}) as Map<String, dynamic>;
            final today = List<Map<String, dynamic>>.from((d['today'] ?? []) as List);
            final log = List<Map<String, dynamic>>.from((d['log'] ?? []) as List);
            final total = _d(t['total']);
            final cash = _d(t['cash']);
            final start = DateTime.tryParse(txt(t['period_start']))?.toLocal();
            final handed = handedTouched ? (double.tryParse(handedCtl.text.trim().replaceAll(',', '.')) ?? cash) : cash;
            final diff = total - handed;
            final already = today.isNotEmpty;
            return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: kPrimary.withAlpha(22), borderRadius: BorderRadius.circular(20)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(L('المتحصّل في الفترة المفتوحة', 'Collected in the open period'), style: TextStyle(color: kMuted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(money(total), style: TextStyle(color: kPrimaryDark, fontWeight: FontWeight.w900, fontSize: 26)),
                  if (start != null)
                    Text(L('من آخر إقفال — ', 'Since last closing - ') + DateFormat('d MMMM, h:mm a', loc).format(start),
                        style: TextStyle(color: kMuted, fontSize: 11.5)),
                  const Divider(height: 22),
                  _methodRow(L('كاش', 'Cash'), cash),
                  _methodRow(L('فيزا', 'Card'), _d(t['card'])),
                  _methodRow(L('محفظة', 'Wallet'), _d(t['wallet'])),
                  _methodRow(L('تحويل', 'Transfer'), _d(t['transfer'])),
                  if (_d(t['other']) > 0) _methodRow(L('غير محدد', 'Other'), _d(t['other'])),
                ]),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: handedCtl,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() => handedTouched = true),
                decoration: deco(L('المبلغ اللي بيتسلّم للدكتور (افتراضي: الكاش)', 'Amount handed to the doctor (default: cash)'), Icons.payments_outlined),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: diff.abs() < 0.01 ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(children: [
                  Icon(diff.abs() < 0.01 ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                      size: 18, color: diff.abs() < 0.01 ? const Color(0xFF16A34A) : const Color(0xFFDC2626)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(L('الفرق: ', 'Difference: ') + money(diff),
                      style: TextStyle(color: diff.abs() < 0.01 ? const Color(0xFF16A34A) : const Color(0xFFDC2626), fontWeight: FontWeight.w800, fontSize: 13))),
                ]),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: noteCtl,
                decoration: deco(L('ملاحظة (مطلوبة لو فيه فرق)', 'Note (required if there is a difference)'), Icons.notes_rounded),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: busy ? null : close,
                icon: const Icon(Icons.lock_clock_rounded),
                label: Text(already ? L('تسليم إضافي', 'Additional handover') : L('إقفال اليوم', 'Close the day')),
              ),
              if (already) ...[
                const SizedBox(height: 18),
                SectionTitle(L('تسليمات النهاردة', "Today handovers")),
                for (final r in today) _closingRow(r),
              ],
              const SizedBox(height: 18),
              SectionTitle(L('سجل الإقفالات', 'Closing log')),
              if (log.isEmpty) const Empty(Icons.lock_clock_outlined, 'مفيش إقفالات لسه'),
              for (final r in log) _closingRow(r),
            ]);
          },
        ),
      );

  Widget _closingRow(Map<String, dynamic> r) {
    final total = _d(r['total_collected']);
    final handed = _d(r['handed_amount']);
    final diff = total - handed;
    final at = DateTime.tryParse(txt(r['closed_at']))?.toLocal();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(DateFormat('EEEE d MMMM', loc).format(at ?? DateTime.now()),
                style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 13.5))),
            Text(at == null ? '' : DateFormat('h:mm a', loc).format(at), style: TextStyle(color: kMuted, fontSize: 11.5)),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: Text(L('اتحصّل ', 'Collected ') + money(total), style: TextStyle(color: kInk, fontSize: 12.5))),
            Expanded(child: Text(L('اتسلّم ', 'Handed ') + money(handed), style: TextStyle(color: kInk, fontSize: 12.5))),
            Text(money(diff), style: TextStyle(color: diff.abs() < 0.01 ? const Color(0xFF16A34A) : const Color(0xFFDC2626), fontWeight: FontWeight.w800, fontSize: 12.5)),
          ]),
          if (txt(r['note']).isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(txt(r['note']), style: TextStyle(color: kMuted, fontSize: 11.5)),
          ],
        ]),
      ),
    );
  }
}

// ---------------- إدارة الاشتراكات (مالك المنصة) ----------------
class SubscriptionsAdminPage extends StatefulWidget {
  const SubscriptionsAdminPage({super.key});
  @override
  State<SubscriptionsAdminPage> createState() => _SubscriptionsAdminPageState();
}

class _SubscriptionsAdminPageState extends State<SubscriptionsAdminPage> {
  late Future<List<Map<String, dynamic>>> f;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<Map<String, dynamic>>> load() async {
    final clinics = List<dynamic>.from(await sb.from('clinics').select('id, name, phone').order('name'));
    List<dynamic> subs = [];
    try {
      subs = List<dynamic>.from(await sb.from('clinic_subscription').select('clinic_id, paid_until'));
    } catch (_) {}
    final byClinic = <String, dynamic>{};
    for (final s in subs) {
      byClinic[txt((s as Map)['clinic_id'])] = s['paid_until'];
    }
    return [
      for (final c in clinics)
        {
          'id': txt((c as Map)['id']),
          'name': txt(c['name']),
          'phone': txt(c['phone']),
          'paid_until': byClinic[txt(c['id'])],
        }
    ];
  }

  Future<void> extend(Map<String, dynamic> c, {int? months, DateTime? until}) async {
    setState(() => busy = true);
    try {
      await sb.rpc('extend_subscription', params: {
        'p_clinic': c['id'],
        'p_months': months,
        'p_until': until == null ? null : isoDate(until),
        'p_note': null,
      });
      if (mounted) toast(context, L('اتمدد الاشتراك ✅', 'Subscription extended ✅'));
    } catch (x) {
      if (mounted) toast(context, L('مقدرتش أمدد: ', 'Could not extend: ') + x.toString());
    }
    if (mounted) {
      setState(() {
        busy = false;
        f = load();
      });
    }
  }

  Future<void> pickDate(Map<String, dynamic> c) async {
    final d = await showDatePicker(
        context: context,
        initialDate: DateTime.now().add(const Duration(days: 30)),
        firstDate: DateTime.now(),
        lastDate: DateTime(2100));
    if (d != null) await extend(c, until: d);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, L('الاشتراكات', 'Subscriptions')),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: f,
          builder: (ctx, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return LoadError(onRetry: () => setState(() => f = load()));
            final rows = s.data ?? [];
            if (rows.isEmpty) return const Empty(Icons.storefront_outlined, 'مفيش عيادات');
            return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              for (final c in rows) _clinicCard(c),
            ]);
          },
        ),
      );

  Widget _clinicCard(Map<String, dynamic> c) {
    final until = DateTime.tryParse(txt(c['paid_until']));
    final days = until == null ? null : until.difference(DateTime.now()).inDays;
    final expired = days == null || days < 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(txt(c['name']), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                  color: expired ? const Color(0xFFFEF2F2) : const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(99)),
              child: Text(
                until == null
                    ? 'مفيش اشتراك'
                    : expired
                        ? 'منتهي'
                        : 'باقي $days يوم',
                style: TextStyle(
                    color: expired ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                    fontWeight: FontWeight.w800,
                    fontSize: 11),
              ),
            ),
          ]),
          if (txt(c['phone']).isNotEmpty) Text(txt(c['phone']), style: TextStyle(color: kMuted, fontSize: 11.5)),
          const SizedBox(height: 6),
          Text(until == null ? 'مفيش تاريخ انتهاء مسجل' : 'ساري لحد ' + DateFormat('d MMMM y', loc).format(until),
              style: TextStyle(color: kInk, fontSize: 12.5)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(onPressed: busy ? null : () => extend(c, months: 1), child: const Text('+ شهر')),
            OutlinedButton(onPressed: busy ? null : () => extend(c, months: 3), child: const Text('+ ٣ شهور')),
            OutlinedButton(onPressed: busy ? null : () => extend(c, months: 12), child: const Text('+ سنة')),
            TextButton(onPressed: busy ? null : () => pickDate(c), child: const Text('تاريخ')),
          ]),
        ]),
      ),
    );
  }
}

class StockPage extends StatefulWidget {
  final String clinicId;
  final int tab;
  const StockPage({super.key, required this.clinicId, this.tab = 0});
  @override
  State<StockPage> createState() => _StockPageState();
}

class _StockPageState extends State<StockPage> {
  late Future<Map<String, List<dynamic>>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<Map<String, List<dynamic>>> load() async {
    final items = List<dynamic>.from(await sb.from('stock_items').select().eq('clinic_id', widget.clinicId).order('name'));
    final n = DateTime.now();
    final from = isoDate(DateTime(n.year, n.month - 5, 1));
    final purch = List<dynamic>.from(await sb.from('purchases').select().eq('clinic_id', widget.clinicId).gte('bought_on', from).order('bought_on', ascending: false).order('created_at', ascending: false));
    var usage = <dynamic>[];
    try {
      usage = List<dynamic>.from(await sb.from('stock_usage').select().eq('clinic_id', widget.clinicId).gte('used_on', isoDate(DateTime(n.year, n.month, n.day - 30))).order('used_on', ascending: false).order('created_at', ascending: false));
    } catch (_) {}
    return {'items': items, 'purch': purch, 'usage': usage};
  }

  void reload() => setState(() => f = load());

  String num2(dynamic v) => amt(v) == amt(v).roundToDouble() ? amt(v).toStringAsFixed(0) : amt(v).toStringAsFixed(2);

  void err(Object e) {
    if (mounted) toast(context, L('حصل خطأ. اتأكد إنك شغّلت ملف SQL بتاع النسخة دي.', 'Error. Make sure you ran this version\'s SQL file.'));
  }

  // أصناف شائعة: ضغطة واحدة تملّي الاسم والوحدة.
  static const kCommonItems = <List<String>>[
    ['بنج / تخدير موضعي', 'أمبول'],
    ['قفازات', 'علبة'],
    ['كمامات', 'علبة'],
    ['شاش', 'علبة'],
    ['قطن', 'علبة'],
    ['مواد حشو', 'علبة'],
    ['إبر', 'علبة'],
    ['أقماع ورقية', 'علبة'],
    ['محلول تعقيم', 'زجاجة'],
    ['مرايا', 'علبة'],
    ['سنون / سِنّ صناعي', 'قطعة'],
    ['خيوط جراحة', 'علبة'],
    ['مخدر سطحي', 'أنبوبة'],
    ['أكياس تعقيم', 'علبة'],
  ];

  Future<void> addItem() async {
    final name = TextEditingController();
    final unit = TextEditingController();
    final qty = TextEditingController();
    final min = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: mat.Text(L('صنف جديد', 'New item')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              mat.Text(L('ضغطة واحدة تملّي الصنف:', 'One tap fills it in:'), style: TextStyle(color: kMuted, fontSize: 12.5)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final c in kCommonItems)
                  ActionChip(
                    label: mat.Text(c[0], style: const TextStyle(fontSize: 12)),
                    onPressed: () => setD(() {
                      name.text = c[0];
                      unit.text = c[1];
                    }),
                  ),
              ]),
              const SizedBox(height: 12),
              TextField(controller: name, decoration: deco(L('اسم الصنف (مثلا: بنج، قفازات)', 'Item name'), Icons.inventory_2_outlined)),
              const SizedBox(height: 10),
              TextField(controller: unit, decoration: deco(L('الوحدة (علبة، قطعة...)', 'Unit'), Icons.straighten_rounded)),
              const SizedBox(height: 10),
              TextField(
                controller: qty,
                keyboardType: TextInputType.number,
                decoration: deco(L('الكمية الحالية', 'Current quantity'), Icons.numbers_rounded),
                // الاقتراح بيتحسب وانت بتكتب (٢٠٪ بحد أدنى ١)، وتقدر تعدّله.
                onChanged: (v) {
                  final n = double.tryParse(v.trim().replaceAll(',', '.')) ?? 0;
                  final sug = (n * 0.2).roundToDouble();
                  setD(() => min.text = n <= 0 ? '' : num2(sug < 1 ? 1 : sug));
                },
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: min,
                  keyboardType: TextInputType.number,
                  decoration: deco(L('نبهني لو قلّ عن (إجباري)', 'Warn me below (required)'), Icons.notifications_active_outlined)),
              const SizedBox(height: 4),
              mat.Text(L('بنتحسب ٢٠٪ من الكمية كاقتراح — عدّله براحتك. من غيره مفيش تنبيه قبل ما الصنف يخلص.',
                      'We suggest 20% of the quantity — change it freely. Without it there is no warning before the item runs out.'),
                  style: TextStyle(color: kMuted, fontSize: 11.5)),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('حفظ', 'Save')))],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    final q0 = double.tryParse(qty.text.trim().replaceAll(',', '.')) ?? 0;
    final mn0 = double.tryParse(min.text.trim().replaceAll(',', '.'));
    if (mn0 == null || mn0 <= 0) {
      if (mounted) {
        toast(context, L('اكتب حد أدنى أكبر من صفر — من غيره مفيش تنبيه قبل ما الصنف يخلص.', 'Set a minimum above zero — without it there is no warning before the item runs out.'));
      }
      return;
    }
    try {
      await sb.from('stock_items').insert({'clinic_id': widget.clinicId, 'name': name.text.trim(), 'unit': unit.text.trim(), 'qty': q0, 'min_qty': mn0});
    } catch (e) {
      err(e);
    }
    reload();
  }

  // + و − في القايمة: بيعدّلوا الكمية **وبيسجلوا حركة** (زيادة = مشتريات سريعة، نقص = استهلاك سريع).
  Future<void> adjust(Map it, double delta) async {
    final have = amt(it['qty']);
    if (delta < 0 && have + delta < 0) {
      if (mounted) toast(context, L('الكمية المتاحة ${num2(have)} بس', 'Only ${num2(have)} in stock'));
      return;
    }
    final q = have + delta < 0 ? 0.0 : have + delta;
    try {
      await sb.from('stock_items').update({'qty': q}).eq('id', it['id']);
      if (delta > 0) {
        await sb.from('purchases').insert({
          'clinic_id': widget.clinicId,
          'item_id': it['id'],
          'title': txt(it['name']),
          'qty': delta,
          'amount': 0,
          'bought_on': isoDate(DateTime.now()),
        });
      } else if (delta < 0) {
        await sb.from('stock_usage').insert({
          'clinic_id': widget.clinicId,
          'item_id': it['id'],
          'qty': -delta,
          'note': 'خصم سريع من قايمة المخزون',
          'used_on': isoDate(DateTime.now()),
        });
      }
      final mn = amt(it['min_qty']);
      if (mounted && delta < 0 && mn > 0 && q <= mn) {
        toast(context, L('⚠ ${txt(it['name'])} قرّب يخلص: فاضل ${num2(q)}', '⚠ ${txt(it['name'])} running low: ${num2(q)} left'));
      }
    } catch (e) {
      err(e);
    }
    reload();
  }

  Future<void> deleteItem(Map it) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: mat.Text(L('حذف الصنف؟', 'Delete item?')),
        content: mat.Text(txt(it['name'])),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('لأ', 'No'))), FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)), onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('احذف', 'Delete')))],
      ),
    );
    if (ok != true) return;
    try {
      await sb.from('stock_items').delete().eq('id', it['id']);
    } catch (e) {
      err(e);
    }
    reload();
  }

  /* عملية شراء بنفس شكل «صنف جديد»: شرائح تصنيف، الاسم، الوحدة، الكمية، حد التنبيه.
     والشراء بيزوّد المخزون تلقائي:
     - الصنف موجود بنفس الاسم -> بنزوّد كميته.
     - مش موجود -> بنعمله صنف جديد بالوحدة والحد الأدنى اللي اتكتبوا هنا، وبعدين بنزوّده.
     يعني مفيش حد بيكتب نفس الرقم في مكانين. */
  Future<void> addPurchase(List<dynamic> items) async {
    Map? item; // الصنف المختار من الموجود
    final name = TextEditingController();
    final unit = TextEditingController();
    final qty = TextEditingController(text: '1');
    final min = TextEditingController();
    final amount = TextEditingController();
    final supplier = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: mat.Text(L('عملية شراء', 'New purchase')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              mat.Text(L('ضغطة واحدة تملّي الصنف:', 'One tap fills it in:'), style: TextStyle(color: kMuted, fontSize: 12.5)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                // أصناف المخزون الأول (شراء متكرر = ضغطة)، وبعدها الأصناف الشائعة.
                for (final it in items)
                  ChoiceChip(
                    label: mat.Text(txt(it['name']), style: const TextStyle(fontSize: 12)),
                    selected: item != null && item!['id'] == it['id'],
                    onSelected: (v) => setD(() {
                      item = v ? Map<String, dynamic>.from(it as Map) : null;
                      if (v) {
                        name.text = txt(it['name']);
                        unit.text = txt(it['unit']);
                        min.text = amt(it['min_qty']) > 0 ? num2(it['min_qty']) : '';
                      }
                    }),
                  ),
                for (final c in kCommonItems)
                  ActionChip(
                    label: mat.Text(c[0], style: const TextStyle(fontSize: 12)),
                    onPressed: () => setD(() {
                      item = null;
                      name.text = c[0];
                      unit.text = c[1];
                    }),
                  ),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: name,
                decoration: deco(L('اسم الصنف (مثلا: بنج، قفازات)', 'Item name'), Icons.inventory_2_outlined),
                onChanged: (_) => setD(() {
                  // لو الاسم اتغير بإيده، مبقاش هو الصنف المختار
                  if (item != null && txt(item!['name']) != _.trim()) item = null;
                }),
              ),
              const SizedBox(height: 10),
              TextField(controller: unit, decoration: deco(L('الوحدة (علبة، قطعة...)', 'Unit'), Icons.straighten_rounded)),
              const SizedBox(height: 10),
              TextField(
                controller: qty,
                keyboardType: TextInputType.number,
                decoration: deco(L('الكمية اللي اشتريتها', 'Quantity bought'), Icons.numbers_rounded),
                onChanged: (v) {
                  if (item != null) return; // صنف موجود: حده الأدنى هو المرجع
                  final n = double.tryParse(v.trim().replaceAll(',', '.')) ?? 0;
                  final sug = (n * 0.2).roundToDouble();
                  setD(() => min.text = n <= 0 ? '' : num2(sug < 1 ? 1 : sug));
                },
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: min,
                  keyboardType: TextInputType.number,
                  decoration: deco(L('نبهني لو قلّ عن (إجباري)', 'Warn me below (required)'), Icons.notifications_active_outlined)),
              const SizedBox(height: 10),
              TextField(controller: amount, keyboardType: TextInputType.number, decoration: deco(L('إجمالي المبلغ المدفوع', 'Total paid'), Icons.payments_outlined)),
              const SizedBox(height: 10),
              TextField(controller: supplier, decoration: deco(L('المورّد (اختياري)', 'Supplier (optional)'), Icons.storefront_outlined)),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('حفظ', 'Save')))],
        ),
      ),
    );
    if (ok != true) return;
    final nm = name.text.trim();
    final a = double.tryParse(amount.text.trim().replaceAll(',', '.')) ?? 0;
    final q = double.tryParse(qty.text.trim().replaceAll(',', '.')) ?? 0;
    if (nm.isEmpty || a <= 0 || q <= 0) {
      if (mounted) toast(context, L('اكتب الاسم والكمية والمبلغ صح', 'Enter a name, a quantity and a valid amount'));
      return;
    }
    try {
      // نفس الاسم = نفس الصنف، حتى لو مش مختار من الشرائح.
      Map? target = item;
      if (target == null) {
        for (final it in items) {
          if (txt(it['name']).trim() == nm) {
            target = Map<String, dynamic>.from(it as Map);
            break;
          }
        }
      }
      var mn = double.tryParse(min.text.trim().replaceAll(',', '.'));
      if ((mn == null || mn <= 0) && target != null) mn = amt(target['min_qty']);
      if (mn == null || mn <= 0) {
        if (mounted) toast(context, L('اكتب حد أدنى أكبر من صفر للصنف ده.', 'Set a minimum above zero for this item.'));
        return;
      }
      if (target == null) {
        final created = await sb.from('stock_items').insert({
          'clinic_id': widget.clinicId,
          'name': nm,
          'unit': unit.text.trim(),
          'qty': 0,
          'min_qty': mn,
        }).select('id, name, unit, qty, min_qty').single();
        target = Map<String, dynamic>.from(created as Map);
      }
      await sb.from('purchases').insert({
        'clinic_id': widget.clinicId,
        'item_id': target['id'],
        'title': nm,
        'qty': q,
        'amount': a,
        'supplier': supplier.text.trim().isEmpty ? null : supplier.text.trim(),
        'bought_on': isoDate(DateTime.now()),
      });
      // المخزون بيزيد في مكان واحد بس: من هنا.
      await sb.from('stock_items').update({'qty': amt(target['qty']) + q}).eq('id', target['id']);
      if (mounted) {
        toast(context, L('اتسجل الشراء، والمخزون بقى ${num2(amt(target['qty']) + q)} ${txt(target['unit'])}', 'Purchase saved. Stock is now ${num2(amt(target['qty']) + q)}'));
      }
    } catch (e) {
      err(e);
    }
    reload();
  }

  /* حذف شراء: بيتشال من المصاريف، والكمية بترجع من المخزون افتراضيًا
     (لأنها اتزادت وقت الشراء)، وبيتسجل حركة عكسية في الاستهلاك عشان يبقى
     فيه أثر مين شال إيه وامتى. لو الدكتور شايل الخانة، الكمية تفضل زي ما هي. */
  Future<void> deletePurchase(Map p) async {
    var restore = true;
    final q = amt(p['qty']);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: mat.Text(L('حذف عملية الشراء؟', 'Delete purchase?')),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            mat.Text(L('هتتشال من المصاريف.', 'It leaves the expenses.'), style: TextStyle(color: kMuted, fontSize: 13)),
            const SizedBox(height: 6),
            CheckboxListTile(
              value: restore,
              onChanged: (v) => setD(() => restore = v == true),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: mat.Text(L('أرجع الكمية للمخزون (${num2(q)})', 'Return the quantity to stock (${num2(q)})'), style: TextStyle(fontSize: 13.5, color: kInk)),
              subtitle: mat.Text(L('شيل العلامة لو الشراء ده ماتزادش للمخزون أصلًا.', 'Uncheck if this purchase was never added to stock.'), style: TextStyle(fontSize: 11.5, color: kMuted)),
            ),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('لأ', 'No'))), FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)), onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('احذف', 'Delete')))],
        ),
      ),
    );
    if (ok != true) return;
    try {
      final itemId = txt(p['item_id']);
      if (restore && itemId.isNotEmpty && q > 0) {
        Map? row;
        try {
          row = await sb.from('stock_items').select('id, name, qty, min_qty').eq('id', itemId).maybeSingle();
        } catch (_) {}
        if (row != null) {
          final have = amt(row['qty']);
          final left = have - q < 0 ? 0.0 : have - q;
          await sb.from('stock_items').update({'qty': left}).eq('id', itemId);
          // حركة عكسية: الشراء اتشال، فالكمية اللي كان زوّدها بتتشال معاه.
          await sb.from('stock_usage').insert({
            'clinic_id': widget.clinicId,
            'item_id': itemId,
            'qty': q,
            'note': 'إرجاع شراء محذوف',
            'used_on': isoDate(DateTime.now()),
          });
          if (mounted) {
            final mn = amt(row['min_qty']);
            toast(
                context,
                mn > 0 && left <= mn
                    ? L('اتحذف، والمخزون بقى ${num2(left)} — ${txt(row['name'])} قرّب يخلص ⚠', 'Deleted. Stock is now ${num2(left)} — ${txt(row['name'])} is running low ⚠')
                    : L('اتحذف، والكمية رجعت للمخزون: ${num2(left)}', 'Deleted. Stock is now ${num2(left)}'));
          }
        }
      }
      await sb.from('purchases').delete().eq('id', p['id']);
    } catch (e) {
      err(e);
    }
    reload();
  }

  Future<void> addUsage(List<dynamic> items) async {
    Map? item;
    final qty = TextEditingController(text: '1');
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: mat.Text(L('سجّل استهلاك', 'Record usage')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              mat.Text(L('استخدمت إيه؟', 'What did you use?'), style: TextStyle(color: kMuted, fontSize: 12.5)),
              const SizedBox(height: 6),
              if (items.isEmpty) mat.Text(L('ضيف أصناف في المخزون الأول.', 'Add items to the inventory first.'), style: const TextStyle(color: kCoral)),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final it in items)
                  ChoiceChip(
                    label: mat.Text(txt(it['name']) + ' (' + num2(it['qty']) + ')'),
                    selected: item != null && item!['id'] == it['id'],
                    onSelected: (v) => setD(() => item = v ? it as Map : null),
                  ),
              ]),
              const SizedBox(height: 10),
              TextField(controller: qty, keyboardType: TextInputType.number, decoration: deco(L('الكمية المستخدمة', 'Quantity used'), Icons.numbers_rounded)),
              const SizedBox(height: 10),
              TextField(controller: note, decoration: deco(L('ملاحظة (اختياري)', 'Note (optional)'), Icons.notes_rounded)),
            ]),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))), FilledButton(onPressed: item == null ? null : () => Navigator.pop(ctx, true), child: mat.Text(L('تسجيل', 'Record')))],
        ),
      ),
    );
    if (ok != true || item == null) return;
    final q = double.tryParse(qty.text.trim().replaceAll(',', '.')) ?? 0;
    if (q <= 0) {
      if (mounted) toast(context, L('اكتب كمية صح', 'Enter a valid quantity'));
      return;
    }
    final have = amt(item!['qty']);
    // التحذير قبل الحفظ، مش بعده.
    if (q > have) {
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: mat.Text(L('الكمية أكبر من المتاح', 'Not enough in stock')),
          content: mat.Text(
              L('المتاح من «${txt(item!['name'])}» ${num2(have)} ${txt(item!['unit'])} بس، وانت بتسجل ${num2(q)}. لو كملت، المتاح هيتصفّر.',
                  'Only ${num2(have)} ${txt(item!['unit'])} of "${txt(item!['name'])}" in stock, and you are recording ${num2(q)}. If you continue, stock will be set to zero.')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('رجوع', 'Back'))),
            FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
                onPressed: () => Navigator.pop(ctx, true),
                child: mat.Text(L('كمّل وصفّر المتاح', 'Continue and zero it'))),
          ],
        ),
      );
      if (go != true) return;
    }
    final left = have - q < 0 ? 0.0 : have - q;
    try {
      await sb.from('stock_usage').insert({'clinic_id': widget.clinicId, 'item_id': item!['id'], 'qty': q, 'note': note.text.trim().isEmpty ? null : note.text.trim(), 'used_on': isoDate(DateTime.now())});
      await sb.from('stock_items').update({'qty': left}).eq('id', item!['id']);
      if (mounted) {
        final mn = amt(item!['min_qty']);
        if (have - q < 0) {
          toast(context, L('⚠ المخزون كان أقل من الكمية دي. اتصفّر.', '⚠ Stock was lower than this. Set to zero.'));
        } else if (mn > 0 && left <= mn) {
          toast(context, L('⚠ ${txt(item!['name'])} قرّب يخلص: فاضل ${num2(left)}', '⚠ ${txt(item!['name'])} running low: ${num2(left)} left'));
        } else {
          toast(context, L('اتسجل وخصمناه من المخزون ✅', 'Recorded and deducted ✅'));
        }
      }
    } catch (e) {
      err(e);
    }
    reload();
  }

  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        initialIndex: widget.tab,
        child: Scaffold(
          appBar: AppBar(
            title: mat.Text(L('المخزون والمشتريات', 'Inventory & purchases'), style: const TextStyle(fontWeight: FontWeight.w800)),
            backgroundColor: Colors.transparent,
            foregroundColor: kInk,
            elevation: 0,
            scrolledUnderElevation: 0,
            bottom: TabBar(labelColor: kPrimary, indicatorColor: kPrimary, tabs: [Tab(text: L('المخزون', 'Inventory')), Tab(text: L('المشتريات', 'Purchases')), Tab(text: L('الاستهلاك', 'Usage'))]),
          ),
          body: FutureBuilder<Map<String, List<dynamic>>>(
            future: f,
            builder: (c, s) {
              if (s.hasError) return Empty(Icons.error_outline, L('الصفحة مش جاهزة. شغّل ملف SQL بتاع النسخة دي الأول.', 'Not ready. Run this version\'s SQL file first.'));
              if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
              final items = s.data!['items']!;
              final purch = s.data!['purch']!;
              final n = DateTime.now();
              final monthTotal = purch.where((p) {
                final d = DateTime.tryParse(txt(p['bought_on']));
                return d != null && d.year == n.year && d.month == n.month;
              }).fold<double>(0, (a, p) => a + amt(p['amount']));
              final low = items.where((i) => amt(i['min_qty']) > 0 && amt(i['qty']) <= amt(i['min_qty'])).length;
              return TabBarView(children: [
                ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 90), children: [
                  if (low > 0)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFFFFF1F0), borderRadius: BorderRadius.circular(14)),
                      child: mat.Text(L('$low صنف قرّب يخلص', '$low items running low'), style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w800)),
                    ),
                  if (items.isEmpty) const Empty(Icons.inventory_2_outlined, 'المخزون فاضي. اضغط "صنف جديد".'),
                  if (items.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Panel(
                        padding: const EdgeInsets.all(16),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          mat.Text(L('مستوى المخزون', 'Stock levels'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk)),
                          const SizedBox(height: 10),
                          for (final it in items)
                            Builder(builder: (_) {
                              final q = amt(it['qty']), mn = amt(it['min_qty']);
                              final mx = items.fold<double>(1, (a, e) => amt(e['qty']) > a ? amt(e['qty']) : a);
                              final isLow = mn > 0 && q <= mn;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(children: [
                                  SizedBox(width: 90, child: mat.Text(txt(it['name']), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: kMuted))),
                                  Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(minHeight: 10, value: (q / mx).clamp(0.0, 1.0), backgroundColor: kLine, color: isLow ? const Color(0xFFDC2626) : kPrimary))),
                                  const SizedBox(width: 8),
                                  mat.Text(num2(q), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5, color: isLow ? const Color(0xFFDC2626) : kInk)),
                                ]),
                              );
                            }),
                        ]),
                      ),
                    ),
                  for (final it in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Panel(
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              mat.Text(txt(it['name']), style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 15)),
                              mat.Text(num2(it['qty']) + ' ' + txt(it['unit']) + (amt(it['min_qty']) > 0 ? L('  •  الحد الأدنى ${num2(it['min_qty'])}', '  •  min ${num2(it['min_qty'])}') : L('  •  مفيش حد أدنى', '  •  no minimum')),
                                  style: TextStyle(color: amt(it['min_qty']) > 0 && amt(it['qty']) <= amt(it['min_qty']) ? const Color(0xFFDC2626) : kMuted, fontWeight: FontWeight.w600, fontSize: 13)),
                            ]),
                          ),
                          IconButton(onPressed: () => adjust(it as Map, -1), icon: Icon(Icons.remove_circle_outline_rounded, color: kMuted)),
                          IconButton(onPressed: () => adjust(it as Map, 1), icon: const Icon(Icons.add_circle_rounded, color: kPrimary)),
                          IconButton(onPressed: () => deleteItem(it as Map), icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626), size: 20)),
                        ]),
                      ),
                    ),
                  OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), onPressed: addItem, icon: const Icon(Icons.add_rounded), label: mat.Text(L('صنف جديد', 'New item'))),
                ]),
                ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 90), children: [
                  Panel(
                    child: Row(children: [
                      const Icon(Icons.shopping_bag_rounded, color: kPrimary),
                      const SizedBox(width: 10),
                      Expanded(child: mat.Text(L('مشتريات الشهر ده', 'Purchases this month'), style: TextStyle(color: kMuted))),
                      mat.Text(money(monthTotal), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: kInk)),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  Panel(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      mat.Text(L('المشتريات بالشهور (آخر 6)', 'Purchases by month (last 6)'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk)),
                      const SizedBox(height: 10),
                      TapBars(
                        key: ValueKey('pm' + purch.length.toString()),
                        values: [
                          for (int k = 0; k < 6; k++)
                            purch.where((p) {
                              final d = DateTime.tryParse(txt(p['bought_on']));
                              final m0 = DateTime(n.year, n.month - 5 + k, 1);
                              return d != null && d.year == m0.year && d.month == m0.month;
                            }).fold<double>(0, (a, p) => a + amt(p['amount']))
                        ],
                        labels: [for (int k = 0; k < 6; k++) DateFormat('MMM', loc).format(DateTime(n.year, n.month - 5 + k, 1))],
                      ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  if (purch.isEmpty) const Empty(Icons.shopping_bag_outlined, 'مفيش مشتريات متسجلة'),
                  for (final p in purch)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Panel(
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              mat.Text(txt(p['title']) + (amt(p['qty']) > 0 ? '  ×' + num2(p['qty']) : ''), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                              mat.Text(fmtDay(p['bought_on']) + (txt(p['supplier']).isEmpty ? '' : '  •  ' + txt(p['supplier'])), style: TextStyle(color: kMuted, fontSize: 12.5)),
                            ]),
                          ),
                          mat.Text(money(p['amount']), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFB45309))),
                          IconButton(visualDensity: VisualDensity.compact, icon: const Icon(Icons.delete_outline, color: Color(0xFFDC2626)), onPressed: () => deletePurchase(p as Map)),
                        ]),
                      ),
                    ),
                  OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), onPressed: () => addPurchase(items), icon: const Icon(Icons.add_rounded), label: mat.Text(L('عملية شراء', 'New purchase'))),
                ]),
                Builder(builder: (_) {
                  final usage = s.data!['usage'] ?? [];
                  final today = DateTime(n.year, n.month, n.day);
                  final week = List<double>.filled(7, 0);
                  final perItem = <String, double>{};
                  for (final u in usage) {
                    final d = DateTime.tryParse(txt(u['used_on']));
                    if (d == null) continue;
                    final i = DateTime(d.year, d.month, d.day).difference(DateTime(today.year, today.month, today.day - 6)).inDays;
                    if (i >= 0 && i < 7) week[i] += amt(u['qty']);
                    final nm = items.where((x) => x['id'] == u['item_id']).map((x) => txt(x['name'])).firstOrNull ?? '-';
                    perItem[nm] = (perItem[nm] ?? 0) + amt(u['qty']);
                  }
                  final top = perItem.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
                  final lowItems = items.where((i) => amt(i['min_qty']) > 0 && amt(i['qty']) <= amt(i['min_qty'])).toList();
                  return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 90), children: [
                    if (lowItems.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: const Color(0xFFFFF1F0), borderRadius: BorderRadius.circular(14)),
                        child: mat.Text(L('قرّب يخلص: ', 'Running low: ') + lowItems.map((i) => txt(i['name']) + ' (' + num2(i['qty']) + ')').join('، '), style: const TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.w800)),
                      ),
                    Panel(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        mat.Text(L('الاستهلاك آخر 7 أيام (عدد الوحدات)', 'Usage, last 7 days (units)'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk)),
                        const SizedBox(height: 10),
                        TapBars(key: ValueKey('uw' + usage.length.toString()), values: week, labels: [for (int k = 0; k < 7; k++) DateFormat('d/M', loc).format(DateTime(today.year, today.month, today.day - 6 + k))]),
                      ]),
                    ),
                    if (top.isNotEmpty) ...[
                      SectionTitle(L('الأكتر استهلاكا (آخر 30 يوم)', 'Most used (last 30 days)')),
                      for (final e in top.take(5))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(children: [
                            SizedBox(width: 90, child: mat.Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: kMuted))),
                            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(minHeight: 10, value: (e.value / top.first.value).clamp(0.0, 1.0), backgroundColor: kLine, color: const Color(0xFF8B7CF6)))),
                            const SizedBox(width: 8),
                            mat.Text(num2(e.value), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                          ]),
                        ),
                    ],
                    SectionTitle(L('السجل', 'Log')),
                    if (usage.isEmpty) const Empty(Icons.science_outlined, 'مفيش استهلاك متسجل. اضغط "سجّل استهلاك".'),
                    for (final u in usage)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Panel(
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                mat.Text((items.where((x) => x['id'] == u['item_id']).map((x) => txt(x['name'])).firstOrNull ?? '-') + '  ×' + num2(u['qty']), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                                mat.Text(fmtDay(u['used_on']) + (txt(u['note']).isEmpty ? '' : '  •  ' + txt(u['note'])), style: TextStyle(color: kMuted, fontSize: 12.5)),
                              ]),
                            ),
                          ]),
                        ),
                      ),
                    FilledButton.icon(style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: kPrimary), onPressed: () => addUsage(items), icon: const Icon(Icons.remove_circle_outline_rounded), label: mat.Text(L('سجّل استهلاك', 'Record usage'))),
                  ]);
                }),
              ]);
            },
          ),
        ),
      );
}

// =================== v39: Accounts redesign ===================
class AccPeriod {
  final String mode;
  final DateTime a;
  AccPeriod(this.mode, this.a);
  // الأسبوع = آخر ٧ أيام تنتهي باليوم المختار (نفس نافذة كارت اللوحة).
  DateTime get start => mode == 'day' ? DateTime(a.year, a.month, a.day) : mode == 'week' ? DateTime(a.year, a.month, a.day - 6) : mode == 'year' ? DateTime(a.year, 1, 1) : DateTime(a.year, a.month, 1);
  DateTime get end => mode == 'day' ? DateTime(a.year, a.month, a.day + 1) : mode == 'week' ? DateTime(a.year, a.month, a.day + 1) : mode == 'year' ? DateTime(a.year + 1, 1, 1) : DateTime(a.year, a.month + 1, 1);
  DateTime get pstart => mode == 'day' ? DateTime(a.year, a.month, a.day - 1) : mode == 'week' ? DateTime(a.year, a.month, a.day - 13) : mode == 'year' ? DateTime(a.year - 1, 1, 1) : DateTime(a.year, a.month - 1, 1);
  int get n => mode == 'day' ? 24 : mode == 'week' ? 7 : mode == 'year' ? 12 : (DateTime(a.year, a.month + 1, 0).day > DateTime(a.year, a.month, 0).day ? DateTime(a.year, a.month + 1, 0).day : DateTime(a.year, a.month, 0).day);
  int idx(DateTime x) => mode == 'day' ? x.hour : mode == 'week' ? DateTime(x.year, x.month, x.day).difference(start).inDays : mode == 'year' ? x.month - 1 : x.day - 1;
  List<String> get labels => [
        for (int i = 0; i < n; i++)
          mode == 'day'
              ? i.toString()
              : mode == 'week'
                  ? DateFormat('d/M', loc).format(DateTime(start.year, start.month, start.day + i))
                  : mode == 'year'
                      ? DateFormat('MMM', loc).format(DateTime(2000, i + 1, 1))
                      : (i + 1).toString()
      ];
  bool get isCurrent {
    final now = DateTime.now();
    return !now.isBefore(start) && now.isBefore(end);
  }
  int get nowIdx => idx(DateTime.now());
  String get curName => mode == 'day' ? L('اليوم ده', 'This day') : mode == 'week' ? L('الأسبوع ده', 'This week') : mode == 'year' ? L('السنة دي', 'This year') : L('الشهر ده', 'This month');
  String get prevName => mode == 'day' ? L('اليوم اللي قبله', 'The day before') : mode == 'week' ? L('الأسبوع اللي فاته', 'The week before') : mode == 'year' ? L('السنة اللي فاتت', 'Last year') : L('الشهر اللي فات', 'Last month');
  List<double> buckets(List<_Inc> inc, DateTime s, DateTime e) {
    final v = List<double>.filled(n, 0);
    for (final x in inc) {
      if (!x.at.isBefore(s) && x.at.isBefore(e)) {
        final i = idx(x.at);
        if (i >= 0 && i < n) v[i] += x.amount;
      }
    }
    return v;
  }
}

Future<List<_Inc>> loadIncomeRange(String cid, DateTime s, DateTime e, {List<dynamic>? paysOut}) async {
  final a = s.toUtc().toIso8601String(), b = e.toUtc().toIso8601String();
  final vis = List<dynamic>.from(await sb.from('visits').select('visit_date, appointment_id, fee, paid, paid_amount').eq('clinic_id', cid).gte('visit_date', a).lt('visit_date', b));
  final pays = List<dynamic>.from(await sb.from('payments').select('created_at, amount, method, voided, appointment_id').eq('clinic_id', cid).gte('created_at', a).lt('created_at', b));
  final chg = List<dynamic>.from(await sb.from('patient_charges').select('created_at, amount, paid_amount').eq('clinic_id', cid).gte('created_at', a).lt('created_at', b));
  paysOut?.addAll(pays);
  return collectIncome(vis, pays, chg);
}

Future<List<dynamic>> loadExpensesRange(String cid, DateTime s, DateTime e) async => List<dynamic>.from(await sb.from('clinic_expenses').select().eq('clinic_id', cid).gte('spent_on', isoDate(s)).lt('spent_on', isoDate(e)).order('spent_on', ascending: false));

Future<List<dynamic>> loadPurchasesRange(String cid, DateTime s, DateTime e) async {
  try {
    return List<dynamic>.from(await sb.from('purchases').select('amount, bought_on').eq('clinic_id', cid).gte('bought_on', isoDate(s)).lt('bought_on', isoDate(e)));
  } catch (_) {
    return [];
  }
}

class _CmpPainter extends CustomPainter {
  final List<double> cur, prev;
  final int cut;
  _CmpPainter(this.cur, this.prev, this.cut);
  Path smooth(List<Offset> pts) {
    final p = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (int i = 1; i < pts.length; i++) {
      final cx = (pts[i - 1].dx + pts[i].dx) / 2;
      p.cubicTo(cx, pts[i - 1].dy, cx, pts[i].dy, pts[i].dx, pts[i].dy);
    }
    return p;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final n = cur.length;
    double mx = 0;
    for (int i = 0; i < n; i++) {
      if (prev[i] > mx) mx = prev[i];
      if (i <= cut && cur[i] > mx) mx = cur[i];
    }
    final top = mx <= 0 ? 1.0 : mx * 1.12;
    Offset pt(int i, double v) => Offset(n == 1 ? size.width / 2 : size.width * i / (n - 1), size.height - (v / top) * (size.height - 8) - 4);
    canvas.drawPath(smooth([for (int i = 0; i < n; i++) pt(i, prev[i])]), Paint()..style = PaintingStyle.stroke..strokeWidth = 2.5..strokeCap = StrokeCap.round..color = const Color(0xFFC3C8DD));
    final c = [for (int i = 0; i <= cut && i < n; i++) pt(i, cur[i])];
    if (c.length < 2) {
      if (c.isNotEmpty) canvas.drawCircle(c[0], 4.5, Paint()..color = kPrimary);
      return;
    }
    final line = smooth(c);
    final area = Path.from(line)..lineTo(c.last.dx, size.height)..lineTo(c.first.dx, size.height)..close();
    canvas.drawPath(area, Paint()..shader = const LinearGradient(colors: [Color(0x446C5CE7), Color(0x006C5CE7)], begin: Alignment.topCenter, end: Alignment.bottomCenter).createShader(Offset.zero & size));
    canvas.drawPath(line, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round..color = const Color(0xFF8B7CF6));
    canvas.drawCircle(c.last, 5, Paint()..color = kPrimary);
    canvas.drawCircle(c.last, 2.2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _CmpPainter o) => true;
}

// "This period vs the one before" with the running total of each, plus the up/down amount.
class CmpChart extends StatelessWidget {
  final List<double> cur, prev;
  final AccPeriod p;
  final String what;
  const CmpChart({super.key, required this.cur, required this.prev, required this.p, required this.what});
  List<double> cum(List<double> v) {
    double s = 0;
    return [for (final x in v) s += x];
  }

  @override
  Widget build(BuildContext context) {
    final cc = cum(cur), pc = cum(prev);
    final cut = p.isCurrent ? p.nowIdx.clamp(0, cc.length - 1) : cc.length - 1;
    final curT = cc[cut];
    final prevT = p.isCurrent ? pc[cut] : pc.last;
    final diff = curT - prevT;
    final pct = prevT > 0 ? (diff / prevT * 100).round() : null;
    final up = diff >= 0;
    final col = diff == 0 ? kMuted : (up ? const Color(0xFF16A34A) : const Color(0xFFDC2626));
    final lab = p.labels;
    return Panel(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(diff == 0 ? Icons.remove_rounded : (up ? Icons.trending_up_rounded : Icons.trending_down_rounded), color: col),
          const SizedBox(width: 8),
          Expanded(
            child: mat.Text(
              diff == 0 ? L('نفس $what ${p.prevName}', 'Same $what as ${p.prevName}') : (up ? L('$what أعلى بـ ${money(diff)}', '$what up by ${money(diff)}') : L('$what أقل بـ ${money(-diff)}', '$what down by ${money(-diff)}')) + (pct == null ? '' : '  (${pct >= 0 ? '+' : ''}$pct%)'),
              style: TextStyle(color: col, fontWeight: FontWeight.w900, fontSize: 15),
            ),
          ),
        ]),
        const SizedBox(height: 4),
        mat.Text('${p.curName}: ${money(curT)}   •   ${p.prevName}${p.isCurrent ? L(' (لحد نفس الوقت)', ' (same point)') : ''}: ${money(prevT)}', style: TextStyle(color: kMuted, fontSize: 12.5)),
        const SizedBox(height: 12),
        SizedBox(height: 130, width: double.infinity, child: Directionality(textDirection: TextDirection.ltr, child: CustomPaint(painter: _CmpPainter(cc, pc, cut)))),
        const SizedBox(height: 6),
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [for (final i in {0, lab.length ~/ 2, lab.length - 1}) mat.Text(lab[i], style: TextStyle(color: kMuted, fontSize: 11))]),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Container(width: 14, height: 4, decoration: BoxDecoration(color: const Color(0xFF8B7CF6), borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 6),
          mat.Text(p.curName, style: TextStyle(color: kMuted, fontSize: 12)),
          const SizedBox(width: 16),
          Container(width: 14, height: 4, decoration: BoxDecoration(color: const Color(0xFFC3C8DD), borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 6),
          mat.Text(p.prevName, style: TextStyle(color: kMuted, fontSize: 12)),
        ]),
      ]),
    );
  }
}

class AccIncomePage extends StatefulWidget {
  final String clinicId;
  final String mode;
  final DateTime month;
  const AccIncomePage({super.key, required this.clinicId, required this.mode, required this.month});
  @override
  State<AccIncomePage> createState() => _AccIncomePageState();
}

class _AccIncomePageState extends State<AccIncomePage> {
  late Future<Map<String, dynamic>> f;
  late AccPeriod p;
  @override
  void initState() {
    super.initState();
    p = AccPeriod(widget.mode, widget.month);
    f = load();
  }

  Future<Map<String, dynamic>> load() async {
    final inc = await loadIncomeRange(widget.clinicId, p.pstart, p.end);
    final a = p.start.toUtc().toIso8601String(), b = p.end.toUtc().toIso8601String();
    final vis = List<dynamic>.from(await sb.from('visits').select('appointment_id, fee, paid, paid_amount, patient_id, patients(full_name)').eq('clinic_id', widget.clinicId).gte('visit_date', a).lt('visit_date', b));
    final pays = List<dynamic>.from(await sb.from('payments').select('appointment_id, voided').eq('clinic_id', widget.clinicId).gte('created_at', a).lt('created_at', b));
    final chg = List<dynamic>.from(await sb.from('patient_charges').select('title, amount, paid_amount, patient_id, patients(full_name)').eq('clinic_id', widget.clinicId).gte('created_at', a).lt('created_at', b));
    return {'inc': inc, 'vis': vis, 'pays': pays, 'chg': chg};
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, L('الإيرادات', 'Revenue')),
        body: FutureBuilder<Map<String, dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            final inc = s.data!['inc'] as List<_Inc>;
            final cur = p.buckets(inc, p.start, p.end);
            final prev = p.buckets(inc, p.pstart, p.start);
            final total = cur.fold<double>(0, (a, b) => a + b);
            final fromVisits = inc.where((x) => x.kind == 'v' && !x.at.isBefore(p.start) && x.at.isBefore(p.end)).fold<double>(0, (a, x) => a + x.amount);
            final fromChg = inc.where((x) => x.kind == 'c' && !x.at.isBefore(p.start) && x.at.isBefore(p.end)).fold<double>(0, (a, x) => a + x.amount);
            final payAppts = {for (final x in s.data!['pays'] as List) if (x['voided'] != true && x['appointment_id'] != null) txt(x['appointment_id'])};
            final unpaid = <Map<String, dynamic>>[];
            for (final v in s.data!['vis'] as List) {
              if (payAppts.contains(txt(v['appointment_id']))) continue;
              final ow = vOwed(v);
              if (ow > 0) unpaid.add({'name': v['patients'] is Map ? txt(v['patients']['full_name']) : '', 'what': L('كشف', 'Visit'), 'owed': ow, 'pid': v['patient_id']});
            }
            for (final x in s.data!['chg'] as List) {
              final ow = amt(x['amount']) - amt(x['paid_amount']);
              if (ow > 0.001) unpaid.add({'name': x['patients'] is Map ? txt(x['patients']['full_name']) : '', 'what': txt(x['title']), 'owed': ow, 'pid': x['patient_id']});
            }
            final unpaidTotal = unpaid.fold<double>(0, (a, x) => a + amt(x['owed']));
            return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              mat.Text(pLabelOf(p), style: TextStyle(color: kMuted)),
              mat.Text(money(total), style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: kInk)),
              const SizedBox(height: 10),
              CmpChart(cur: cur, prev: prev, p: p, what: L('الإيراد', 'Revenue')),
              const SizedBox(height: 12),
              Panel(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  mat.Text(p.mode == 'day' ? L('الإيراد بالساعة', 'By hour') : p.mode == 'year' ? L('الإيراد بالشهور', 'By month') : L('الإيراد بالأيام', 'By day'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk)),
                  const SizedBox(height: 10),
                  TapBars(key: ValueKey(p.mode + total.toString()), values: cur, labels: p.labels),
                ]),
              ),
              const SizedBox(height: 12),
              Panel(
                child: Row(children: [
                  SizedBox(width: 90, height: 90, child: CustomPaint(painter: _DonutPainter([fromVisits, fromChg], const [Color(0xFF8B7CF6), Color(0xFF93C5FD)]))),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(children: [
                      for (final e in [[L('كشوفات', 'Visits'), fromVisits, const Color(0xFF8B7CF6)], [L('عمليات ورسوم', 'Procedures'), fromChg, const Color(0xFF93C5FD)]])
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(children: [
                            Container(width: 9, height: 9, decoration: BoxDecoration(color: e[2] as Color, shape: BoxShape.circle)),
                            const SizedBox(width: 8),
                            Expanded(child: mat.Text(e[0] as String, style: TextStyle(color: kMuted, fontSize: 13))),
                            mat.Text(money(e[1]), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          ]),
                        ),
                    ]),
                  ),
                ]),
              ),
              SectionTitle(L('لم يُحصّل: ${money(unpaidTotal)}', 'Not collected: ${money(unpaidTotal)}')),
              if (unpaid.isEmpty) Empty(Icons.check_circle_outline_rounded, L('كله اتحصّل ✓', 'Everything collected ✓')),
              for (final x in unpaid)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    onTap: x['pid'] == null ? null : () => openPatient(context, widget.clinicId, x['pid']),
                    child: Row(children: [
                      Avatar(txt(x['name'])),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [mat.Text(txt(x['name']), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)), mat.Text(txt(x['what']), style: TextStyle(color: kMuted, fontSize: 12.5))])),
                      mat.Text(money(x['owed']), style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFFDC2626))),
                    ]),
                  ),
                ),
            ]);
          },
        ),
      );
}

String pLabelOf(AccPeriod p) => p.mode == 'day'
    ? DateFormat('EEEE d MMMM yyyy', loc).format(p.a)
    : p.mode == 'week'
        ? DateFormat('d/M', loc).format(DateTime(p.a.year, p.a.month, p.a.day - 6)) + '  →  ' + DateFormat('d/M', loc).format(p.a)
        : p.mode == 'year'
            ? DateFormat('yyyy', loc).format(p.a)
            : DateFormat('MMMM yyyy', loc).format(p.a);

class AccExpensesPage extends StatefulWidget {
  final String clinicId;
  final String mode;
  final DateTime month;
  const AccExpensesPage({super.key, required this.clinicId, required this.mode, required this.month});
  @override
  State<AccExpensesPage> createState() => _AccExpensesPageState();
}

class _AccExpensesPageState extends State<AccExpensesPage> {
  late Future<List<dynamic>> f;
  late AccPeriod p;
  @override
  void initState() {
    super.initState();
    p = AccPeriod(widget.mode, widget.month);
    f = loadExpensesRange(widget.clinicId, p.pstart, p.end);
  }

  void reload() => setState(() => f = loadExpensesRange(widget.clinicId, p.pstart, p.end));

  Future<void> add() async {
    final title = TextEditingController();
    final amount = TextEditingController();
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: mat.Text(L('مصروف جديد', 'New expense')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, decoration: deco(L('البيان (مثلاً: إيجار، مستهلكات)', 'What (rent, supplies)'), Icons.receipt_long_outlined)),
          const SizedBox(height: 10),
          TextField(controller: amount, keyboardType: TextInputType.number, decoration: deco(L('المبلغ', 'Amount'), Icons.payments_outlined)),
          const SizedBox(height: 10),
          TextField(controller: note, decoration: deco(L('ملاحظة (اختياري)', 'Note (optional)'), Icons.notes_rounded)),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: mat.Text(L('إلغاء', 'Cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: mat.Text(L('حفظ', 'Save')))],
      ),
    );
    if (ok != true) return;
    final a = double.tryParse(amount.text.trim().replaceAll(',', '.')) ?? 0;
    if (title.text.trim().isEmpty || a <= 0) {
      if (mounted) toast(context, L('اكتب البيان والمبلغ صح', 'Enter a title and a valid amount'));
      return;
    }
    try {
      await sb.from('clinic_expenses').insert({'clinic_id': widget.clinicId, 'title': title.text.trim(), 'amount': a, 'note': note.text.trim().isEmpty ? null : note.text.trim()});
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    }
    reload();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, L('المصاريف', 'Expenses')),
        body: FutureBuilder<List<dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            final all = s.data!;
            final inc = [for (final x in all) _Inc(DateTime.tryParse(txt(x['spent_on'])) ?? DateTime.now(), amt(x['amount']))];
            // expenses are dated by day: in day mode the chart shows the last 7 days instead of hours
            final cur = p.buckets(inc, p.start, p.end);
            final prev = p.buckets(inc, p.pstart, p.start);
            final list = all.where((x) {
              final d = DateTime.tryParse(txt(x['spent_on']));
              return d != null && !d.isBefore(p.start) && d.isBefore(p.end);
            }).toList();
            final total = list.fold<double>(0, (a, x) => a + amt(x['amount']));
            final dayMode = p.mode == 'day';
            final week = List<double>.filled(7, 0);
            if (dayMode) {
              for (final x in inc) {
                final i = DateTime(x.at.year, x.at.month, x.at.day).difference(DateTime(p.a.year, p.a.month, p.a.day - 6)).inDays;
                if (i >= 0 && i < 7) week[i] += x.amount;
              }
            }
            return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              mat.Text(pLabelOf(p), style: TextStyle(color: kMuted)),
              mat.Text(money(total), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Color(0xFFB45309))),
              const SizedBox(height: 10),
              if (!dayMode) CmpChart(cur: cur, prev: prev, p: p, what: L('المصاريف', 'Expenses')),
              if (dayMode)
                Panel(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    mat.Text(L('مصاريف آخر 7 أيام', 'Expenses, last 7 days'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk)),
                    const SizedBox(height: 10),
                    TapBars(values: week, labels: [for (int i = 0; i < 7; i++) DateFormat('d/M', loc).format(DateTime(p.a.year, p.a.month, p.a.day - 6 + i))]),
                  ]),
                ),
              SectionTitle(L('البنود', 'Items')),
              if (list.isEmpty) Empty(Icons.receipt_long_outlined, L('مفيش مصاريف في الفترة دي', 'No expenses in this period')),
              for (final x in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          mat.Text(txt(x['title']), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
                          mat.Text(fmtDay(x['spent_on']) + (txt(x['note']).isEmpty ? '' : '  •  ' + txt(x['note'])), style: TextStyle(color: kMuted, fontSize: 12.5)),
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
              OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)), onPressed: add, icon: const Icon(Icons.add_rounded), label: mat.Text(L('إضافة مصروف', 'Add expense'))),
            ]);
          },
        ),
      );
}

/* المريض صاحب الحساب الحالي — مربوط بالـuser_id بتاع الجلسة، ومفيش أي بديل.
   قبل كده كنا بنجيب «أول صف في العيادة» بالعيادة بس، وده كان ممكن يعرض أو يحفظ
   على بيانات مريض تاني. دلوقتي لو مفيش صف بالـuser_id ده في العيادة دي، بترجع
   null، والشاشات بتقول للمريض إن حسابه لسه مش مربوط بملف. */
Future<Map<String, dynamic>?> myPatientRow(String clinicId) async {
  final uid = sb.auth.currentUser?.id;
  if (uid == null || clinicId.isEmpty) return null;
  // limit(1) مش maybeSingle: صفين لنفس الحساب في نفس العيادة (بيحصل) كانوا
  // بيخلّوا maybeSingle يرمي، فالصفحة تفضل فاضية من غير سبب واضح.
  List<dynamic> rows = const [];
  try {
    // ترتيب ثابت (الأقدم الأول) عشان نفس الحساب مايتنقلش بين صفّين من فتحة لفتحة.
    rows = List<dynamic>.from(await sb
        .from('patients')
        .select('id, full_name')
        .eq('clinic_id', clinicId)
        .eq('user_id', uid)
        .order('created_at', ascending: true)
        .limit(5));
  } catch (_) {
    try {
      rows = List<dynamic>.from(await sb
          .from('patients')
          .select('id, full_name')
          .eq('clinic_id', clinicId)
          .eq('user_id', uid)
          .limit(1));
    } catch (_) {
      return null;
    }
  }
  if (rows.isEmpty) return null;
  if (rows.length == 1) return Map<String, dynamic>.from(rows.first as Map);
  // لو فيه أكتر من صف: نفضّل الصف اللي عنده تاريخ مرضي محفوظ، وإلا الأقدم
  try {
    final ids = [for (final r in rows) txt((r as Map)['id'])];
    final inRows = List<dynamic>.from(
        await sb.from('patient_intake').select('patient_id').inFilter('patient_id', ids));
    final withIntake = {for (final r in inRows) txt((r as Map)['patient_id'])};
    for (final r in rows) {
      if (withIntake.contains(txt((r as Map)['id']))) return Map<String, dynamic>.from(r as Map);
    }
  } catch (_) {}
  return Map<String, dynamic>.from(rows.first as Map);
}

// ===== v40: first-booking medical history (intake) =====
const List<List<String>> kIntakeQs = [
  ['diabetes', 'عندك سكر؟', 'Do you have diabetes?', '', 'سكر'],
  ['pressure', 'عندك ضغط؟', 'Do you have high blood pressure?', '', 'ضغط'],
  ['heart', 'عندك مرض في القلب أو صمامات؟', 'Heart disease or valve problems?', '', 'قلب/صمامات'],
  ['kidney_liver', 'عندك مشاكل في الكلى أو الكبد؟', 'Kidney or liver problems?', '', 'كلى/كبد'],
  ['bleeding', 'بتعاني من نزيف طويل أو بتاخد سيولة في الدم؟', 'Long bleeding or blood thinners?', '', 'نزيف/سيولة دم'],
  ['drug_allergy', 'عندك حساسية من دوا؟', 'Allergic to any medicine?', 'اكتب اسم الدوا (مثلا: بنسلين)', 'حساسية دوا'],
  ['anesth_allergy', 'عندك حساسية من مخدر الأسنان أو اللاتكس؟', 'Allergic to dental anesthetic or latex?', '', 'حساسية مخدر/لاتكس'],
  ['meds', 'بتاخد أدوية حالياً؟', 'Taking any medicine now?', 'اكتب أسماء الأدوية', 'أدوية'],
  ['surgery', 'عملت عملية جراحية قبل كده؟', 'Any previous surgery?', 'اكتب إيه العملية', 'عملية جراحية'],
  ['pregnant', 'حامل أو بترضّعي؟', 'Pregnant or breastfeeding?', '', 'حامل/رضاعة'],
  ['smoker', 'مدخن؟', 'Do you smoke?', '', 'مدخن'],
];
const Set<String> kIntakeNoAlert = {'surgery', 'smoker'};

List<String> intakeAlerts(Map? row) {
  if (row == null) return [];
  final ans = row['answers'] is Map ? row['answers'] as Map : {};
  final det = row['details'] is Map ? row['details'] as Map : {};
  final out = <String>[];
  for (final q in kIntakeQs) {
    if (kIntakeNoAlert.contains(q[0])) continue;
    if (ans[q[0]] == true) {
      final d = txt(det[q[0]]);
      out.add(q[4] + (d.isEmpty ? '' : ': ' + d));
    }
  }
  return out;
}

Future<List<dynamic>> attachAlerts(List<dynamic> appts) async {
  try {
    final ids = <String>{
      for (final a in appts)
        if (a['patients'] is Map && a['patients']['id'] != null) a['patients']['id'].toString()
    }.toList();
    if (ids.isEmpty) return appts;
    final rows = List<dynamic>.from(await sb.from('patient_intake').select('patient_id, answers, details').inFilter('patient_id', ids));
    final byP = {for (final r in rows) txt(r['patient_id']): r};
    for (final a in appts) {
      if (a is Map && a['patients'] is Map) {
        final al = intakeAlerts(byP[txt(a['patients']['id'])] as Map?);
        if (al.isNotEmpty) a['_alerts'] = al;
      }
    }
  } catch (_) {}
  return appts;
}

class IntakeFormPage extends StatefulWidget {
  final String clinicId, patientId;
  final Map? existing;
  const IntakeFormPage({super.key, required this.clinicId, required this.patientId, this.existing});
  @override
  State<IntakeFormPage> createState() => _IntakeFormPageState();
}

class _IntakeFormPageState extends State<IntakeFormPage> {
  final ans = <String, bool?>{};
  final det = <String, TextEditingController>{};
  // مفتاح لكل سؤال عشان ننزل عليه لو لسه من غير إجابة
  final qKeys = <String, GlobalKey>{for (final q in kIntakeQs) q[0]: GlobalKey()};
  bool showMissing = false;

  // عدد الأسئلة اللي لسه من غير إجابة (السؤال اللي مش بيتعرض مش بيتحسب)
  int get missingCount => [
        for (final q in kIntakeQs)
          if (!(q[0] == 'pregnant' && sex != 'female') && ans[q[0]] == null) q[0]
      ].length;
  final complaint = TextEditingController();
  String? sex;
  final age = TextEditingController();
  bool legacy = false;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    for (final q in kIntakeQs) {
      ans[q[0]] = null;
      det[q[0]] = TextEditingController();
    }
    final e = widget.existing;
    if (e != null) {
      final a = e['answers'] is Map ? e['answers'] as Map : {};
      final d = e['details'] is Map ? e['details'] as Map : {};
      for (final q in kIntakeQs) {
        ans[q[0]] = (txt(d['_v']) == '2' && a.containsKey(q[0])) ? a[q[0]] == true : null;
        det[q[0]]!.text = txt(d[q[0]]);
      }
      legacy = txt(d['_v']) != '2';
      complaint.text = txt(e['complaint']);
      age.text = txt(e['age']);
      final s = txt(e['sex']);
      sex = s.isEmpty ? null : s;
    }
  }

  Future<void> save() async {
    if (sex == null) {
      toast(context, L('اختار ذكر أو أنثى الأول', 'Please choose male or female first'));
      return;
    }
    final ag = int.tryParse(age.text.trim());
    if (ag == null || ag < 0 || ag > 120) {
      toast(context, L('اكتب العمر بالأرقام', 'Enter the age as a number'));
      return;
    }
    final missing = [for (final q in kIntakeQs) if (!(q[0] == 'pregnant' && sex != 'female') && ans[q[0]] == null) q[0]];
    if (missing.isNotEmpty) {
      // بنعلّم السؤال الناقص وننزل عليه، بدل توست صغير ممكن ميتقراش
      setState(() => showMissing = true);
      final k = qKeys[missing.first];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = k?.currentContext;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 350), alignment: 0.15);
        }
      });
      toast(context, L('لسه ${missing.length} سؤال ما اتجاوبش — علّمناهم بالأحمر. اختار نعم أو لا لكل سؤال عشان يتحفظ.',
          '${missing.length} question(s) still unanswered — marked in red. Choose Yes or No for each so it saves.'));
      return;
    }
    if (widget.patientId.trim().isEmpty) {
      toast(context, L('مفيش ملف في العيادة مربوط بحسابك، فمفيش حاجة تتحفظ. كلّم العيادة.', 'No clinic file is linked to your account, so nothing can be saved. Please contact the clinic.'));
      return;
    }
    setState(() => busy = true);
    final payload = <String, dynamic>{
      'age': ag,
      'clinic_id': widget.clinicId,
      'patient_id': widget.patientId,
      'sex': sex,
      'answers': {for (final q in kIntakeQs) q[0]: (q[0] == 'pregnant' && sex != 'female') ? false : (ans[q[0]] == true)},
      'details': {for (final q in kIntakeQs) if (ans[q[0]] == true && det[q[0]]!.text.trim().isNotEmpty) q[0]: det[q[0]]!.text.trim(), '_v': '2'},
      'complaint': complaint.text.trim().isEmpty ? null : complaint.text.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    /* الحفظ على تلات درجات عشان مايفشلش في صمت:
       ١) upsert على patient_id (المسار العادي).
       ٢) لو فشل (مثلاً مفيش unique index على patient_id): ندوّر على الصف
          ونعدّله، ولو مش موجود نضيفه — نفس النتيجة من غير ما نعتمد على الفهرس.
       ٣) بعد أي كتابة نقرا الصف تاني ونتأكد إنه موجود بالبيانات الجديدة.
       ولو مفيش صف بعد كل ده: الشاشة مابتتقفلش وبتقول للمريض إنه ماتحفظش. */
    String why = '';
    var wrote = false;
    try {
      final saved = List<dynamic>.from(await sb.from('patient_intake').upsert(payload, onConflict: 'patient_id').select('id'));
      wrote = saved.isNotEmpty;
    } catch (e) {
      why = e.toString();
    }
    if (!wrote) {
      try {
        Map? row;
        try {
          row = await sb.from('patient_intake').select('id').eq('patient_id', widget.patientId).maybeSingle();
        } catch (_) {
          row = null;
        }
        if (row != null) {
          final upd = List<dynamic>.from(await sb.from('patient_intake').update(payload).eq('id', row['id']).select('id'));
          wrote = upd.isNotEmpty;
        } else {
          final ins = List<dynamic>.from(await sb.from('patient_intake').insert(payload).select('id'));
          wrote = ins.isNotEmpty;
        }
      } catch (e) {
        why = why.isEmpty ? e.toString() : why;
      }
    }
    var confirmed = false;
    try {
      final back = await sb.from('patient_intake').select('id, answers').eq('patient_id', widget.patientId).maybeSingle();
      confirmed = back != null;
      if (back != null) wrote = true;
    } catch (_) {
      // القراءة نفسها ممنوعة: بنمشي على نتيجة الكتابة، ومش بنقفل الشاشة لو فشلت.
      confirmed = wrote;
    }
    if (wrote && confirmed) {
      if (mounted) Navigator.pop(context, true);
      return;
    }
    if (mounted) {
      setState(() => busy = false);
      final short = why.length > 120 ? why.substring(0, 120) : why;
      toast(
          context,
          L('ماتحفظش — الإجابات لسه على الشاشة. جرّب تاني، ولو حصل تاني كلّم العيادة.${short.isEmpty ? '' : '\n' + short}',
              'Not saved — your answers are still on screen. Try again, and call the clinic if it happens again.${short.isEmpty ? '' : '\n' + short}'));
    }
  }

  Widget yn(String key) {
    Widget b(String t, bool v, Color c) {
      final sel = ans[key] == v;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => ans[key] = v),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(color: sel ? c : kChip, borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: mat.Text(t, style: TextStyle(color: sel ? Colors.white : kMuted, fontWeight: sel ? FontWeight.w800 : FontWeight.w500)),
          ),
        ),
      );
    }

    return Row(children: [b(L('نعم', 'Yes'), true, const Color(0xFF16A34A)), const SizedBox(width: 8), b(L('لا', 'No'), false, const Color(0xFFDC2626))]);
  }

  Widget sexBtn(String v, String t) {
    final sel = sex == v;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => sex = v),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(color: sel ? kPrimary : kChip, borderRadius: BorderRadius.circular(12)),
          alignment: Alignment.center,
          child: mat.Text(t, style: TextStyle(color: sel ? Colors.white : kMuted, fontWeight: sel ? FontWeight.w800 : FontWeight.w500)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final edit = widget.existing != null;
    var n = 0;
    return Scaffold(
      appBar: pageBar(context, L('أسئلة قبل أول كشف', 'Before your first visit')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 30), children: [
        mat.Text(L('بتتسأل مرة واحدة بس. دي لسلامتك.', 'Asked once only. This is for your safety.'), style: TextStyle(color: kMuted)),
        if (legacy)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFFFF7E6), borderRadius: BorderRadius.circular(12)),
            child: mat.Text(L('راجع كل إجابة واختار نعم أو لا لكل سؤال. مفيش حاجة بتتحفظ من غير ما تختارها.', 'Please review and choose Yes or No for every question. Nothing is saved unless you choose it.'), style: const TextStyle(color: Color(0xFF92400E), fontSize: 13)),
          ),
        const SizedBox(height: 10),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            mat.Text(L('النوع والعمر', 'Sex and age'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
            const SizedBox(height: 8),
            Row(children: [sexBtn('male', L('ذكر', 'Male')), const SizedBox(width: 8), sexBtn('female', L('أنثى', 'Female'))]),
            const SizedBox(height: 12),
            TextField(controller: age, keyboardType: TextInputType.number, decoration: deco(L('العمر', 'Age'), Icons.cake_outlined)),
          ]),
        ),
        for (final q in kIntakeQs)
          if (q[0] != 'pregnant' || sex == 'female')
            Padding(
              key: qKeys[q[0]],
              padding: const EdgeInsets.only(top: 10),
              child: Container(
                decoration: (showMissing && ans[q[0]] == null)
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFDC2626), width: 2))
                    : null,
                child: Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  mat.Text('${++n}. ' + L(q[1], q[2]), style: TextStyle(fontWeight: FontWeight.w700, color: kInk, height: 1.4)),
                  const SizedBox(height: 10),
                  yn(q[0]),
                  if (ans[q[0]] == true && q[3].isNotEmpty) ...[
                    const SizedBox(height: 10),
                    TextField(controller: det[q[0]], decoration: deco(q[3], Icons.edit_note_rounded)),
                  ],
                ]),
              ),
              ),
            ),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              mat.Text('${++n}. ' + L('إيه شكواك النهاردة؟', 'What brings you in today?'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk)),
              const SizedBox(height: 10),
              TextField(controller: complaint, minLines: 2, maxLines: 4, decoration: deco(L('اكتب هنا...', 'Type here...'), Icons.edit_outlined)),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54), backgroundColor: kPrimary),
          onPressed: busy ? null : save,
          child: mat.Text(
              busy
                  ? L('جاري الحفظ...', 'Saving...')
                  : (missingCount > 0
                      ? L('ناقص $missingCount سؤال', '$missingCount question(s) left')
                      : (edit ? L('حفظ', 'Save') : L('كمّل الحجز', 'Continue booking'))),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}

// Doctor: the patient's medical history card (red alerts for important yes answers).
class IntakeCard extends StatefulWidget {
  final String clinicId, patientId;
  // الكارت نفسه بيفتح تاريخ المريض كله. في صفحة التاريخ بنقفلها عشان مفيش لفّة.
  final bool linkHistory;
  const IntakeCard({super.key, required this.clinicId, required this.patientId, this.linkHistory = true});
  @override
  State<IntakeCard> createState() => _IntakeCardState();
}

class _IntakeCardState extends State<IntakeCard> {
  late Future<Map?> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  // بند ١: الضغط على التاريخ المرضي بيفتح تاريخ المريض في كل الزيارات.
  void openHistory() {
    if (!widget.linkHistory || gStaffMode) return;
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => PatientHistoryPage(clinicId: widget.clinicId, patientId: widget.patientId),
    ));
  }

  Future<Map?> load() async {
    if (gStaffMode) return null;   // التاريخ المرضي للدكتور بس
    try {
      return await sb.from('patient_intake').select().eq('patient_id', widget.patientId).maybeSingle();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (gStaffMode) return const SizedBox.shrink();
    return _buildCard(context);
  }

  Widget _buildCard(BuildContext context) => FutureBuilder<Map?>(
        future: f,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) return const SizedBox.shrink();
          final row = s.data;
          if (row == null) {
            return Padding(
              padding: const EdgeInsets.only(top: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: openHistory,
                child: Panel(
                child: Row(children: [
                  Icon(Icons.assignment_outlined, color: kMuted),
                  const SizedBox(width: 10),
                  Expanded(child: mat.Text(L('التاريخ المرضي: المريض لسه ما جاوبش', 'Medical history: not filled yet'), style: TextStyle(color: kMuted))),
                  TextButton(
                    onPressed: () async {
                      final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => IntakeFormPage(clinicId: widget.clinicId, patientId: widget.patientId)));
                      if (ok == true) setState(() => f = load());
                    },
                    child: mat.Text(L('املأه', 'Fill in')),
                  ),
                ]),
              ),
              ),
            );
          }
          final ans = row['answers'] is Map ? row['answers'] as Map : {};
          final det = row['details'] is Map ? row['details'] as Map : {};
          final alerts = intakeAlerts(row);
          final neutralYes = [for (final q in kIntakeQs) if (kIntakeNoAlert.contains(q[0]) && ans[q[0]] == true) q[4] + (txt(det[q[0]]).isEmpty ? '' : ': ' + txt(det[q[0]]))];
          final legacyRow = txt(det['_v']) != '2';
          final noList = legacyRow ? <String>[] : [for (final q in kIntakeQs) if (ans[q[0]] != true && !(q[0] == 'pregnant' && txt(row['sex']) != 'female')) q[4]];
          return Padding(
            padding: const EdgeInsets.only(top: 10),
            child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: openHistory,
            child: Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.assignment_rounded, color: kPrimary),
                  const SizedBox(width: 8),
                  Expanded(child: mat.Text(L('التاريخ المرضي', 'Medical history'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk))),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () async {
                      final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => IntakeFormPage(clinicId: widget.clinicId, patientId: widget.patientId, existing: row)));
                      if (ok == true) setState(() => f = load());
                    },
                  ),
                ]),
                if (txt(row['age']).isNotEmpty || txt(row['sex']).isNotEmpty) mat.Text(L('العمر: ', 'Age: ') + (txt(row['age']).isEmpty ? '-' : txt(row['age'])) + '  •  ' + (txt(row['sex']) == 'female' ? L('أنثى', 'Female') : L('ذكر', 'Male')), style: TextStyle(color: kMuted)),
                const SizedBox(height: 6),
                for (final a in alerts)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFFEECEC), border: Border.all(color: const Color(0xFFDC2626)), borderRadius: BorderRadius.circular(12)),
                    child: mat.Text('⚠ ' + a, style: const TextStyle(color: Color(0xFFB91C1C), fontWeight: FontWeight.w800, fontSize: 13.5)),
                  ),
                if (alerts.isEmpty) mat.Text(L('مفيش تنبيهات طبية.', 'No medical alerts.'), style: const TextStyle(color: Color(0xFF15803D), fontWeight: FontWeight.w700)),
                if (neutralYes.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: mat.Text(neutralYes.join('، '), style: TextStyle(color: kInk))),
                if (legacyRow)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFFFF7E6), borderRadius: BorderRadius.circular(12)),
                    child: mat.Text(L('إجابات "لا" لسه ما اتأكدتش. اطلب من المريض يراجع الشارت أو عدّله بنفسك من القلم.', 'The "No" answers are not confirmed yet. Ask the patient to review the chart or edit it with the pencil.'), style: const TextStyle(color: Color(0xFF92400E), fontSize: 12.5)),
                  ),
                if (noList.isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: const Color(0xFFEAF7EF), borderRadius: BorderRadius.circular(12)),
                    child: mat.Text(L('لا: ', 'No: ') + noList.join('، '), style: const TextStyle(color: Color(0xFF15803D), fontSize: 12.5)),
                  ),
                if (txt(row['complaint']).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: mat.Text(L('الشكوى: ', 'Complaint: ') + txt(row['complaint']), style: TextStyle(color: kInk))),
                Padding(padding: const EdgeInsets.only(top: 8), child: mat.Text(L('اتملّت في أول حجز • ', 'Filled at first booking • ') + fmtDay(row['created_at']), style: TextStyle(color: kMuted, fontSize: 12))),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(children: [
                    const Icon(Icons.history_rounded, size: 16, color: Color(0xFF9AA3B2)),
                    const SizedBox(width: 6),
                    Expanded(child: mat.Text(L('اضغط تشوف تاريخ المريض في كل الزيارات', 'Tap to see this patient history across every visit'), style: TextStyle(color: kMuted, fontSize: 12))),
                    const Icon(Icons.chevron_left_rounded, size: 18, color: Color(0xFF9AA3B2)),
                  ]),
                ),
              ]),
            ),
            ),
          );
        },
      );
}

// ===== بند ١: تاريخ المريض كله في كل زيارة (من الضغط على التاريخ المرضي) =====
class PatientHistoryPage extends StatefulWidget {
  final String clinicId, patientId;
  const PatientHistoryPage({super.key, required this.clinicId, required this.patientId});
  @override
  State<PatientHistoryPage> createState() => _PatientHistoryPageState();
}

class _PatientHistoryPageState extends State<PatientHistoryPage> {
  late Future<Map<String, dynamic>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<Map<String, dynamic>> load() async {
    if (gStaffMode) return {'blocked': true, 'visits': <dynamic>[], 'teeth': <String, List<dynamic>>{}, 'plans': <dynamic>[], 'patient': null};
    List<dynamic> vis = [];
    try {
      vis = List<dynamic>.from(await sb
          .from('visits')
          .select(gStaffMode ? '*, prescription_items(*)' : '*, prescription_items(*), visit_private_notes(note)')
          .eq('patient_id', widget.patientId)
          .order('visit_date', ascending: false));
    } catch (_) {
      try {
        vis = List<dynamic>.from(await sb
            .from('visits')
            .select('*, prescription_items(*)')
            .eq('patient_id', widget.patientId)
            .order('visit_date', ascending: false));
      } catch (_) {}
    }
    final byVisit = <String, List<dynamic>>{};
    try {
      final tt = List<dynamic>.from(await sb
          .from('visit_teeth')
          .select('visit_id, tooth, status, complaint, note, plan')
          .eq('patient_id', widget.patientId));
      for (final t in tt) {
        byVisit.putIfAbsent(txt(t['visit_id']), () => <dynamic>[]).add(t);
      }
    } catch (_) {}
    var plans = <dynamic>[];
    try {
      plans = List<dynamic>.from(await sb
          .from('treatment_plans')
          .select('title, tooth, status, created_at, plan_sessions(title, done)')
          .eq('patient_id', widget.patientId)
          .order('created_at', ascending: false));
    } catch (_) {}
    Map? pat;
    try {
      pat = await sb.from('patients').select('full_name, phone, birth_date, allergies, chronic_conditions').eq('id', widget.patientId).maybeSingle();
    } catch (_) {}
    return {'visits': vis, 'teeth': byVisit, 'plans': plans, 'patient': pat};
  }

  String statusName(String st) {
    final e = kToothStatus[st];
    return e == null ? st : L(e[0] as String, e[1] as String);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'تاريخ المريض'),
        body: FutureBuilder<Map<String, dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            final d = s.data!;
            final vis = d['visits'] as List<dynamic>;
            final byVisit = d['teeth'] as Map<String, List<dynamic>>;
            final plans = d['plans'] as List<dynamic>;
            if (d['blocked'] == true) return const Empty(Icons.lock_outline_rounded, 'التاريخ المرضي والملاحظات الخاصة للدكتور بس.');
            final pat = d['patient'] as Map?;
            final name = pat == null ? '' : txt(pat['full_name']);
            return RefreshIndicator(
              onRefresh: () async => setState(() => f = load()),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: [
                if (name.isNotEmpty || (pat != null && txt(pat['phone']).isNotEmpty))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      child: Row(children: [
                        const Icon(Icons.person_rounded, color: kPrimary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            mat.Text(name, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: kInk)),
                            if (pat != null && txt(pat['phone']).isNotEmpty) mat.Text(txt(pat['phone']), style: TextStyle(color: kMuted, fontSize: 13)),
                          ]),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(20)),
                          child: mat.Text('${vis.length} ' + L('زيارة', 'visits'), style: TextStyle(color: kPrimaryDark, fontWeight: FontWeight.w800, fontSize: 12.5)),
                        ),
                      ]),
                    ),
                  ),
                IntakeCard(clinicId: widget.clinicId, patientId: widget.patientId, linkHistory: false),
                const SectionTitle('الزيارات'),
                if (vis.isEmpty) const Empty(Icons.history_rounded, 'مفيش زيارات متسجلة لسه.'),
                for (final v in vis)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      VisitCard(v: v, showPrivate: !gStaffMode),
                      if ((byVisit[txt(v['id'])] ?? const <dynamic>[]).isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6, left: 4, right: 4),
                          child: Wrap(spacing: 6, runSpacing: 6, children: [
                            for (final t in byVisit[txt(v['id'])]!)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(20)),
                                child: mat.Text(
                                  L('سن ', 'Tooth ') + txt(t['tooth']) + '  •  ' + statusName(txt(t['status'])),
                                  style: TextStyle(color: kInk, fontSize: 11.5, fontWeight: FontWeight.w700),
                                ),
                              ),
                          ]),
                        ),
                    ]),
                  ),
                if (plans.isNotEmpty) ...[
                  const SectionTitle('خطط العلاج'),
                  for (final p in plans)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Panel(
                        child: Row(children: [
                          const Icon(Icons.checklist_rounded, color: kPrimary, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              mat.Text(txt(p['title']) + (txt(p['tooth']).isEmpty ? '' : '  •  ' + L('سن ', 'Tooth ') + txt(p['tooth'])), style: TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                              mat.Text(fmtDay(p['created_at']) + '  •  ' + (txt(p['status']) == 'done' ? L('خلصت', 'Done') : txt(p['status']) == 'cancelled' ? L('ملغية', 'Cancelled') : L('شغالة', 'Active')), style: TextStyle(color: kMuted, fontSize: 12)),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                ],
              ]),
            );
          },
        ),
      );
}

// ===== v43: one icon row (orthodontics, teeth, accounts) used on every patient page =====
class PatientQuickRow extends StatefulWidget {
  final String clinicId, patientId;
  final Map? patient;
  const PatientQuickRow({super.key, required this.clinicId, required this.patientId, this.patient});
  @override
  State<PatientQuickRow> createState() => _PatientQuickRowState();
}

class _PatientQuickRowState extends State<PatientQuickRow> {
  bool hasOrtho = false, hasTeeth = false, hasDebt = false;
  // مش بنعتمد على gStaffMode لوحده — بنقرأ الدور بنفسنا من الداتابيز.
  bool? isStaff;
  Map? p;
  @override
  void initState() {
    super.initState();
    p = widget.patient;
    flags();
    whoAmI();
  }

  Future<void> whoAmI() async {
    var staff = gStaffMode;
    try {
      final uid = sb.auth.currentUser?.id;
      if (uid != null) {
        final m = await sb.from('clinic_members').select('role').eq('clinic_id', widget.clinicId).eq('user_id', uid).maybeSingle();
        staff = m != null && txt(m['role']) == 'staff';
      }
    } catch (_) {}
    gStaffRole = staff;
    if (mounted) setState(() => isStaff = staff);
  }

  Future<Map?> patientMap() async {
    if (p != null) return p;
    try {
      p = await sb.from('patients').select().eq('id', widget.patientId).maybeSingle();
    } catch (_) {}
    return p;
  }

  Future<void> flags() async {
    final pid = widget.patientId;
    try {
      hasOrtho = (await sb.from('ortho_cases').select('id').eq('patient_id', pid).limit(1) as List).isNotEmpty;
    } catch (_) {}
    try {
      hasTeeth = (await sb.from('tooth_status').select('tooth').eq('patient_id', pid).limit(1) as List).isNotEmpty;
    } catch (_) {}
    try {
      final ch = await sb.from('patient_charges').select('amount, paid_amount').eq('patient_id', pid) as List;
      hasDebt = ch.fold<double>(0, (a, x) => a + amt(x['amount']) - amt(x['paid_amount'])) > 0.5;
    } catch (_) {}
    if (mounted) setState(() {});
  }

  Future<void> go(int which) async {
    final pm = await patientMap();
    if (pm == null || !mounted) return;
    if (which == 0) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => OrthoPage(clinicId: widget.clinicId, patient: pm)));
    } else if (which == 1) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => TeethPage(clinicId: widget.clinicId, patient: pm)));
    } else {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: kSoft,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.85,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
              child: Row(children: [
                Expanded(child: mat.Text(L('الحسابات: ', 'Accounts: ') + txt(pm['full_name']), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: kInk))),
                IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close_rounded)),
              ]),
            ),
            Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [PatientCharges(clinicId: widget.clinicId, patientId: widget.patientId)])),
          ]),
        ),
      );
    }
    flags();
  }

  Widget item(IconData? i, String label, Color c, bool dot, int which) => Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => go(which),
          child: Column(children: [
            Stack(clipBehavior: Clip.none, children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(color: c.withAlpha(34), borderRadius: BorderRadius.circular(16)),
                child: i == null ? Padding(padding: const EdgeInsets.all(11), child: CustomPaint(painter: which == 1 ? ToothPainter(c) : BracesPainter(c))) : Icon(i, color: c, size: 26),
              ),
              if (dot) Positioned(top: 5, left: 5, child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: Color(0xFFDC2626), shape: BoxShape.circle))),
            ]),
            const SizedBox(height: 4),
            mat.Text(label, style: TextStyle(fontSize: 12, color: kMuted)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    // مش بنفترض دكتور قبل ما نعرف الدور: لحد ما الإجابة تيجي المربعين مخفيين.
    final staff = isStaff ?? gStaffRole ?? gStaffMode;
    final known = isStaff != null || gStaffRole != null;
    final showDoctorTiles = known ? !staff : false;
    return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Panel(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Row(children: [
            if (showDoctorTiles) item(null, L('تقويم الأسنان', 'Braces'), const Color(0xFF7C3AED), hasOrtho, 0),
            if (showDoctorTiles) item(null, L('الأسنان', 'Teeth'), kPrimary, hasTeeth, 1),
            item(Icons.account_balance_wallet_rounded, L('الحسابات', 'Accounts'), kCoral, hasDebt, 2),
          ]),
        ),
      );
  }
}

// Braces (orthodontics) icon: a row of teeth with brackets and a wire.
class BracesPainter extends CustomPainter {
  final Color color;
  BracesPainter(this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final tooth = Paint()..color = color.withAlpha(60);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.07
      ..strokeCap = StrokeCap.round;
    final n = 4;
    final gap = w * 0.05;
    final tw = (w - gap * (n - 1)) / n;
    for (int i = 0; i < n; i++) {
      final x = i * (tw + gap);
      final r = RRect.fromRectAndCorners(Rect.fromLTWH(x, h * 0.18, tw, h * 0.64), topLeft: Radius.circular(tw * 0.5), topRight: Radius.circular(tw * 0.5), bottomLeft: Radius.circular(tw * 0.8), bottomRight: Radius.circular(tw * 0.8));
      canvas.drawRRect(r, tooth);
      canvas.drawRRect(r, line..strokeWidth = w * 0.045);
    }
    line.strokeWidth = w * 0.07;
    canvas.drawLine(Offset(0, h * 0.5), Offset(w, h * 0.5), line);
    final br = Paint()..color = color;
    for (int i = 0; i < n; i++) {
      final cx = i * (tw + gap) + tw / 2;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(cx, h * 0.5), width: tw * 0.55, height: tw * 0.55), Radius.circular(tw * 0.12)), br);
    }
  }

  @override
  bool shouldRepaint(BracesPainter o) => o.color != color;
}

class ToothPainter extends CustomPainter {
  final Color color;
  ToothPainter(this.color);
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    Offset o(double x, double y) => Offset(x * w, y * h);
    final p = Path()..moveTo(.5 * w, .2 * h);
    p.cubicTo(.4 * w, .06 * h, .1 * w, .06 * h, .12 * w, .38 * h);
    p.cubicTo(.13 * w, .58 * h, .27 * w, .64 * h, .29 * w, .8 * h);
    p.cubicTo(.31 * w, .96 * h, .43 * w, .96 * h, .45 * w, .8 * h);
    p.cubicTo(.47 * w, .66 * h, .53 * w, .66 * h, .55 * w, .8 * h);
    p.cubicTo(.57 * w, .96 * h, .69 * w, .96 * h, .71 * w, .8 * h);
    p.cubicTo(.73 * w, .64 * h, .87 * w, .58 * h, .88 * w, .38 * h);
    p.cubicTo(.9 * w, .06 * h, .6 * w, .06 * h, .5 * w, .2 * h);
    p.close();
    canvas.drawPath(p, Paint()..color = color.withAlpha(60));
    canvas.drawPath(
        p,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.07
          ..strokeJoin = StrokeJoin.round);
    final sh = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.05
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromPoints(o(.22, .22), o(.42, .42)), 3.4, 1.4, false, sh);
  }

  @override
  bool shouldRepaint(ToothPainter o) => o.color != color;
}

// Patient side: open my own medical chart to fill or correct it.
class PatientIntakeTile extends StatefulWidget {
  final String clinicId;
  const PatientIntakeTile({super.key, required this.clinicId});
  @override
  State<PatientIntakeTile> createState() => _PatientIntakeTileState();
}

class _PatientIntakeTileState extends State<PatientIntakeTile> {
  bool? filled;
  bool unlinked = false; // الحساب مش مربوط بصف مريض في العيادة
  Map? row;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final me = await myPatientRow(widget.clinicId);
      if (me == null) {
        // حساب مش مربوط بملف في العيادة: بنقولها له صريحة بدل ما نعرض بيانات فاضية.
        if (mounted) {
          setState(() {
            unlinked = true;
            filled = false;
          });
        }
        return;
      }
      final r = await sb.from('patient_intake').select().eq('patient_id', me['id']).maybeSingle();
      if (mounted) setState(() { row = r; filled = r != null; });
    } catch (_) {
      if (mounted) setState(() => filled = true);
    }
  }

  Future<void> open(BuildContext context) async {
    try {
      final me = await myPatientRow(widget.clinicId);
      if (me == null) {
        if (context.mounted) toast(context, L('حسابك لسه مش مربوط بملف في العيادة، كلّم العيادة.', 'Your account is not linked to a clinic file yet. Please contact the clinic.'));
        return;
      }
      if (!context.mounted) return;
      final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => IntakeFormPage(clinicId: widget.clinicId, patientId: me['id'].toString(), existing: row)));
      if (ok == true && context.mounted) {
        toast(context, L('اتحفظت بياناتك الطبية ✅', 'Medical info saved ✅'));
        load();
      }
    } catch (_) {
      if (context.mounted) toast(context, L('مقدرتش أفتح بياناتك الطبية.', 'Could not open your medical info.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (filled == null) return const SizedBox.shrink();
    if (unlinked) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Panel(
          color: const Color(0xFFFEF2F2),
          child: Row(children: [
            const Icon(Icons.link_off_rounded, color: Color(0xFFDC2626)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                mat.Text(L('حسابك لسه مش مربوط بملف في العيادة', 'Your account is not linked to a clinic file yet'),
                    style: TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(height: 3),
                mat.Text(L('كلّم العيادة عشان يربطوا رقمك بملفك، وبعدها بياناتك ومواعيدك هتظهر هنا.', 'Ask the clinic to link your number to your file; your info and appointments will show here after that.'),
                    style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.45)),
              ]),
            ),
          ]),
        ),
      );
    }
    if (filled == false) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Panel(
          color: const Color(0xFFFFF7ED),
          onTap: () => open(context),
          child: Row(children: [
            const Icon(Icons.assignment_late_rounded, color: kAmber),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                mat.Text(L('كمّل بياناتك الطبية', 'Complete your medical info'), style: TextStyle(fontWeight: FontWeight.w800, color: kInk)),
                const SizedBox(height: 3),
                mat.Text(L('دقيقتين، وبتساعد الدكتور قبل الكشف.', 'Takes two minutes and helps the doctor before your visit.'), style: TextStyle(color: kMuted, fontSize: 12.5)),
              ]),
            ),
            const Icon(Icons.chevron_left_rounded, color: kAmber),
          ]),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Panel(
        onTap: () => open(context),
        child: Row(children: [
          const Icon(Icons.assignment_rounded, color: kPrimary),
          const SizedBox(width: 10),
          Expanded(child: mat.Text(L('بياناتي الطبية (املأها أو عدّلها)', 'My medical info (fill or edit)'), style: TextStyle(fontWeight: FontWeight.w700, color: kInk))),
          Icon(Icons.chevron_left_rounded, color: kMuted),
        ]),
      ),
    );
  }
}

// =================== بند ٦: منع تكرار المريض ===================
/// بيرجّع المريض الموجود لو نفس الرقم أو نفس الاسم مسجل قبل كده في نفس العيادة.
/* فحص التكرار على السيرفر بس، باستعلام واحد مفهرس على phone_norm.
   مفيش أي قراءة لكل مرضى العيادة (ده كان بيدي حساب مريض قايمة مرضى).
   ولو العمود phone_norm لسه مش موجود (قبل migration v43) الاستعلام بيفشل
   بهدوء وبيرجع null — الإضافة مابتقفش، والحماية بتبقى على الفهرس لما يتعمل. */
Future<Map?> findDuplicatePatient(String clinicId, {String name = '', String phone = ''}) async {
  final nm = name.trim();
  final ph = canonPhone(phone);
  if (ph.isNotEmpty) {
    try {
      final r = List<dynamic>.from(await sb.from('patients').select('id, full_name, phone').eq('clinic_id', clinicId).eq('phone_norm', ph).limit(1));
      if (r.isNotEmpty) return Map<String, dynamic>.from(r.first as Map);
    } catch (_) {
      // phone_norm مش موجود بعد: بنكمّل من غير فحص الرقم.
    }
  }
  if (nm.isNotEmpty) {
    final r = List<dynamic>.from(await sb.from('patients').select('id, full_name, phone').eq('clinic_id', clinicId).ilike('full_name', nm).limit(1));
    if (r.isNotEmpty) return Map<String, dynamic>.from(r.first as Map);
  }
  return null;
}

String duplicatePatientMsg(Map dup) =>
    'مريض مسجل بالفعل: ' + txt(dup['full_name']) + (txt(dup['phone']).isEmpty ? '' : ' — ' + txt(dup['phone']));

// =================== نتيجة حساب المريض بعد "مريض جديد" ===================
// شاشة واحدة بتعرض بيانات الدخول مرة واحدة (الموبايل + الباسورد) وبتنسخهم.
class LoginDetailsDialog extends StatelessWidget {
  final String name, phone, password;
  const LoginDetailsDialog({super.key, required this.name, required this.phone, required this.password});

  String get _all => name + '\n' + phone + '\n' + password;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Row(children: [
          const Icon(Icons.check_circle_rounded, color: Color(0xFF16A34A)),
          const SizedBox(width: 8),
          Expanded(child: mat.Text(L('تم', 'Done'), style: const TextStyle(fontWeight: FontWeight.w800))),
        ]),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kInk)),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(L('الموبايل: ', 'Phone: ') + phone, style: TextStyle(color: kInk, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              SelectableText(L('الباسورد: ', 'Password: ') + password, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: kInk)),
            ]),
          ),
          const SizedBox(height: 8),
          Text(L('الباسورد بيظهر مرة واحدة بس — انسخه أو اكتبه للمريض دلوقتي.', 'The password shows once only — copy it or give it to the patient now.'), style: TextStyle(color: kMuted, fontSize: 12, height: 1.4)),
        ]),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _all));
              if (context.mounted) toast(context, L('اتنسخت البيانات', 'Copied'));
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(L('نسخ البيانات', 'Copy')),
          ),
          FilledButton(onPressed: () => Navigator.pop(context), child: Text(L('تم', 'Done'))),
        ],
      );
}

class PatientLoginResult extends StatefulWidget {
  final String patientId, name, phone;
  final String clinicId;
  const PatientLoginResult({super.key, required this.patientId, required this.name, required this.phone, this.clinicId = ''});
  @override
  State<PatientLoginResult> createState() => _PatientLoginResultState();
}

class _PatientLoginResultState extends State<PatientLoginResult> {
  bool busy = true;
  String? pw, loginPhone, err;
  bool already = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => run('create'));
  }

  Future<void> run(String action) async {
    setState(() {
      busy = true;
      err = null;
    });
    try {
      final res = await sb.functions.invoke('create-patient-login', body: {'action': action, 'patient_id': widget.patientId});
      final d = res.data;
      if (d is Map && d['password'] != null) {
        if (!mounted) return;
        setState(() {
          pw = txt(d['password']);
          loginPhone = txt(d['phone']).isEmpty ? normPhone(widget.phone) : txt(d['phone']);
          already = d['already'] == true;
          busy = false;
        });
        return;
      }
      if (!mounted) return;
      setState(() {
        err = d is Map ? txt(d['error']) : 'unknown';
        busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        err = 'network';
        busy = false;
      });
    }
  }

  String get _msg {
    if (err == 'bad_phone') return L('رقم الموبايل مش صحيح، عدّله من ملف المريض وجرب تاني.', 'The phone is not valid. Fix it in the patient file and retry.');
    return L('معرفتش أجهّز الحساب دلوقتي. المريض اتضاف عادي، وتقدر تعمل حسابه من «المرضى والباسوردات».', "Couldn't set the login up now. The patient was added; you can create it from Patients & passwords.");
  }

  String get _shareText {
    final phone = loginPhone ?? widget.phone;
    return L('تدخل برقم موبايلك $phone\nالباسورد ${pw ?? ''}\nالتطبيق: ', 'Phone: $phone\nPassword: ${pw ?? ''}\nApp: ') + clinicJoinLink(widget.clinicId);
  }

  Widget _line(String label, String value, {bool mono = false, Color? color}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 92, child: Text(label, style: TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w700))),
          Expanded(
            child: SelectableText(value,
                style: TextStyle(fontWeight: mono ? FontWeight.w900 : FontWeight.w700, fontSize: mono ? 17 : 13.5, color: color ?? kInk)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Row(children: [
          const Icon(Icons.person_add_alt_1_rounded, color: kPrimary),
          const SizedBox(width: 8),
          Expanded(child: mat.Text(L('بيانات دخول المريض', 'Patient login details'), style: const TextStyle(fontWeight: FontWeight.w800))),
        ]),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.name, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kInk)),
            const SizedBox(height: 12),
            if (busy)
              Row(children: [
                const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                const SizedBox(width: 10),
                Expanded(child: Text(L('بنجهّز حساب المريض...', 'Creating the patient login...'), style: TextStyle(color: kMuted, fontSize: 12.5))),
              ])
            else if (pw != null) ...[
              if (already)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(color: const Color(0xFFF0FDF4), borderRadius: BorderRadius.circular(12)),
                  child: Text(L('المريض ده ليه حساب خلاص.', 'This patient already has a login.'),
                      style: const TextStyle(color: Color(0xFF16A34A), fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(14)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _line(L('الموبايل', 'Phone'), loginPhone ?? widget.phone, color: kPrimaryDark),
                  _line(L('الباسورد', 'Password'), pw ?? '', mono: true),
                ]),
              ),
              const SizedBox(height: 8),
              Text(L('لو المريض نسي الباسورد: القائمة ← المرضى والباسوردات ← باسورد جديد.',
                  'If the patient forgets the password: Menu -> Patients & passwords -> new password.'),
                  style: TextStyle(color: kMuted, fontSize: 12, height: 1.45)),
            ] else ...[
              Text(_msg, style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
              const SizedBox(height: 8),
              if (err == 'network')
                FilledButton.tonal(onPressed: () => run('create'), child: Text(L('إعادة المحاولة', 'Retry'))),
            ],
          ]),
        ),
        actions: [
          if (pw != null)
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: _shareText));
                if (context.mounted) toast(context, L('اتنسخت البيانات', 'Copied'));
              },
              icon: const Icon(Icons.copy_rounded, size: 18),
              label: Text(L('انسخ البيانات', 'Copy')),
            ),
          if (pw != null)
            TextButton.icon(
              onPressed: () => sendLoginWhatsApp(widget.clinicId, widget.name, loginPhone ?? widget.phone, pw ?? ''),
              icon: const Icon(Icons.chat_rounded, size: 18, color: Color(0xFF25D366)),
              label: Text(L('ابعتها واتساب', 'WhatsApp'), style: const TextStyle(color: Color(0xFF128C7E), fontWeight: FontWeight.w800)),
            ),
          FilledButton(onPressed: () => Navigator.pop(context), child: Text(L('تم', 'Done'))),
        ],
      );
}

// =================== patient logins (settings → المرضى) ===================
class PatientPasswordsPage extends StatefulWidget {
  final String clinicId;
  const PatientPasswordsPage({super.key, required this.clinicId});
  @override
  State<PatientPasswordsPage> createState() => _PatientPasswordsPageState();
}

class _PatientPasswordsPageState extends State<PatientPasswordsPage> {
  late Future<List<dynamic>> f;
  String q = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async => List<dynamic>.from(
      await sb.from('patients').select('id, full_name, phone, user_id').eq('clinic_id', widget.clinicId).order('full_name'));

  Future<void> run(String action, String patientId) async {
    setState(() => busy = true);
    try {
      final res = await sb.functions.invoke('create-patient-login', body: {'action': action, 'patient_id': patientId});
      final data = res.data;
      if (data is Map && data['error'] != null) {
        final e = txt(data['error']);
        final msg = e == 'has_account'
            ? L('المريض عنده حساب بالفعل', 'This patient already has an account')
            : (e == 'bad_phone' ? L('رقم الموبايل مش صحيح في ملف المريض', 'The patient phone is not valid') : L('حصل خطأ: ', 'Error: ') + e);
        if (mounted) toast(context, msg);
      } else if (data is Map) {
        if (mounted) {
          await showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: mat.Text(L('بيانات الدخول', 'Login details')),
              content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(txt(data['name']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 8),
                Text(L('الموبايل: ', 'Phone: ') + txt(data['phone'])),
                const SizedBox(height: 4),
                SelectableText(L('الباسورد: ', 'Password: ') + txt(data['password']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 10),
                Text(L('هيتعرض مرة واحدة بس. ابعته للمريض دلوقتي.', 'Shown once only. Send it to the patient now.'), style: TextStyle(color: kMuted, fontSize: 12)),
              ]),
              actions: [
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(
                        text: L('تدخل برقم موبايلك ', 'Phone: ') + txt(data['phone']) + L('\nالباسورد ', '\nPassword: ') + txt(data['password']) + L('\nالتطبيق: ', '\nApp: ') + clinicJoinLink(widget.clinicId)));
                    if (ctx.mounted) toast(ctx, L('اتنسخت البيانات', 'Copied'));
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: mat.Text(L('نسخ', 'Copy')),
                ),
                TextButton.icon(
                  onPressed: () => sendLoginWhatsApp(widget.clinicId, txt(data['name']), txt(data['phone']), txt(data['password'])),
                  icon: const Icon(Icons.chat_rounded, size: 18, color: Color(0xFF25D366)),
                  label: mat.Text(L('واتساب', 'WhatsApp'), style: const TextStyle(color: Color(0xFF128C7E), fontWeight: FontWeight.w800)),
                ),
                FilledButton(onPressed: () => Navigator.pop(ctx), child: mat.Text(L('تم', 'Done'))),
              ],
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    }
    if (mounted) {
      setState(() {
        busy = false;
        f = load();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, L('المرضى والباسوردات', 'Patients & passwords')),
        body: FutureBuilder<List<dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            final all = s.data!;
            final rows = q.isEmpty ? all : all.where((p) => txt(p['full_name']).contains(q) || txt(p['phone']).contains(q)).toList();
            return Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  decoration: deco(L('ابحث بالاسم أو الموبايل', 'Search name or phone'), Icons.search_rounded),
                  onChanged: (v) => setState(() => q = v.trim()),
                ),
              ),
              if (busy) const LinearProgressIndicator(minHeight: 2),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: rows.length,
                  itemBuilder: (c, i) {
                    final p = rows[i];
                    final has = txt(p['user_id']).isNotEmpty;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Panel(
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(txt(p['full_name']), style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 14.5)),
                              Text(txt(p['phone']), style: TextStyle(color: kMuted, fontSize: 12.5)),
                            ]),
                          ),
                          FilledButton.tonal(
                            onPressed: busy ? null : () => run(has ? 'reset_patient' : 'create', txt(p['id'])),
                            child: mat.Text(has ? L('باسورد جديد', 'New password') : L('إنشاء حساب', 'Create login'), style: const TextStyle(fontSize: 12)),
                          ),
                        ]),
                      ),
                    );
                  },
                ),
              ),
            ]);
          },
        ),
      );
}

// =================== Voltix dashboard (platform owner) ===================
class VoltixDashboard extends StatefulWidget {
  final Map clinic;
  const VoltixDashboard({super.key, required this.clinic});
  @override
  State<VoltixDashboard> createState() => _VoltixDashboardState();
}

class _VoltixDashboardState extends State<VoltixDashboard> {
  late Future<List<dynamic>> f;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<dynamic>> load() async {
    final clinics = List<dynamic>.from(await sb.from('clinics').select('id, name, phone, address'));
    List<dynamic> subs = [], pays = [], members = [], profs = [];
    try {
      subs = List<dynamic>.from(await sb.from('clinic_subscription').select('clinic_id, paid_until'));
    } catch (_) {}
    try {
      pays = List<dynamic>.from(await sb.from('subscription_payments').select().order('created_at', ascending: false).limit(200));
    } catch (_) {}
    try {
      members = List<dynamic>.from(await sb.from('clinic_members').select('clinic_id, user_id, role'));
    } catch (_) {}
    try {
      profs = List<dynamic>.from(await sb.from('profiles').select('id, full_name, phone'));
    } catch (_) {}
    return [clinics, subs, pays, members, profs];
  }

  void reload() => setState(() => f = load());

  Future<void> extend(String clinicId, int days) async {
    setState(() => busy = true);
    try {
      await sb.rpc('admin_set_subscription', params: {'p_clinic': clinicId, 'p_days': days, 'p_lock': false});
      if (mounted) toast(context, L('اتمدد $days يوم', 'Extended $days days'));
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    }
    if (mounted) {
      setState(() => busy = false);
      reload();
    }
  }

  Future<void> lock(String clinicId, bool lockIt) async {
    setState(() => busy = true);
    try {
      await sb.rpc('admin_set_subscription', params: {'p_clinic': clinicId, 'p_days': null, 'p_lock': lockIt});
      if (mounted) toast(context, lockIt ? L('اتقفلت', 'Locked') : L('اتفتحت', 'Unlocked'));
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    }
    if (mounted) {
      setState(() => busy = false);
      reload();
    }
  }

  Future<void> review(String paymentId, bool approve) async {
    setState(() => busy = true);
    try {
      if (approve) {
        await sb.rpc('approve_subscription_payment', params: {'p_payment': paymentId, 'p_days': 30});
      } else {
        await sb.rpc('reject_subscription_payment', params: {'p_payment': paymentId});
      }
      if (mounted) toast(context, approve ? L('اتقبل ✅', 'Approved ✅') : L('اترفض', 'Rejected'));
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    }
    if (mounted) {
      setState(() => busy = false);
      reload();
    }
  }

  Future<void> showProof(Map row) async {
    final path = txt(row['proof_url']);
    if (path.isEmpty) return;
    String url = '';
    try {
      url = await sb.storage.from('subscription-proofs').createSignedUrl(path, 3600);
    } catch (e) {
      if (mounted) toast(context, L('مقدرتش أفتح الصورة', "Couldn't open the photo"));
      return;
    }
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: InteractiveViewer(child: Image.network(url, fit: BoxFit.contain))),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              if (txt(row['status']) == 'pending') ...[
                Expanded(child: OutlinedButton(onPressed: () { Navigator.pop(ctx); review(txt(row['id']), false); }, child: mat.Text(L('رفض', 'Reject'), style: const TextStyle(color: Color(0xFFDC2626))))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(onPressed: () { Navigator.pop(ctx); review(txt(row['id']), true); }, child: mat.Text(L('تأكيد', 'Confirm')))),
              ] else
                Expanded(child: TextButton(onPressed: () => Navigator.pop(ctx), child: mat.Text(L('إغلاق', 'Close')))),
            ]),
          ),
        ]),
      ),
    );
  }

  Future<void> resetPassword(String userId, String name) async {
    setState(() => busy = true);
    try {
      final res = await sb.functions.invoke('create-patient-login', body: {'action': 'reset_any', 'user_id': userId});
      final data = res.data;
      if (data is Map && data['error'] != null) {
        if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + txt(data['error']));
      } else if (data is Map) {
        if (mounted) {
          await showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: mat.Text(L('باسورد جديد', 'New password')),
              content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                SelectableText(txt(data['password']), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                const SizedBox(height: 10),
                Text(L('هيتعرض مرة واحدة بس.', 'Shown once only.'), style: TextStyle(color: kMuted, fontSize: 12)),
              ]),
              actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: mat.Text(L('تم', 'Done')))],
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) toast(context, L('حصل خطأ: ', 'Error: ') + e.toString());
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'لوحة فولتكس'),
        body: FutureBuilder<List<dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            final clinics = s.data![0];
            final subs = s.data![1];
            final pays = s.data![2];
            final members = s.data![3];
            final profs = s.data![4];

            String nameOf(String uid) {
              for (final p in profs) {
                if (txt(p['id']) == uid) return txt(p['full_name']);
              }
              return '';
            }

            final subOf = <String, String>{};
            for (final x in subs) {
              subOf[txt(x['clinic_id'])] = txt(x['paid_until']);
            }
            final today = DateTime.now();
            int active = 0, expired = 0;
            double month = 0;
            for (final cl in clinics) {
              final d = DateTime.tryParse(subOf[txt(cl['id'])] ?? '');
              if (d == null || d.isBefore(today)) {
                expired++;
              } else {
                active++;
              }
            }
            for (final p in pays) {
              if (txt(p['status']) == 'approved') {
                final at = DateTime.tryParse(txt(p['created_at']));
                if (at != null && at.year == today.year && at.month == today.month) month += amt(p['amount']);
              }
            }

            Widget stat(String t, String v, IconData ic, Color col) => Expanded(
                  child: Panel(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(ic, color: col, size: 20),
                      const SizedBox(height: 8),
                      Text(v, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: kInk)),
                      Text(t, style: TextStyle(color: kMuted, fontSize: 11.5)),
                    ]),
                  ),
                );

            return ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 28), children: [
              if (busy) const Padding(padding: EdgeInsets.only(bottom: 8), child: LinearProgressIndicator(minHeight: 2)),
              Row(children: [
                stat('العيادات', '${clinics.length}', Icons.storefront_rounded, kPrimary),
                const SizedBox(width: 8),
                stat('اشتراك شغال', '$active', Icons.check_circle_outline_rounded, const Color(0xFF16A34A)),
                const SizedBox(width: 8),
                stat('منتهي', '$expired', Icons.error_outline_rounded, const Color(0xFFDC2626)),
              ]),
              const SizedBox(height: 8),
              Row(children: [stat('إيراد الشهر', money(month), Icons.account_balance_wallet_rounded, kAmber)]),
              const SectionTitle('العيادات'),
              for (final cl in clinics)
                Builder(builder: (_) {
                  final cid = txt(cl['id']);
                  final paid = subOf[cid] ?? '';
                  final d = DateTime.tryParse(paid);
                  final days = d == null ? -999 : d.difference(DateTime(today.year, today.month, today.day)).inDays;
                  final docs = members.where((m) => txt(m['clinic_id']) == cid && txt(m['role']) == 'doctor').toList();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Panel(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(txt(cl['name']), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk)),
                              Text(txt(cl['phone']), style: TextStyle(color: kMuted, fontSize: 12)),
                            ]),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: days >= 0 ? const Color(0xFF16A34A).withAlpha(28) : const Color(0xFFDC2626).withAlpha(28),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              days >= 0 ? L('باقي $days يوم', '$days days left') : L('منتهي', 'Expired'),
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: days >= 0 ? const Color(0xFF16A34A) : const Color(0xFFDC2626)),
                            ),
                          ),
                        ]),
                        if (paid.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(L('لحد ', 'Until ') + paid, style: TextStyle(color: kMuted, fontSize: 11.5))),
                        const SizedBox(height: 8),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          FilledButton.tonal(onPressed: busy ? null : () => extend(cid, 30), child: mat.Text(L('تمديد 30 يوم', '+30 days'), style: const TextStyle(fontSize: 11.5))),
                          OutlinedButton(onPressed: busy ? null : () => lock(cid, true), child: mat.Text(L('قفل', 'Lock'), style: const TextStyle(fontSize: 11.5, color: Color(0xFFDC2626)))),
                          OutlinedButton(onPressed: busy ? null : () => lock(cid, false), child: mat.Text(L('فتح', 'Unlock'), style: const TextStyle(fontSize: 11.5))),
                          for (final doc in docs)
                            OutlinedButton(
                              onPressed: busy ? null : () => resetPassword(txt(doc['user_id']), nameOf(txt(doc['user_id']))),
                              child: mat.Text(L('باسورد ', 'Password ') + nameOf(txt(doc['user_id'])), style: const TextStyle(fontSize: 11.5)),
                            ),
                        ]),
                      ]),
                    ),
                  );
                }),
              const SectionTitle('طلبات الاشتراك'),
              if (pays.isEmpty) const Empty(Icons.receipt_long_outlined, 'مفيش طلبات'),
              for (final p in pays)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    onTap: () => showProof(p as Map),
                    child: Row(children: [
                      Icon(Icons.receipt_long_rounded, color: txt(p['status']) == 'approved' ? const Color(0xFF16A34A) : (txt(p['status']) == 'rejected' ? const Color(0xFFDC2626) : kAmber)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(
                            (amt(p['amount']) > 0 ? money(amt(p['amount'])) : L('مبلغ غير محدد', 'No amount')) +
                                '  •  ' + (txt(p['method']) == 'instapay' ? L('إنستاباي', 'InstaPay') : L('فودافون كاش', 'Vodafone Cash')) +
                                '  •  ' + txt(p['created_at']).split('T').first,
                            style: TextStyle(fontWeight: FontWeight.w700, color: kInk, fontSize: 13),
                          ),
                          Text(
                            txt(p['status']) == 'approved' ? L('مقبول', 'Approved') : (txt(p['status']) == 'rejected' ? L('مرفوض', 'Rejected') : L('مستني المراجعة', 'Pending')),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: txt(p['status']) == 'approved' ? const Color(0xFF16A34A) : (txt(p['status']) == 'rejected' ? const Color(0xFFDC2626) : kAmber),
                            ),
                          ),
                        ]),
                      ),
                      Icon(Icons.chevron_left_rounded, color: kMuted),
                    ]),
                  ),
                ),
            ]);
          },
        ),
      );
}

// =================== سجل الأيام: إيه اللي اتعمل في كل يوم ===================
/* كل رقم هنا جاي من صفوف اليوم نفسه: الزيارة (visits.visit_date)، وأسنان الزيارة
   (visit_teeth اللي اتعملت في نفس اليوم)، والأدوية اللي اتكتبت (med_reminders.created_at).
   السن اللي جاي من زيارة قديمة مش بيتحسب على النهاردة، والدوا اللي مش مربوط بزيارة
   بيتكتب جنب المريض وبس — من غير اختراع ربط مش موجود. */
class DayAgg {
  final String key;
  final DateTime day;
  final Map<String, String> names;
  final List<Map> visits = [];
  final Map<String, List<Map>> teeth = {}; // visit_id -> صفوف الأسنان
  final List<Map> meds = [];
  final Set<String> patientIds = {};
  // 'patient|tooth' -> اللي اتعمل في السن ده من خطة علاجه في اليوم ده
  final Map<String, List<String>> doneByTooth = {};
  DayAgg(this.key, this.day, this.names);

  List<Map> get allTeeth => [for (final l in teeth.values) ...l];
  int get teethCount => allTeeth.length;
  // 'extraction' معناها "محتاج خلع" — مفيش علامة "اتعمل" في الجدول، فمش بنقول اتخلع.
  int get needsExtractionCount => allTeeth.where((t) => txt(t['status']) == 'extraction').length;
  int get medCount => meds.length;
  int get patientCount => patientIds.length;
  bool get isEmpty => visits.isEmpty && meds.isEmpty;

  String nameOf(String pid) {
    final n = names[pid] ?? '';
    return n.isEmpty ? 'مريض' : n;
  }
}

String _dayKeyOf(dynamic v) => DateFormat('yyyy-MM-dd', 'en').format(dt(v));

class DayLogPage extends StatefulWidget {
  final String clinicId;
  const DayLogPage({super.key, required this.clinicId});
  @override
  State<DayLogPage> createState() => _DayLogPageState();
}

class _DayLogPageState extends State<DayLogPage> {
  late Future<List<DayAgg>> f;
  @override
  void initState() {
    super.initState();
    // السكرتيرة: مبنبدأش أي استعلام سريري أصلاً — مش بنستنى الشاشة تتقفل.
    f = gStaffMode ? Future<List<DayAgg>>.value(const <DayAgg>[]) : load();
  }

  Future<List<DayAgg>> load() async {
    if (gStaffMode) return const <DayAgg>[]; // حزام تاني: حتى لو اتنادى من مكان تاني
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day - 45);
    final to = DateTime(now.year, now.month, now.day + 1);
    final s = from.toUtc().toIso8601String(), e = to.toUtc().toIso8601String();

    List<dynamic> vis = [];
    try {
      vis = List<dynamic>.from(await sb
          .from('visits')
          .select('id, patient_id, visit_date, diagnosis, complaint, patients(full_name)')
          .eq('clinic_id', widget.clinicId)
          .gte('visit_date', s)
          .lt('visit_date', e)
          .order('visit_date', ascending: false));
    } catch (_) {
      try {
        vis = List<dynamic>.from(await sb
            .from('visits')
            .select('id, patient_id, visit_date, diagnosis, complaint')
            .eq('clinic_id', widget.clinicId)
            .gte('visit_date', s)
            .lt('visit_date', e)
            .order('visit_date', ascending: false));
      } catch (_) {}
    }

    // أسنان الزيارة: بنقرا اللي اتعمل في المدى ده وبعدين نربطه بزيارات اليوم.
    List<dynamic> tt = [];
    try {
      tt = List<dynamic>.from(await sb
          .from('visit_teeth')
          .select('visit_id, patient_id, tooth, status, note, complaint, treated')
          .eq('clinic_id', widget.clinicId)
          .gte('created_at', s)
          .lt('created_at', e));
    } catch (_) {
      // عمود treated لسه مش موجود: بنقرا من غيره بدل ما اليوم يفضل فاضي.
      try {
        tt = List<dynamic>.from(await sb
            .from('visit_teeth')
            .select('visit_id, patient_id, tooth, status, note, complaint')
            .eq('clinic_id', widget.clinicId)
            .gte('created_at', s)
            .lt('created_at', e));
      } catch (_) {}
    }

    // اللي اتعمل في كل سن من خطته في المدى ده (plan_sessions.done_at).
    List<dynamic> sess = [];
    try {
      sess = List<dynamic>.from(await sb
          .from('plan_sessions')
          .select('title, patient_id, done_at, treatment_plans(tooth)')
          .eq('clinic_id', widget.clinicId)
          .eq('done', true)
          .gte('done_at', s)
          .lt('done_at', e));
    } catch (_) {}

    List<dynamic> meds = [];
    try {
      meds = List<dynamic>.from(await sb
          .from('med_reminders')
          .select('*')
          .eq('clinic_id', widget.clinicId)
          .gte('created_at', s)
          .lt('created_at', e));
    } catch (_) {}

    // الأسماء: من الـembed، ولو مش موجودة بنجيبها مرة واحدة.
    final names = <String, String>{};
    for (final v in vis) {
      final p = v['patients'];
      if (p is Map && txt(p['full_name']).isNotEmpty) names[txt(v['patient_id'])] = txt(p['full_name']);
    }
    final missing = <String>{};
    for (final v in vis) {
      final pid = txt(v['patient_id']);
      if (pid.isNotEmpty && !names.containsKey(pid)) missing.add(pid);
    }
    for (final m in meds) {
      final pid = txt(m['patient_id']);
      if (pid.isNotEmpty && !names.containsKey(pid)) missing.add(pid);
    }
    if (missing.isNotEmpty) {
      try {
        final ps = List<dynamic>.from(await sb.from('patients').select('id, full_name').inFilter('id', missing.toList()));
        for (final p in ps) {
          names[txt(p['id'])] = txt(p['full_name']);
        }
      } catch (_) {}
    }

    final byDay = <String, DayAgg>{};
    DayAgg agg(dynamic at) {
      final k = _dayKeyOf(at);
      final d = dt(at);
      return byDay.putIfAbsent(k, () => DayAgg(k, DateTime(d.year, d.month, d.day), names));
    }

    final visitDay = <String, String>{}; // visit_id -> day key
    for (final v in vis) {
      final a = agg(v['visit_date']);
      a.visits.add(Map<String, dynamic>.from(v as Map));
      final pid = txt(v['patient_id']);
      if (pid.isNotEmpty) a.patientIds.add(pid);
      visitDay[txt(v['id'])] = a.key;
    }
    for (final t in tt) {
      final vid = txt(t['visit_id']);
      final k = visitDay[vid];
      if (k == null) continue; // السن مش من زيارة في المدى ده — مش بنحسبه
      byDay[k]!.teeth.putIfAbsent(vid, () => <Map>[]).add(Map<String, dynamic>.from(t as Map));
    }
    for (final m in meds) {
      final at = m['created_at'];
      if (at == null) continue;
      final a = agg(at);
      a.meds.add(Map<String, dynamic>.from(m as Map));
    }
    for (final x in sess) {
      final at = x['done_at'];
      if (at == null) continue;
      final pl = x['treatment_plans'];
      final tooth = pl is Map ? txt(pl['tooth']) : '';
      final ttl = txt(x['title']);
      if (ttl.isEmpty) continue;
      // من غير سن: بنخزنه تحت مفتاح فاضي، وبيتعرض كسطر «من غير سن» في اليوم.
      final k = txt(x['patient_id']) + '|' + tooth;
      agg(at).doneByTooth.putIfAbsent(k, () => <String>[]).add(ttl);
    }

    final out = byDay.values.where((d) => !d.isEmpty).toList()
      ..sort((a, b) => b.day.compareTo(a.day));
    return out;
  }

  Widget _stat(IconData ic, Color col, String n, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(ic, size: 14, color: col),
        const SizedBox(width: 4),
        Text(n, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, color: col)),
        const SizedBox(width: 3),
        Text(label, style: TextStyle(fontSize: 11.5, color: kMuted)),
      ]);

  @override
  Widget build(BuildContext context) {
    // السجل فيه تشخيصات وملاحظات أسنان وروشتات: للدكتور بس.
    if (gStaffMode) return const StaffBlocked();
    return Scaffold(
        appBar: pageBar(context, 'سجل الأيام'),
        body: FutureBuilder<List<DayAgg>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            final days = s.data ?? const <DayAgg>[];
            if (days.isEmpty) {
              return const Empty(Icons.event_note_outlined, 'مفيش أيام فيها شغل في آخر ٤٥ يوم.');
            }
            return RefreshIndicator(
              onRefresh: () async => setState(() => f = load()),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 40), children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text('دوس على أي يوم تشوف عملت فيه إيه بالظبط: مين جه، اشتغلت على أنهي أسنان، أنهي سنين محتاجة خلع، وكتبت إيه دوا.',
                      style: TextStyle(fontSize: 12, color: kMuted, height: 1.5)),
                ),
                for (final d in days)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DayDetailPage(clinicId: widget.clinicId, day: d))),
                      child: Panel(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                              child: Text(fmtDay(d.day),
                                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5, color: kInk)),
                            ),
                            Icon(Icons.chevron_left_rounded, color: kMuted),
                          ]),
                          const SizedBox(height: 7),
                          Wrap(spacing: 12, runSpacing: 6, children: [
                            _stat(Icons.people_alt_rounded, kPrimaryDark, '${d.patientCount}', 'مريض'),
                            _stat(Icons.healing_rounded, const Color(0xFF8B5CF6), '${d.teethCount}', 'سن'),
                            _stat(Icons.content_cut_rounded, const Color(0xFFDC2626), '${d.needsExtractionCount}', 'محتاج خلع'),
                            _stat(Icons.medication_rounded, const Color(0xFF0F766E), '${d.medCount}', 'دوا'),
                          ]),
                        ]),
                      ),
                    ),
                  ),
              ]),
            );
          },
        ),
      );
  }
}

class DayDetailPage extends StatelessWidget {
  final String clinicId;
  final DayAgg day;
  const DayDetailPage({super.key, required this.clinicId, required this.day});

  String _statusName(String st) {
    final e = kToothStatus[st];
    return e == null ? st : L(e[0] as String, e[1] as String);
  }

  Widget _bigStat(IconData ic, Color col, int n, String label) => Expanded(
        child: Column(children: [
          Icon(ic, size: 18, color: col),
          const SizedBox(height: 3),
          Text('$n', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: col)),
          Text(label, style: TextStyle(fontSize: 10.5, color: kMuted)),
        ]),
      );

  Widget _toothChip(Map t) {
    final st = txt(t['status']);
    final cut = st == 'extraction';
    final note = txt(t['note']);
    // 'extraction' = محتاج خلع. مفيش في الجدول علامة إن الخلع اتعمل فعلاً.
    var label = 'سن ' + txt(t['tooth']) + ' · ' + (cut ? 'محتاج خلع' : (note.isEmpty ? _statusName(st) : note)) +
        (cut && note.isNotEmpty ? ' — ' + note : '');
    // خلصت / لسه: صفوف قديمة treated = null، ومالهاش حالة فمش بنقول عليها حاجة.
    final tr = t['treated'];
    if (tr == true) label += ' · خلصت ✓';
    if (tr == false) label += ' · لسه';
    // شغل اليوم على السن من خطة علاجه
    final did = day.doneByTooth[txt(t['patient_id']) + '|' + txt(t['tooth'])];
    if (did != null && did.isNotEmpty) label += ' · اتعمل: ' + did.join(' + ');
    return Container(
      margin: const EdgeInsets.only(bottom: 5, left: 5),
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      decoration: BoxDecoration(
        color: cut ? const Color(0xFFFDECEC) : const Color(0xFFF3F1FD),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: cut ? const Color(0xFFF5C2C2) : kPrimary.withAlpha(60)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(cut ? Icons.content_cut_rounded : Icons.healing_rounded, size: 12, color: cut ? const Color(0xFFDC2626) : kPrimaryDark),
        const SizedBox(width: 4),
        Flexible(
            child: Text(label,
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: cut ? const Color(0xFFB91C1C) : kInk))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (gStaffMode) return const StaffBlocked();
    // المرضى: اللي ليهم زيارة، واللي ليهم دوا بس.
    final pids = <String>{...day.patientIds};
    final order = <String>[
      for (final v in day.visits) txt(v['patient_id']),
      for (final m in day.meds) txt(m['patient_id']),
    ].where((x) => x.isNotEmpty).toList();
    final seen = <String>[];
    for (final p in order) {
      if (!seen.contains(p)) seen.add(p);
    }
    for (final p in pids) {
      if (!seen.contains(p)) seen.add(p);
    }
    return Scaffold(
      appBar: pageBar(context, fmtDay(day.day)),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ملخص اليوم', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: kInk)),
            const SizedBox(height: 10),
            Row(children: [
              _bigStat(Icons.people_alt_rounded, kPrimaryDark, day.patientCount, 'مريض'),
              _bigStat(Icons.healing_rounded, const Color(0xFF8B5CF6), day.teethCount, 'سن اشتغلت عليه'),
              _bigStat(Icons.content_cut_rounded, const Color(0xFFDC2626), day.needsExtractionCount, 'محتاج خلع'),
              _bigStat(Icons.medication_rounded, const Color(0xFF0F766E), day.medCount, 'دوا مكتوب'),
            ]),
            const SizedBox(height: 8),
            Text('«محتاج خلع» = السن حالته في الشارت إنه محتاج خلع — مش تأكيد إنه اتخلع النهاردة. عدد المرضى من زيارات اليوم بس.',
                style: TextStyle(fontSize: 10.5, color: kMuted, height: 1.45)),
          ]),
        ),
        const SizedBox(height: 12),
        if (seen.isEmpty) const Empty(Icons.event_busy_outlined, 'اليوم ده مفيهوش أي زيارة ولا دوا.'),
        for (final pid in seen)
          Builder(builder: (_) {
            final visits = [for (final v in day.visits) if (txt(v['patient_id']) == pid) v];
            final meds = [for (final m in day.meds) if (txt(m['patient_id']) == pid) m];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.person_rounded, size: 17, color: kPrimary),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(day.nameOf(pid),
                            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: kInk))),
                    if (visits.isEmpty)
                      Text('دوا بس', style: TextStyle(fontSize: 10.5, color: kMuted, fontWeight: FontWeight.w800)),
                  ]),
                  for (final v in visits) ...[
                    const SizedBox(height: 7),
                    Row(children: [
                      Icon(Icons.schedule_rounded, size: 13, color: kMuted),
                      const SizedBox(width: 4),
                      Text(fmtTime(v['visit_date']), style: TextStyle(fontSize: 11.5, color: kMuted)),
                      if (txt(v['diagnosis']).isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text('تشخيص الزيارة: ' + txt(v['diagnosis']),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, color: kInk, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ]),
                    Builder(builder: (_) {
                      final rows = day.teeth[txt(v['id'])] ?? const <Map>[];
                      if (rows.isEmpty) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 4, right: 2),
                          child: Text('الزيارة دي من غير أسنان متسجلة.', style: TextStyle(fontSize: 11, color: kMuted)),
                        );
                      }
                      final general = day.doneByTooth[pid + '|'] ?? const <String>[];
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Wrap(spacing: 0, runSpacing: 0, children: [
                          for (final t in rows) _toothChip(t),
                          // شغل اتاخد من خطة من غير سن (حالة عامة)
                          if (general.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(bottom: 5, left: 5),
                              padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: const Color(0xFFFDE68A)),
                              ),
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                const Icon(Icons.healing_rounded, size: 12, color: Color(0xFFB45309)),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text('من غير سن · اتعمل: ' + general.join(' + '),
                                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF92400E))),
                                ),
                              ]),
                            ),
                        ]),
                      );
                    }),
                  ],
                  if (meds.isNotEmpty) ...[
                    const SizedBox(height: 9),
                    Row(children: [
                      const Icon(Icons.medication_rounded, size: 14, color: Color(0xFF0F766E)),
                      const SizedBox(width: 5),
                      Text('الدوا اللي اتكتب', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: kInk)),
                    ]),
                    const SizedBox(height: 4),
                    for (final m in meds)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('• ', style: TextStyle(color: kMuted, fontSize: 12)),
                          Expanded(
                            child: Text(
                              txt(m['medicine']) +
                                  (txt(m['dose']).isEmpty ? '' : ' — ' + txt(m['dose'])) +
                                  (m['times'] is List && (m['times'] as List).isNotEmpty
                                      ? '  (' + (m['times'] as List).map((x) => hm(txt(x))).where((x) => x.isNotEmpty).join(' · ') + ')'
                                      : ''),
                              style: TextStyle(fontSize: 12, color: kInk, height: 1.45),
                            ),
                          ),
                        ]),
                      ),
                    // الربط بزيارة مش موجود في الجدول، فبنقول الحقيقة بدل ما نخترعها.
                    if (visits.isEmpty || meds.every((m) => txt(m['visit_id']).isEmpty))
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text('الدوا متسجل على المريض في اليوم ده — مش مربوط بزيارة معينة.',
                            style: TextStyle(fontSize: 10.5, color: kMuted, fontStyle: FontStyle.italic)),
                      ),
                  ],
                ]),
              ),
            );
          }),
      ]),
    );
  }
}


// =================== تحصيل النهاردة: نفس رقم اللوحة، بس بقايمته ===================
/* نفس قاعدة الإيراد بالحرف (زي collectIncome): الجزء المدفوع من الكشف + دفعات
   السكرتيرة + المدفوع من البنود. الكشف اللي عليه سعر ومفيش مدفوع مش تحصيل
   ومش بيظهر هنا، والدفعة اللي مربوطة بموعد بتشيل الكشف بتاعه عشان مايتحسبش مرتين. */
class TodayCollectionsPage extends StatefulWidget {
  final String clinicId;
  const TodayCollectionsPage({super.key, required this.clinicId});
  @override
  State<TodayCollectionsPage> createState() => _TodayCollectionsPageState();
}

class _TodayCollectionsPageState extends State<TodayCollectionsPage> {
  late Future<List<Map<String, dynamic>>> f;
  @override
  void initState() {
    super.initState();
    f = load();
  }

  Future<List<Map<String, dynamic>>> load() async {
    final n = DateTime.now();
    final s = DateTime(n.year, n.month, n.day);
    final e = DateTime(n.year, n.month, n.day + 1);
    final a = s.toUtc().toIso8601String(), b = e.toUtc().toIso8601String();
    List<dynamic> vis = [], pays = [], chg = [];
    try {
      vis = List<dynamic>.from(await sb
          .from('visits')
          .select('visit_date, appointment_id, fee, paid, paid_amount, patient_id')
          .eq('clinic_id', widget.clinicId)
          .gte('visit_date', a)
          .lt('visit_date', b));
    } catch (_) {}
    try {
      pays = List<dynamic>.from(await sb
          .from('payments')
          .select('created_at, amount, voided, method, appointment_id')
          .eq('clinic_id', widget.clinicId)
          .gte('created_at', a)
          .lt('created_at', b));
    } catch (_) {}
    try {
      chg = List<dynamic>.from(await sb
          .from('patient_charges')
          .select('created_at, title, amount, paid_amount, patient_id')
          .eq('clinic_id', widget.clinicId)
          .gte('created_at', a)
          .lt('created_at', b));
    } catch (_) {}

    // الأسماء: مرة واحدة لكل المرضى اللي في اليوم.
    final names = <String, String>{};
    final ids = <String>{};
    for (final v in vis) {
      final pid = txt(v['patient_id']);
      if (pid.isNotEmpty) ids.add(pid);
    }
    for (final c in chg) {
      final pid = txt(c['patient_id']);
      if (pid.isNotEmpty) ids.add(pid);
    }
    if (ids.isNotEmpty) {
      try {
        final ps = List<dynamic>.from(await sb.from('patients').select('id, full_name').inFilter('id', ids.toList()));
        for (final p in ps) {
          names[txt(p['id'])] = txt(p['full_name']);
        }
      } catch (_) {}
    }

    final payAppts = <String>{};
    for (final p in pays) {
      if (p['voided'] != true && p['appointment_id'] != null) payAppts.add(txt(p['appointment_id']));
    }
    final byAppt = <String, String>{}; // appointment_id -> اسم المريض
    for (final v in vis) {
      final ap = txt(v['appointment_id']);
      if (ap.isNotEmpty) byAppt[ap] = names[txt(v['patient_id'])] ?? '';
    }

    final rows = <Map<String, dynamic>>[];
    for (final v in vis) {
      final got = vPaid(v);
      if (got <= 0) continue;
      if (payAppts.contains(txt(v['appointment_id']))) continue; // اتحسب في الدفعة
      rows.add({
        'at': v['visit_date'],
        'name': names[txt(v['patient_id'])] ?? 'مريض',
        'what': L('كشف', 'Checkup'),
        'amount': got,
      });
    }
    for (final p in pays) {
      if (p['voided'] == true) continue;
      final amt0 = amt(p['amount']);
      if (amt0 <= 0) continue;
      final ap = txt(p['appointment_id']);
      rows.add({
        'at': p['created_at'],
        'name': (ap.isNotEmpty ? (byAppt[ap] ?? '') : '').isEmpty ? L('تحصيل', 'Payment') : byAppt[ap],
        'what': txt(p['method']).isEmpty ? L('دفعة', 'Payment') : txt(p['method']),
        'amount': amt0,
      });
    }
    for (final c in chg) {
      final got = amt(c['paid_amount']);
      if (got <= 0) continue;
      rows.add({
        'at': c['created_at'],
        'name': names[txt(c['patient_id'])] ?? 'مريض',
        'what': txt(c['title']).isEmpty ? L('بند', 'Item') : txt(c['title']),
        'amount': got,
      });
    }
    rows.sort((x, y) => txt(y['at']).compareTo(txt(x['at'])));
    return rows;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'تحصيل النهاردة'),
        body: FutureBuilder<List<Map<String, dynamic>>>(
          future: f,
          builder: (c, snap) {
            if (snap.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (snap.hasError) return Empty(Icons.error_outline, snap.error.toString());
            final rows = snap.data ?? const <Map<String, dynamic>>[];
            final total = rows.fold<double>(0, (a, r) => a + amt(r['amount']));
            return RefreshIndicator(
              onRefresh: () async => setState(() => f = load()),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 40), children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark], begin: Alignment.topRight, end: Alignment.bottomLeft)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    mat.Text(L('اللي اتحصّل النهاردة', 'Collected today'), style: const TextStyle(color: Color(0xCCFFFFFF))),
                    mat.Text(money(total), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    mat.Text(L('${rows.length} عملية — نفس رقم الكارت في اللوحة', '${rows.length} entries — the same figure as the dashboard card'),
                        style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12)),
                  ]),
                ),
                const SizedBox(height: 12),
                if (rows.isEmpty)
                  const Empty(Icons.savings_outlined, 'مفيش أي تحصيل النهاردة — الكشوف اللي مفيش عليها مدفوع مش بتتحسب.')
                else
                  for (final r in rows)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Panel(
                        child: Row(children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              mat.Text(txt(r['name']), style: TextStyle(fontWeight: FontWeight.w800, color: kInk, fontSize: 14)),
                              const SizedBox(height: 2),
                              mat.Text(fmtTime(r['at']) + '  •  ' + txt(r['what']), style: TextStyle(color: kMuted, fontSize: 12)),
                            ]),
                          ),
                          mat.Text(money(r['amount']), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Color(0xFF16A34A))),
                        ]),
                      ),
                    ),
              ]),
            );
          },
        ),
      );
}
