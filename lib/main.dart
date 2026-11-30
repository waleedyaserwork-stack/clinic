import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/material.dart';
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

// ---------------- helpers ----------------
void toast(BuildContext c, String m) => ScaffoldMessenger.of(c)
    .showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

DateTime dt(dynamic v) => DateTime.parse(v.toString()).toLocal();
String fmtTime(dynamic v) => DateFormat('h:mm a', 'ar').format(dt(v));
String fmtDay(dynamic v) => DateFormat('EEEE d MMMM', 'ar').format(dt(v));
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
  return NumberFormat('#,##0.##', 'en').format(n) + ' ج';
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
  Widget build(BuildContext context) => MaterialApp(
        title: 'العيادة',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
          scaffoldBackgroundColor: kBg,
        ),
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          final inner = child ?? const SizedBox.shrink();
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
      );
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
    final r = BorderRadius.circular(16);
    return Material(
      color: color ?? Colors.white,
      shape: RoundedRectangleBorder(borderRadius: r, side: const BorderSide(color: kLine)),
      child: InkWell(onTap: onTap, borderRadius: r, child: Padding(padding: padding, child: child)),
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
      backgroundColor: kBg,
      foregroundColor: kInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      actions: [...extra, logoutButton(context)],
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: i,
        onDestinationSelected: (v) => setState(() => i = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'النهاردة'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month_rounded), label: 'المواعيد'),
          NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups_rounded), label: 'المرضى'),
          NavigationDestination(icon: Icon(Icons.update_outlined), selectedIcon: Icon(Icons.update_rounded), label: 'متابعات'),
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
    final start = DateTime(n.year, n.month, n.day);
    final end = DateTime(n.year, n.month, n.day + 1);
    final appts = await sb
        .from('appointments')
        .select('*, patients(id, full_name, phone)')
        .gte('starts_at', start.toUtc().toIso8601String())
        .lt('starts_at', end.toUtc().toIso8601String())
        .order('starts_at');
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
      'appts': List<dynamic>.from(appts),
      'patients': (pats as List).length,
      'monthVisits': (vis as List).length,
      'collected': collected,
      'unpaid': unpaid,
    };
  }

  void reload() => setState(() => f = load());

  Widget stat(String label, String value, IconData icon, Color color) => Expanded(
        child: Panel(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: color))),
            Text(label, style: const TextStyle(color: kMuted, fontSize: 12)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, 'أهلاً يا دكتور 👋', extra: [
          IconButton(tooltip: 'تحديث', icon: const Icon(Icons.refresh_rounded), onPressed: reload),
        ]),
        body: FutureBuilder<Map<String, dynamic>>(
          future: f,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
            final all = s.data!['appts'] as List<dynamic>;
            final live = all.where((a) => a['status'] != 'cancelled').toList();
            final waiting = live.where((a) => a['status'] == 'booked').length;
            final done = live.where((a) => a['status'] == 'completed').length;
            return RefreshIndicator(
              onRefresh: () async => reload(),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12, right: 4),
                  child: Text(DateFormat('EEEE d MMMM', 'ar').format(DateTime.now()), style: const TextStyle(color: kMuted, fontSize: 15)),
                ),
                Row(children: [
                  stat('حجوزات النهاردة', live.length.toString(), Icons.event_available_rounded, kPrimary),
                  const SizedBox(width: 8),
                  stat('مستني', waiting.toString(), Icons.hourglass_bottom_rounded, const Color(0xFF2563EB)),
                  const SizedBox(width: 8),
                  stat('تم', done.toString(), Icons.check_circle_rounded, const Color(0xFF16A34A)),
                  const SizedBox(width: 8),
                  stat('كل المرضى', s.data!['patients'].toString(), Icons.groups_rounded, kAmber),
                ]),
                const SectionTitle('الشهر ده'),
                Row(children: [
                  stat('زيارات', s.data!['monthVisits'].toString(), Icons.medical_services_outlined, kPrimary),
                  const SizedBox(width: 8),
                  stat('محصّل', money(s.data!['collected']), Icons.payments_rounded, const Color(0xFF16A34A)),
                  const SizedBox(width: 8),
                  stat('لم يُحصّل', money(s.data!['unpaid']), Icons.pending_actions_rounded, const Color(0xFFDC2626)),
                ]),
                const SectionTitle('مواعيد النهاردة'),
                if (live.isEmpty) const Empty(Icons.free_breakfast_outlined, 'مفيش حجوزات النهاردة'),
                for (final a in live)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ApptTile(
                      a: a,
                      showPatient: true,
                      actions: a['status'] == 'booked'
                          ? Wrap(spacing: 8, runSpacing: 8, children: [
                              FilledButton.icon(
                                icon: const Icon(Icons.edit_note_rounded),
                                label: const Text('ابدأ الكشف'),
                                onPressed: () async {
                                  await Navigator.push(context, MaterialPageRoute(builder: (_) => AddVisit(
                                        clinicId: widget.clinic['id'].toString(),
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
                            ])
                          : null,
                    ),
                  ),
              ]),
            );
          },
        ),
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
          backgroundColor: kBg,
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
          backgroundColor: kBg,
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
            PatientHome(clinic: widget.clinic, goBook: () => setState(() => i = 1)),
            widget.doctor == null
                ? const Empty(Icons.person_off_outlined, 'مفيش دكتور متسجل لسه')
                : BookPage(
                    clinicId: widget.clinic['id'].toString(),
                    doctorId: widget.doctor!['user_id'].toString(),
                    onBooked: () => setState(() => i = 2)),
            const MyAppointments(),
            const MyVisits(),
          ];
          return Scaffold(
            body: pages[i],
            bottomNavigationBar: NavigationBar(
              selectedIndex: i,
              onDestinationSelected: (v) => setState(() => i = v),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'الرئيسية'),
                NavigationDestination(icon: Icon(Icons.add_circle_outline), selectedIcon: Icon(Icons.add_circle_rounded), label: 'احجز'),
                NavigationDestination(icon: Icon(Icons.event_outlined), selectedIcon: Icon(Icons.event_rounded), label: 'مواعيدي'),
                NavigationDestination(icon: Icon(Icons.history_rounded), selectedIcon: Icon(Icons.history_rounded), label: 'سجلي'),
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
  const PatientHome({super.key, required this.clinic, required this.goBook});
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

  @override
  Widget build(BuildContext context) {
    final meta = sb.auth.currentUser?.userMetadata ?? {};
    final name = txt(meta['full_name']);
    return Scaffold(
      appBar: pageBar(context, 'أهلاً ' + (name.isEmpty ? '' : name.split(' ').first) + ' 👋'),
      body: FutureBuilder<Map<String, dynamic>>(
        future: f,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
          if (s.hasError) return Empty(Icons.error_outline, s.error.toString());
          final next = s.data!['next'] as List<dynamic>;
          final last = s.data!['last'] as List<dynamic>;
          return RefreshIndicator(
            onRefresh: () async => setState(() => f = load()),
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [kPrimary, kPrimaryDark]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const LogoMark(size: 48),
                    const SizedBox(width: 12),
                    Expanded(child: Text(txt(widget.clinic['name']), style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900))),
                  ]),
                  const SizedBox(height: 6),
                  if (txt(widget.clinic['address']).isNotEmpty)
                    Row(children: [
                      const Icon(Icons.place_outlined, color: Colors.white70, size: 18),
                      const SizedBox(width: 6),
                      Expanded(child: Text(txt(widget.clinic['address']), style: const TextStyle(color: Colors.white70))),
                    ]),
                  if (txt(widget.clinic['phone']).isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(children: [
                        const Icon(Icons.phone_outlined, color: Colors.white70, size: 18),
                        const SizedBox(width: 6),
                        Text(txt(widget.clinic['phone']), style: const TextStyle(color: Colors.white70)),
                      ]),
                    ),
                  const SizedBox(height: 14),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: kCoral, foregroundColor: Colors.white),
                      onPressed: widget.goBook,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('احجز ميعاد', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
                      onPressed: txt(widget.clinic['phone']).isEmpty ? null : () => callPhone(txt(widget.clinic['phone'])),
                      icon: const Icon(Icons.call_rounded),
                      label: const Text('اتصال'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
                      onPressed: txt(widget.clinic['address']).isEmpty ? null : () => openMap(txt(widget.clinic['address'])),
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('الموقع'),
                    ),
                  ]),
                ]),
              ),
              const SectionTitle('ميعادك الجاي'),
              if (next.isEmpty)
                const Panel(child: Text('مفيش ميعاد محجوز. اضغط احجز ميعاد.', style: TextStyle(color: kMuted)))
              else
                ApptTile(
                  a: next.first,
                  actions: apptActions(context, next.first, () => setState(() => f = load())),
                ),
              const SectionTitle('آخر زيارة'),
              if (last.isEmpty) const Panel(child: Text('لسه مفيش زيارات متسجلة.', style: TextStyle(color: kMuted))) else VisitCard(v: last.first, patientName: name),
            ]),
          );
        },
      ),
    );
  }
}

class BookPage extends StatefulWidget {
  final String clinicId, doctorId;
  final VoidCallback onBooked;
  final String? rescheduleId;
  final bool asDoctor;
  const BookPage({super.key, required this.clinicId, required this.doctorId, required this.onBooked, this.rescheduleId, this.asDoctor = false});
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
            Text(DateFormat('EEE', 'ar').format(d), style: TextStyle(color: sel ? Colors.white : kMuted, fontSize: 13)),
            const SizedBox(height: 2),
            Text(DateFormat('d', 'ar').format(d), style: TextStyle(color: sel ? Colors.white : kInk, fontSize: 20, fontWeight: FontWeight.w900)),
            Text(DateFormat('MMM', 'ar').format(d), style: TextStyle(color: sel ? Colors.white70 : kMuted, fontSize: 12)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: pageBar(context, widget.rescheduleId != null ? 'تغيير الميعاد' : 'احجز ميعاد'),
        body: loadingDays
            ? const Center(child: CircularProgressIndicator())
            : days.isEmpty
                ? const Empty(Icons.event_busy_outlined, 'مفيش مواعيد متاحة حاليا')
                : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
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
                  ]),
      );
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
