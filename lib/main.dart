import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Supabase > Project Settings > API: paste the Project URL and the "anon public" key.
// The anon key is meant to be public. NEVER paste the service_role key here.
const supabaseUrl = 'https://jlskqdygbzigqomwctwl.supabase.co';
const supabaseAnonKey = 'sb_publishable_Uop1Pwr-pUIrbIzDQEDI1g_fkgPvoVQ';

final sb = Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  runApp(const ClinicApp());
}

void toast(BuildContext c, String m) =>
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

String fmt(dynamic iso, [String p = 'EEE d MMM  h:mm a']) =>
    DateFormat(p, 'ar').format(DateTime.parse(iso.toString()).toLocal());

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
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: const AuthGate(),
      );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
        stream: sb.auth.onAuthStateChange,
        builder: (_, __) =>
            sb.auth.currentSession == null ? const AuthPage() : const RoleRouter();
      );
}

// ---------------- Sign in / sign up ----------------
class AuthPage extends StatefulWidget {
  const AuthPage({super.key});
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool signup = false, busy = false;
  final email = TextEditingController(),
      pass = TextEditingController(),
      name = TextEditingController(),
      phone = TextEditingController();

  Future<void> submit() async {
    if (email.text.trim().isEmpty || pass.text.length < 6) {
      toast(context, 'اكتب الإيميل وباسورد 6 حروف على الأقل');
      return;
    }
    if (signup && (name.text.trim().isEmpty || phone.text.trim().isEmpty)) {
      toast(context, 'الاسم ورقم الموبايل مطلوبين');
      return;
    }
    setState(() => busy = true);
    try {
      if (signup) {
        await sb.auth.signUp(
          email: email.text.trim(),
          password: pass.text,
          data: {'full_name': name.text.trim(), 'phone': phone.text.trim()},
        );
        // If "Confirm email" is ON in Supabase, there is no session yet.
        if (sb.auth.currentSession == null && mounted) {
          toast(context, 'اتبعتلك إيميل تأكيد، افتحه وبعدين سجل دخول');
        }
      } else {
        await sb.auth.signInWithPassword(email: email.text.trim(), password: pass.text);
      }
    } on AuthException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(children: [
                const Icon(Icons.local_hospital, size: 64, color: Colors.teal),
                const SizedBox(height: 8),
                Text(signup ? 'حساب جديد' : 'تسجيل الدخول',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                if (signup) ...[
                  TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'رقم الموبايل (01xxxxxxxxx)', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                ],
                TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'الإيميل', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(controller: pass, obscureText: true, decoration: const InputDecoration(labelText: 'الباسورد', border: OutlineInputBorder())),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(onPressed: busy ? null : submit, child: Text(signup ? 'إنشاء الحساب' : 'دخول')),
                ),
                TextButton(
                    onPressed: () => setState(() => signup = !signup),
                    child: Text(signup ? 'عندي حساب' : 'مريض جديد؟ سجل هنا')),
              ]),
            ),
          ),
        ),
      );
}

// ---------------- Decide doctor or patient ----------------
class RoleRouter extends StatelessWidget {
  const RoleRouter({super.key});

  Future<Map<String, dynamic>> load() async {
    final clinic = await sb.from('clinics').select().limit(1).maybeSingle();
    if (clinic == null) throw 'مفيش عيادة متسجلة. اعمل أول عيادة من SQL (آخر ملف الـ schema).';
    final me = sb.auth.currentUser!.id;
    final member = await sb.from('clinic_members').select()
        .eq('clinic_id', clinic['id']).eq('user_id', me).maybeSingle();
    final doc = await sb.from('clinic_members').select()
        .eq('clinic_id', clinic['id']).eq('role', 'doctor').limit(1).maybeSingle();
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
                appBar: AppBar(actions: [logoutBtn()]),
                body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('${s.error}'))));
          }
          final d = s.data!;
          if (d['member'] != null) return DoctorHome(clinic: d['clinic']);
          return PatientHome(clinic: d['clinic'], doctor: d['doctor']);
        },
      );
}

Widget logoutBtn() => IconButton(
    tooltip: 'خروج', icon: const Icon(Icons.logout), onPressed: () => sb.auth.signOut());

// ---------------- Patient ----------------
class PatientHome extends StatefulWidget {
  final Map clinic;
  final Map? doctor;
  const PatientHome({super.key, required this.clinic, required this.doctor});
  @override
  State<PatientHome> createState() => _PatientHomeState();
}

class _PatientHomeState extends State<PatientHome> {
  late Future<void> reg;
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
  Widget build(BuildContext context) => FutureBuilder<void>(
        future: reg,
        builder: (c, s) {
          if (s.connectionState != ConnectionState.done) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (s.hasError) return Scaffold(body: Center(child: Text('${s.error}')));
          return DefaultTabController(
            length: 3,
            child: Scaffold(
              appBar: AppBar(
                title: Text(widget.clinic['name'] ?? 'العيادة'),
                actions: [logoutBtn()],
                bottom: const TabBar(tabs: [
                  Tab(text: 'احجز'), Tab(text: 'مواعيدي'), Tab(text: 'زياراتي'),
                ]),
              ),
              body: TabBarView(children: [
                widget.doctor == null
                    ? const Center(child: Text('مفيش دكتور متسجل لسه'))
                    : BookTab(clinicId: widget.clinic['id'], doctorId: widget.doctor!['user_id']),
                const MyAppointments(),
                const VisitsList(),
              ]),
            ),
          );
        },
      );
}

class BookTab extends StatefulWidget {
  final String clinicId, doctorId;
  const BookTab({super.key, required this.clinicId, required this.doctorId});
  @override
  State<BookTab> createState() => _BookTabState();
}

class _BookTabState extends State<BookTab> {
  DateTime day = DateTime.now();
  final reason = TextEditingController();
  Future<List<dynamic>>? slots;

  @override
  void initState() {
    super.initState();
    load();
  }

  void load() => setState(() {
        slots = sb.rpc('available_slots', params: {
          'p_clinic': widget.clinicId,
          'p_doctor': widget.doctorId,
          'p_day': DateFormat('yyyy-MM-dd').format(day),
        }).then((v) => v as List<dynamic>);
      });

  Future<void> book(String start) async {
    try {
      await sb.rpc('book_appointment', params: {
        'p_clinic': widget.clinicId,
        'p_doctor': widget.doctorId,
        'p_start': start,
        'p_reason': reason.text.trim().isEmpty ? null : reason.text.trim(),
      });
      if (mounted) toast(context, 'تم الحجز ✅ شوفه في مواعيدي');
      load();
    } catch (e) {
      if (mounted) toast(context, 'الميعاد ده اتحجز، اختار غيره');
      load();
    }
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.calendar_month),
          label: Text(DateFormat('EEEE d MMMM', 'ar').format(day)),
          onPressed: () async {
            final d = await showDatePicker(
                context: context,
                initialDate: day,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 60)));
            if (d != null) {
              day = d;
              load();
            }
          },
        ),
        const SizedBox(height: 12),
        TextField(controller: reason, decoration: const InputDecoration(labelText: 'سبب الزيارة (اختياري)', border: OutlineInputBorder())),
        const SizedBox(height: 16),
        FutureBuilder<List<dynamic>>(
          future: slots,
          builder: (c, s) {
            if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
            if (s.hasError) return Text('${s.error}');
            final list = s.data!;
            if (list.isEmpty) return const Text('مفيش مواعيد فاضية في اليوم ده');
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final r in list)
                ActionChip(
                    label: Text(fmt(r['slot_start'], 'h:mm a')),
                    onPressed: () => book(r['slot_start'])),
            ]);
          },
        ),
      ]);
}

class MyAppointments extends StatefulWidget {
  const MyAppointments({super.key});
  @override
  State<MyAppointments> createState() => _MyAppointmentsState();
}

class _MyAppointmentsState extends State<MyAppointments> {
  Future<List<dynamic>> get() => sb.from('appointments').select()
      .order('starts_at', ascending: false);
  @override
  Widget build(BuildContext context) => FutureBuilder<List<dynamic>>(
        future: get(),
        builder: (c, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          if (s.data!.isEmpty) return const Center(child: Text('مفيش مواعيد'));
          return ListView(children: [
            for (final a in s.data!)
              ListTile(
                title: Text(fmt(a['starts_at'])),
                subtitle: Text(statusAr(a['status'])),
                trailing: (a['status'] == 'booked' && DateTime.parse(a['starts_at']).isAfter(DateTime.now()))
                    ? TextButton(
                        child: const Text('إلغاء'),
                        onPressed: () async {
                          await sb.rpc('cancel_my_appointment', params: {'p_appt': a['id']});
                          setState(() {});
                        })
                    : null,
              ),
          ]);
        },
      );
}

String statusAr(String s) =>
    {'booked': 'محجوز', 'completed': 'تمت', 'cancelled': 'ملغي', 'no_show': 'لم يحضر'}[s] ?? s;

// Visit history with prescriptions. Patient sees own (RLS); doctor passes patientId.
class VisitsList extends StatelessWidget {
  final String? patientId;
  const VisitsList({super.key, this.patientId});

  Future<List<dynamic>> get() {
    var q = sb.from('visits').select('*, prescription_items(*)');
    if (patientId != null) q = q.eq('patient_id', patientId!);
    return q.order('visit_date', ascending: false);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<dynamic>>(
        future: get(),
        builder: (c, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          if (s.data!.isEmpty) return const Center(child: Text('مفيش زيارات متسجلة'));
          return ListView(padding: const EdgeInsets.all(12), children: [
            for (final v in s.data!)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(fmt(v['visit_date']), style: const TextStyle(fontWeight: FontWeight.bold)),
                    if ((v['complaint'] ?? '').toString().isNotEmpty) Text('الشكوى: ${v['complaint']}'),
                    if ((v['diagnosis'] ?? '').toString().isNotEmpty) Text('التشخيص: ${v['diagnosis']}'),
                    if ((v['notes'] ?? '').toString().isNotEmpty) Text('ملاحظات: ${v['notes']}'),
                    if (v['follow_up_date'] != null) Text('المتابعة: ${v['follow_up_date']}'),
                    if ((v['prescription_items'] as List).isNotEmpty) ...[
                      const Divider(),
                      const Text('الروشتة', style: TextStyle(fontWeight: FontWeight.bold)),
                      for (final m in v['prescription_items'])
                        Text('• ${m['medicine']}  ${m['dose'] ?? ''}  ${m['frequency'] ?? ''}  ${m['duration'] ?? ''}'),
                    ],
                  ]),
                ),
              ),
          ]);
        },
      );
}

// ---------------- Doctor ----------------
class DoctorHome extends StatelessWidget {
  final Map clinic;
  const DoctorHome({super.key, required this.clinic});
  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: Text(clinic['name'] ?? 'العيادة'),
            actions: [logoutBtn()],
            bottom: const TabBar(tabs: [Tab(text: 'المواعيد'), Tab(text: 'المرضى')]),
          ),
          body: const TabBarView(children: [DoctorAppointments(), PatientsTab()]),
        ),
      );
}

class DoctorAppointments extends StatefulWidget {
  const DoctorAppointments({super.key});
  @override
  State<DoctorAppointments> createState() => _DoctorAppointmentsState();
}

class _DoctorAppointmentsState extends State<DoctorAppointments> {
  Future<List<dynamic>> get() {
    final from = DateTime.now().subtract(const Duration(hours: 12)).toUtc().toIso8601String();
    return sb.from('appointments').select('*, patients(id, full_name, phone)')
        .gte('starts_at', from).neq('status', 'cancelled').order('starts_at');
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<dynamic>>(
        future: get(),
        builder: (c, s) {
          if (!s.hasData) return const Center(child: CircularProgressIndicator());
          if (s.data!.isEmpty) return const Center(child: Text('مفيش مواعيد جاية'));
          return ListView(children: [
            for (final a in s.data!)
              ListTile(
                title: Text('${a['patients']['full_name']}  •  ${a['patients']['phone'] ?? ''}'),
                subtitle: Text('${fmt(a['starts_at'])}  ${statusAr(a['status'])}${a['reason'] != null ? '\n${a['reason']}' : ''}'),
                isThreeLine: a['reason'] != null,
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(
                      tooltip: 'كشف',
                      icon: const Icon(Icons.edit_note),
                      onPressed: () async {
                        await Navigator.push(context, MaterialPageRoute(
                            builder: (_) => AddVisit(patientId: a['patients']['id'], appointmentId: a['id'])));
                        setState(() {});
                      }),
                  if (a['status'] == 'booked')
                    IconButton(
                        tooltip: 'لم يحضر',
                        icon: const Icon(Icons.person_off),
                        onPressed: () async {
                          await sb.from('appointments').update({'status': 'no_show'}).eq('id', a['id']);
                          setState(() {});
                        }),
                ]),
              ),
          ]);
        },
      );
}

class PatientsTab extends StatefulWidget {
  const PatientsTab({super.key});
  @override
  State<PatientsTab> createState() => _PatientsTabState();
}

class _PatientsTabState extends State<PatientsTab> {
  String q = '';
  Future<List<dynamic>> get() {
    var b = sb.from('patients').select();
    if (q.isNotEmpty) b = b.or('full_name.ilike.%$q%,phone.ilike.%$q%');
    return b.order('full_name');
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث بالاسم أو الرقم', border: OutlineInputBorder()),
            onChanged: (v) => setState(() => q = v.trim()),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<dynamic>>(
            future: get(),
            builder: (c, s) {
              if (!s.hasData) return const Center(child: CircularProgressIndicator());
              return ListView(children: [
                for (final p in s.data!)
                  ListTile(
                    title: Text(p['full_name']),
                    subtitle: Text(p['phone'] ?? ''),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PatientDetail(p: p))),
                  ),
              ]);
            },
          ),
        ),
      ]);
}

class PatientDetail extends StatelessWidget {
  final Map p;
  const PatientDetail({super.key, required this.p});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(p['full_name'])),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: const Text('كشف جديد'),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddVisit(patientId: p['id']))),
        ),
        body: VisitsList(patientId: p['id']),
      );
}

class AddVisit extends StatefulWidget {
  final String patientId;
  final String? appointmentId;
  const AddVisit({super.key, required this.patientId, this.appointmentId});
  @override
  State<AddVisit> createState() => _AddVisitState();
}

class _Med {
  final medicine = TextEditingController(), dose = TextEditingController(),
      freq = TextEditingController(), duration = TextEditingController();
}

class _AddVisitState extends State<AddVisit> {
  final complaint = TextEditingController(), diagnosis = TextEditingController(),
      notes = TextEditingController(), priv = TextEditingController();
  DateTime? followUp;
  final meds = <_Med>[_Med()];
  bool busy = false;

  Future<void> save() async {
    setState(() => busy = true);
    try {
      final me = sb.auth.currentUser!.id;
      final clinic = await sb.from('clinics').select('id').limit(1).single();
      final v = await sb.from('visits').insert({
        'clinic_id': clinic['id'],
        'patient_id': widget.patientId,
        'doctor_id': me,
        'appointment_id': widget.appointmentId,
        'complaint': complaint.text.trim(),
        'diagnosis': diagnosis.text.trim(),
        'notes': notes.text.trim(),
        'follow_up_date': followUp == null ? null : DateFormat('yyyy-MM-dd').format(followUp!),
      }).select('id').single();
      if (priv.text.trim().isNotEmpty) {
        await sb.from('visit_private_notes').insert(
            {'visit_id': v['id'], 'clinic_id': clinic['id'], 'note': priv.text.trim()});
      }
      final items = [
        for (final m in meds)
          if (m.medicine.text.trim().isNotEmpty)
            {
              'visit_id': v['id'],
              'clinic_id': clinic['id'],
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
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) toast(context, 'حصل خطأ: $e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget f(TextEditingController c, String l, {int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(controller: c, maxLines: lines, decoration: InputDecoration(labelText: l, border: const OutlineInputBorder())),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('كشف جديد')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          f(complaint, 'الشكوى', lines: 2),
          f(diagnosis, 'التشخيص', lines: 2),
          f(notes, 'ملاحظات (المريض يشوفها)', lines: 2),
          f(priv, 'ملاحظات خاصة بيك (المريض مش بيشوفها)', lines: 2),
          OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text(followUp == null ? 'ميعاد المتابعة' : DateFormat('yyyy-MM-dd').format(followUp!)),
            onPressed: () async {
              final d = await showDatePicker(
                  context: context,
                  initialDate: DateTime.now().add(const Duration(days: 7)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 365)));
              if (d != null) setState(() => followUp = d);
            },
          ),
          const Divider(height: 32),
          const Text('الروشتة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          for (final m in meds)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Column(children: [
                  f(m.medicine, 'اسم الدواء'),
                  Row(children: [
                    Expanded(child: f(m.dose, 'الجرعة')), const SizedBox(width: 8),
                    Expanded(child: f(m.freq, 'التكرار')), const SizedBox(width: 8),
                    Expanded(child: f(m.duration, 'المدة')),
                  ]),
                ]),
              ),
            ),
          TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('دواء تاني'),
              onPressed: () => setState(() => meds.add(_Med()))),
          const SizedBox(height: 16),
          FilledButton(onPressed: busy ? null : save, child: const Text('حفظ')),
        ]),
      );
}
