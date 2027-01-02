// ============================================================================
// لينك العيادة (كود العيادة في اللينك) + كارت الـQR + تسجيل المريض من اللينك.
// ملف مستقل عشان تعديلات main.dart تفضل صغيرة.
// ============================================================================
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as mat;
import 'package:flutter/services.dart';
import 'package:qr/qr.dart';

import 'main.dart';
import 'platform/web_bridge.dart';

// =================== لينك العيادة (كود العيادة في اللينك) ===================
const kClinicLinkKey = 'clinic_link_v1';

/* كود العيادة اللي جاي في اللينك (?clinic=...). بيتحفظ على الجهاز، فالمريض
   بيفضل على نفس العيادة بعد أول فتح، ومن غير ما يبحث أو يختار من قايمة. */
String gLinkClinic = '';

void initClinicLink() {
  try {
    final q = (Uri.base.queryParameters['clinic'] ?? '').trim();
    if (q.isNotEmpty) {
      gLinkClinic = q;
      lsSet(kClinicLinkKey, q);
      return;
    }
    gLinkClinic = (lsGet(kClinicLinkKey) ?? '').trim();
  } catch (_) {
    gLinkClinic = '';
  }
}

/* المريض بيدخل العيادة اللي في اللينك: ملفه بيتعمل لو مش موجود (register_as_patient)،
   ولو الرقم عنده ملف بالفعل بنربط الحساب بالملف ده (link_me_as_patient).
   الاتنين دوال موجودة على السيرفر — مفيش أي كتابة مباشرة من التطبيق. */
Future<void> joinClinicFromLink(String clinicId, String name, String phone) async {
  try {
    await sb.rpc('register_as_patient', params: {
      'p_clinic': clinicId,
      'p_name': name,
      'p_phone': phone,
    });
  } catch (e) {
    if (isDupErr(e)) {
      // فيه ملف بنفس الرقم: بنربط بيه بدل ما نعمل واحد جديد.
      await sb.rpc('link_me_as_patient');
      return;
    }
    rethrow;
  }
}

/// لينك المريض للعيادة دي: بيفتح التطبيق وهو عارف العيادة.
String clinicJoinLink(String clinicId) {
  final id = clinicId.trim();
  if (id.isEmpty) return kAppLink;
  return kAppLink + '?clinic=' + Uri.encodeQueryComponent(id);
}
// =================== لينك العيادة + كارت QR للمريض ===================
List<List<bool>> qrMatrixOf(String data) {
  final code = QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M);
  final img = QrImage(code);
  final n = img.moduleCount;
  final out = <List<bool>>[];
  for (var r = 0; r < n; r++) {
    final row = <bool>[];
    for (var c = 0; c < n; c++) {
      row.add(img.isDark(r, c));
    }
    out.add(row);
  }
  return out;
}

class QrCodeView extends StatelessWidget {
  final String data;
  final double size;
  const QrCodeView({super.key, required this.data, this.size = 210});
  @override
  Widget build(BuildContext context) {
    final m = qrMatrixOf(data);
    return Container(
      width: size,
      height: size,
      color: Colors.white,
      child: CustomPaint(painter: _QrPainter(m)),
    );
  }
}

class _QrPainter extends CustomPainter {
  final List<List<bool>> m;
  _QrPainter(this.m);
  @override
  void paint(Canvas canvas, Size size) {
    if (m.isEmpty) return;
    const quiet = 2; // هامش أبيض حوالين الكود
    final n = m.length;
    final cell = size.width / (n + quiet * 2);
    final p = Paint()..color = const Color(0xFF0F172A);
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (m[r][c]) {
          canvas.drawRect(Rect.fromLTWH((c + quiet) * cell, (r + quiet) * cell, cell + 0.3, cell + 0.3), p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter o) => o.m != m;
}

/// نفس الكود كـSVG (عشان الطباعة تطلع حادّة ومظبوطة).
String qrSvg(String data, {double size = 300}) {
  final m = qrMatrixOf(data);
  const quiet = 2;
  final n = m.length;
  final cell = size / (n + quiet * 2);
  final b = StringBuffer('<svg xmlns="http://www.w3.org/2000/svg" width="' +
      size.toString() +
      '" height="' +
      size.toString() +
      '" viewBox="0 0 ' +
      size.toString() +
      ' ' +
      size.toString() +
      '" shape-rendering="crispEdges"><rect width="' +
      size.toString() +
      '" height="' +
      size.toString() +
      '" fill="#ffffff"/>');
  for (var r = 0; r < n; r++) {
    for (var c = 0; c < n; c++) {
      if (m[r][c]) {
        final x = ((c + quiet) * cell).toStringAsFixed(2);
        final y = ((r + quiet) * cell).toStringAsFixed(2);
        final w = cell.toStringAsFixed(2);
        b.write('<rect x="' + x + '" y="' + y + '" width="' + w + '" height="' + w + '" fill="#0F172A"/>');
      }
    }
  }
  b.write('</svg>');
  return b.toString();
}

void printClinicCard(Map clinic) {
  final cid = txt(clinic['id']);
  final name = txt(clinic['name']).isNotEmpty ? txt(clinic['name']) : gClinicName;
  final link = clinicJoinLink(cid);
  final logo = gClinicLogo;
  final html = '<html dir="rtl" lang="ar"><head><meta charset="utf-8"><title>' +
      esc(name) +
      '</title><style>@page{size:A6;margin:8mm}body{font-family:Tahoma,Arial,sans-serif;margin:0;color:#0F172A}'
          '.card{width:104mm;height:72mm;border:2.5px solid #6C5CE7;border-radius:6mm;padding:6mm;box-sizing:border-box;display:flex;gap:5mm;align-items:center}'
          '.qr{flex:0 0 46mm;line-height:0}.txt{flex:1}h1{font-size:15pt;margin:0 0 2mm;line-height:1.35}'
          '.sub{font-size:11pt;color:#555;margin:0}.logo{height:13mm;margin-bottom:2mm}</style></head><body>'
          '<div class="card"><div class="qr">' +
      qrSvg(link, size: 300) +
      '</div><div class="txt">' +
      (logo.isEmpty ? '' : '<img class="logo" src="' + esc(logo) + '">') +
      '<h1>' +
      esc(name) +
      '</h1><p class="sub">امسح الكود واحجز مع الدكتور</p></div></div></body></html>';
  runJs("var w=window.open('','_blank'); if(w){w.document.write(" +
      jsonEncode(html) +
      "); w.document.close(); w.focus(); setTimeout(function(){w.print();},600);}");
}

class ClinicLinkPage extends StatelessWidget {
  final Map clinic;
  const ClinicLinkPage({super.key, required this.clinic});

  @override
  Widget build(BuildContext context) {
    final cid = txt(clinic['id']);
    final name = txt(clinic['name']).isNotEmpty ? txt(clinic['name']) : gClinicName;
    final link = clinicJoinLink(cid);
    return Scaffold(
      appBar: pageBar(context, L('لينك العيادة', 'Clinic link')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 28), children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            mat.Text(L('لينك المريض', 'Patient link'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk)),
            const SizedBox(height: 6),
            mat.Text(L('ده اللينك اللي بيوصل المريض لعيادتك على طول، من غير بحث ولا اختيار من قايمة.', 'This link takes the patient straight to your clinic, with no search and no list.'),
                style: TextStyle(color: kMuted, fontSize: 12.5, height: 1.5)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: kPrimary.withAlpha(14), borderRadius: BorderRadius.circular(12)),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: SelectableText(link, style: TextStyle(color: kInk, fontSize: 12.5, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: link));
                    if (context.mounted) toast(context, L('اللينك اتنسخ ✅', 'Link copied ✅'));
                  },
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  label: mat.Text(L('انسخ اللينك', 'Copy link')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => openUrl('https://wa.me/?text=' + Uri.encodeComponent(L('احجز مع ', 'Book with ') + name + ':\n' + link)),
                  icon: const Icon(Icons.chat_rounded, size: 18),
                  label: mat.Text(L('ابعته واتساب', 'Send on WhatsApp')),
                ),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        Panel(
          child: Column(children: [
            mat.Text(L('الكارت', 'The card'), style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: kInk)),
            const SizedBox(height: 4),
            mat.Text(L('زي ما هيطلع في الطباعة بالظبط.', 'Exactly what gets printed.'), style: TextStyle(color: kMuted, fontSize: 12)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: kPrimary, width: 2)),
              child: Column(children: [
                Row(children: [
                  ClinicLogo(size: 46),
                  const SizedBox(width: 10),
                  Expanded(
                    child: mat.Text(name, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: kInk), maxLines: 2),
                  ),
                ]),
                const SizedBox(height: 10),
                QrCodeView(data: link, size: 190),
                const SizedBox(height: 8),
                mat.Text(L('امسح الكود واحجز مع الدكتور', 'Scan the code and book with the doctor'),
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: kInk), textAlign: TextAlign.center),
              ]),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => printClinicCard(clinic),
                icon: const Icon(Icons.print_rounded, size: 18),
                label: mat.Text(L('اطبع الكارت', 'Print the card')),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}



// =================== الميكروفون: كلام بيتحول نص في نفس الخانة ===================
/* بيستخدم Web Speech API (شغال في كروم وأندرويد كروم على HTTPS).
   مفيش أي قراءة راجعة من JS مباشرة في التطبيق، فبنكتب النص في localStorage
   وبنقراه كل نص ثانية — نفس طريقة التخزين اللي التطبيق بيستخدمها أصلاً. */
const _micKey = 'mic_text_v1';

const _micStartJs = r"""
(function(){
  try{
    var SR = window.SpeechRecognition || window.webkitSpeechRecognition;
    if(!SR){ localStorage.setItem('mic_text_v1','__nosupport__'); return; }
    if(window.__mic){ try{ window.__mic.onresult=null; window.__mic.stop(); }catch(e){} }
    var r = new SR();
    r.lang = 'ar-EG';
    r.continuous = true;
    r.interimResults = true;
    r.onresult = function(e){
      var out = '';
      for (var i = 0; i < e.results.length; i++) { out += e.results[i][0].transcript + ' '; }
      localStorage.setItem('mic_text_v1', out.replace(/\s+/g,' ').trim());
    };
    r.onerror = function(e){ localStorage.setItem('mic_text_v1', '__error__' + (e.error || '')); };
    window.__mic = r;
    r.start();
  }catch(e){ localStorage.setItem('mic_text_v1','__error__' + e); }
})()
""";

const _micStopJs = "try{ if(window.__mic){ window.__mic.onresult=null; window.__mic.stop(); window.__mic=null; } }catch(e){}";

class MicButton extends StatefulWidget {
  final TextEditingController controller;
  const MicButton({super.key, required this.controller});
  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton> {
  bool rec = false;
  Timer? _poll;
  String _base = '';

  @override
  void dispose() {
    _poll?.cancel();
    if (rec) runJs(_micStopJs);
    super.dispose();
  }

  void _start() {
    _base = widget.controller.text.trim();
    lsSet(_micKey, '');
    runJs(_micStartJs);
    setState(() => rec = true);
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(milliseconds: 700), (_) => _tick());
  }

  void _stop() {
    runJs(_micStopJs);
    _poll?.cancel();
    if (mounted) setState(() => rec = false);
  }

  void _tick() {
    final raw = (lsGet(_micKey) ?? '').trim();
    if (raw.isEmpty) return;
    if (raw == '__nosupport__') {
      _stop();
      toast(context, L('الكتابة بالصوت مش شغالة على المتصفح ده — استخدم كروم.', 'Voice typing is not supported in this browser — use Chrome.'));
      return;
    }
    if (raw.startsWith('__error__')) {
      _stop();
      toast(context, L('المايك مش متاح — اتأكد إنك سامح للتطبيق يستخدمه.', 'The mic is not available — allow the app to use it.'));
      return;
    }
    final full = (_base.isEmpty ? '' : _base + ' ') + raw;
    if (widget.controller.text != full) {
      widget.controller.text = full;
      widget.controller.selection = TextSelection.collapsed(offset: full.length);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: L('اتكلم واكتب بالصوت', 'Dictate'),
        onPressed: rec ? _stop : _start,
        icon: Icon(rec ? Icons.stop_circle_rounded : Icons.mic_rounded, color: rec ? const Color(0xFFDC2626) : kPrimary),
      );
}
