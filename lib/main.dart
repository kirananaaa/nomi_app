import 'dart:async';
import 'dart:convert';
import 'dart:math' as m;
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

const ink = Color(0xFF1F1B3A), padi = Color(0xFFFFD84D), sawah = Color(0xFF3DB26E), langit = Color(0xFFBFE9F5);
const merah = Color(0xFFE63946), krem = Color(0xFFFFF6D6), soga = Color(0xFF7A4A2B);
const minConf = 0.60; // di bawah ini Nomi bilang "belum yakin"
const urut = [1000, 2000, 5000, 10000, 20000, 50000, 100000];
const sisi = [0, 3, 4, 5, 6, 7, 8]; // tiap nominal punya BENTUK sendiri, jadi tidak bergantung warna (ramah buta warna)

late List<CameraDescription> cams;
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  cams = await availableCameras();
  runApp(MaterialApp(debugShowCheckedModeBanner: false, title: 'Nomi', home: const Welcome()));
}

TextStyle f(double s, {Color c = ink, FontWeight w = FontWeight.w700}) =>
    GoogleFonts.baloo2(fontSize: s, color: c, fontWeight: w, height: 1.1);

const _s = ['', 'satu', 'dua', 'tiga', 'empat', 'lima', 'enam', 'tujuh', 'delapan', 'sembilan'];
const _t = ['sepuluh', 'sebelas', 'dua belas', 'tiga belas', 'empat belas', 'lima belas', 'enam belas', 'tujuh belas', 'delapan belas', 'sembilan belas'];
String _bil(int n) {
  final r = <String>[], h = n ~/ 100, p = n % 100;
  if (h == 1) { r.add('seratus'); } else if (h > 1) { r.add('${_s[h]} ratus'); }
  if (p >= 10 && p < 20) { r.add(_t[p - 10]); }
  else { if (p >= 20) r.add('${_s[p ~/ 10]} puluh'); if (p % 10 > 0) r.add(_s[p % 10]); }
  return r.join(' ');
}
String ribu(int v) { final k = v ~/ 1000; return k == 1 ? 'seribu' : '${_bil(k)} ribu'; }
String rp(num v) { final s = v.round().toString(); return 'Rp ${s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.')}'; }

class Det {
  final String label; final double conf; final List<double> box;
  Det(this.label, this.conf, this.box);
  factory Det.fromJson(Map j) => Det(j['label'], (j['conf'] as num).toDouble(), (j['box'] as List).map((e) => (e as num).toDouble()).toList());
}

// ================= LATAR ALAM: sawah berundak, gunung, kelapa, matahari & awan bergerak =================
class Alam extends CustomPainter {
  final Animation<double> t; Alam(this.t) : super(repaint: t);
  @override void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, a = t.value * 2 * m.pi;
    c.drawRect(Offset.zero & s, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [langit, krem]).createShader(Offset.zero & s));
    final sun = Offset(w * .78, h * .2);
    for (var i = 0; i < 12; i++) {
      final g = a + i * m.pi / 6, d = Offset(m.cos(g), m.sin(g));
      c.drawLine(sun + d * h * .1, sun + d * h * .15, Paint()..color = padi..strokeWidth = 4..strokeCap = StrokeCap.round);
    }
    c.drawCircle(sun, h * .085, Paint()..color = padi);
    for (var i = 0; i < 3; i++) {
      final x = (t.value * w * 1.3 + i * w * .45) % (w * 1.3) - w * .15, y = h * (.1 + .09 * i), r = h * .04;
      final p = Paint()..color = Colors.white;
      c.drawCircle(Offset(x, y), r, p); c.drawCircle(Offset(x + r, y - r * .5), r * 1.2, p); c.drawCircle(Offset(x + r * 2, y), r, p);
    }
    void gunung(double base, double tinggi, Color col, double geser) {
      final p = Path()..moveTo(0, h)..lineTo(0, base);
      for (var i = 0; i < 3; i++) { p.lineTo(w * (geser + i * .5 + .25), base - tinggi * (i.isEven ? 1 : .7)); p.lineTo(w * (geser + i * .5 + .5), base); }
      c.drawPath(p..lineTo(w, h)..close(), Paint()..color = col);
    }
    gunung(h * .66, h * .34, const Color(0xFF8FA8D8), -.15);
    gunung(h * .7, h * .24, const Color(0xFF4C8C6B), .05);
    for (var i = 0; i < 4; i++) { // sawah berundak
      final y = h * (.7 + i * .09), p = Path()..moveTo(0, h)..lineTo(0, y);
      p.quadraticBezierTo(w * .3, y - h * .05, w * .6, y); p.quadraticBezierTo(w * .85, y + h * .04, w, y - h * .02);
      c.drawPath(p..lineTo(w, h)..close(), Paint()..color = Color.lerp(sawah, const Color(0xFF9BD96B), i / 3)!);
    }
    final base = Offset(w * .08, h * .86), top = Offset(w * .12, h * .5); // pohon kelapa
    c.drawLine(base, top, Paint()..color = soga..strokeWidth = 7..strokeCap = StrokeCap.round);
    for (var i = 0; i < 6; i++) {
      final g = -m.pi / 2 + (i - 2.5) * .55 + m.sin(a * 3) * .07, e = top + Offset(m.cos(g), m.sin(g)) * h * .17;
      c.drawLine(top, e, Paint()..color = const Color(0xFF2F8F4E)..strokeWidth = 6..strokeCap = StrokeCap.round);
    }
  }
  @override bool shouldRepaint(Alam o) => false;
}

// ================= BATIK KAWUNG untuk dompet =================
class Kawung extends CustomPainter {
  @override void paint(Canvas c, Size s) {
    final p = Paint()..color = soga.withOpacity(.13);
    const g = 34.0;
    for (var x = 0.0; x < s.width + g; x += g) { for (var y = 0.0; y < s.height + g; y += g) {
      for (final d in [const Offset(0, -9), const Offset(0, 9), const Offset(-9, 0), const Offset(9, 0)]) {
        c.save(); c.translate(x + d.dx, y + d.dy); c.rotate(d.dx == 0 ? 0 : m.pi / 2);
        c.drawOval(Rect.fromCenter(center: Offset.zero, width: 11, height: 20), p); c.restore();
      }
    } }
  }
  @override bool shouldRepaint(Kawung o) => false;
}

class Bentuk extends CustomPainter { // penanda nominal: lingkaran / segi-n
  final int n; final Color col; Bentuk(this.n, this.col);
  @override void paint(Canvas c, Size s) {
    final r = s.width / 2, ctr = s.center(Offset.zero), p = Paint()..color = col;
    if (n == 0) { c.drawCircle(ctr, r, p); return; }
    final path = Path();
    for (var i = 0; i < n; i++) { final g = -m.pi / 2 + i * 2 * m.pi / n, o = ctr + Offset(m.cos(g), m.sin(g)) * r; i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy); }
    c.drawPath(path..close(), p);
  }
  @override bool shouldRepaint(Bentuk o) => false;
}

// ================= MASKOT: Nomi berblangkon =================
class Mascot extends CustomPainter {
  final String mood; Mascot(this.mood);
  @override void paint(Canvas c, Size s) {
    final b = RRect.fromRectAndRadius(Rect.fromLTWH(4, 8, s.width - 8, s.height - 12), const Radius.circular(36));
    c.drawRRect(b, Paint()..color = sawah);
    final ln = Paint()..color = ink..style = PaintingStyle.stroke..strokeWidth = 4..strokeCap = StrokeCap.round;
    c.drawRRect(b, ln);
    final f = Paint()..color = ink;
    final ey = s.height * .45, ex = s.width * .30;
    if (mood == 'happy') { for (final x in [ex, s.width - ex]) { c.drawArc(Rect.fromCenter(center: Offset(x, ey + 4), width: 16, height: 14), m.pi, m.pi, false, ln); } }
    else { final r = mood == 'look' ? 8.0 : 6.0;
    for (final x in [ex, s.width - ex]) { c.drawCircle(Offset(x, ey), r, f); c.drawCircle(Offset(x + 2, ey - 2), 2, Paint()..color = Colors.white); } }
    c.drawCircle(Offset(ex - 10, ey + 14), 6, Paint()..color = const Color(0xFFFF8FAB)); c.drawCircle(Offset(s.width - ex + 10, ey + 14), 6, Paint()..color = const Color(0xFFFF8FAB));
    final mo = Offset(s.width / 2, s.height * .68);
    if (mood == 'unsure') { c.drawLine(mo.translate(-9, 2), mo.translate(9, -2), ln); }
    else if (mood == 'look') { c.drawCircle(mo, 5, f); }
    else { c.drawArc(Rect.fromCenter(center: mo, width: 24, height: 16), 0, m.pi, false, ln); }
    final cap = RRect.fromRectAndRadius(Rect.fromLTWH(s.width * .16, 0, s.width * .68, s.height * .24), const Radius.circular(14)); // blangkon
    c.drawRRect(cap, Paint()..color = soga); c.drawRRect(cap, ln);
    c.drawCircle(Offset(s.width / 2, s.height * .12), 5, Paint()..color = padi);
    c.drawCircle(Offset(s.width * .86, s.height * .12), 7, Paint()..color = soga); // tonjolan mondolan
  }
  @override bool shouldRepaint(Mascot o) => o.mood != mood;
}

class Boxes extends CustomPainter {
  final List<Det> dets; Boxes(this.dets);
  @override void paint(Canvas c, Size s) {
    for (final d in dets) {
      final col = d.conf >= minConf ? sawah : merah;
      final r = Rect.fromLTRB(d.box[0] * s.width, d.box[1] * s.height, d.box[2] * s.width, d.box[3] * s.height);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(10)), Paint()..color = col..style = PaintingStyle.stroke..strokeWidth = 5);
      final tp = TextPainter(text: TextSpan(text: '${d.label} ${(d.conf * 100).round()}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)), textDirection: TextDirection.ltr)..layout();
      final lr = Rect.fromLTWH(r.left, m.max(0, r.top - 22), tp.width + 12, 22);
      c.drawRRect(RRect.fromRectAndRadius(lr, const Radius.circular(8)), Paint()..color = col); tp.paint(c, Offset(lr.left + 6, lr.top + 2));
    }
  }
  @override bool shouldRepaint(Boxes o) => true;
}

// ================= LAYAR SAMBUTAN =================
class Welcome extends StatefulWidget { const Welcome({super.key}); @override State<Welcome> createState() => _WelcomeState(); }
class _WelcomeState extends State<Welcome> with SingleTickerProviderStateMixin {
  late final t = AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();
  @override void dispose() { t.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
      body: Stack(fit: StackFit.expand, children: [
        CustomPaint(painter: Alam(t)),
        Align(alignment: const Alignment(0, -.35), child: AnimatedBuilder(animation: t, builder: (_, __) =>
            Transform.translate(offset: Offset(0, m.sin(t.value * 2 * m.pi * 12) * 8),
                child: SizedBox(width: 170, height: 170, child: CustomPaint(painter: Mascot('happy')))))),
        Align(alignment: Alignment.bottomCenter, child: Container(
            margin: const EdgeInsets.all(18), padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
            decoration: BoxDecoration(color: krem, border: Border.all(color: ink, width: 4), borderRadius: BorderRadius.circular(32),
                boxShadow: const [BoxShadow(color: ink, offset: Offset(6, 6))]),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Nomi', style: f(60, w: FontWeight.w800)),
              Text('Teman pengenal uang, untuk semua mata.', textAlign: TextAlign.center, style: f(20, w: FontWeight.w600)),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, height: 70, child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: merah, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
                  onPressed: () { HapticFeedback.mediumImpact(); Navigator.of(context).pushReplacement(PageRouteBuilder(
                      transitionDuration: const Duration(milliseconds: 600),
                      pageBuilder: (_, __, ___) => const Scan(),
                      transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: ScaleTransition(scale: Tween(begin: .92, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)), child: child)))); },
                  child: Text('Mulai', style: f(30, c: Colors.white, w: FontWeight.w800)))),
            ]))),
      ]));
}

// ================= LAYAR BACA UANG =================
class Scan extends StatefulWidget { const Scan({super.key}); @override State<Scan> createState() => _ScanState(); }
class _ScanState extends State<Scan> with TickerProviderStateMixin {
  late final CameraController cam = CameraController(cams.first, ResolutionPreset.medium, enableAudio: false);
  final tts = FlutterTts();
  late final t = AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();
  late final bounce = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  String url = 'http://192.168.1.10:5000', msg = 'Halo, aku Nomi! Tekan tombol, lalu arahkan uang ke kamera.', lastHint = '', mood = 'idle';
  bool scanning = false, ready = false, hc = false; // hc = mode kontras tinggi
  List<Det> dets = []; final hist = <String>[];

  @override void initState() {
    super.initState(); tts.setLanguage('id-ID'); tts.setSpeechRate(0.45);
    cam.initialize().then((_) { if (mounted) setState(() => ready = true); });
  }
  @override void dispose() { cam.dispose(); tts.stop(); t.dispose(); bounce.dispose(); super.dispose(); }

  void say(String s) { tts.stop(); tts.speak(s); }
  void stop(String s, String md, {bool speak = true}) {
    bounce.stop(); setState(() { scanning = false; msg = s; mood = md; }); if (speak) say(s);
  }
  void hint(String s, String md) { setState(() { msg = s; mood = md; }); if (s != lastHint) { lastHint = s; HapticFeedback.selectionClick(); say(s); } }

  Future<void> scan() async {
    if (scanning) return stop('Berhenti. Tekan tombol untuk membaca lagi.', 'idle', speak: false);
    setState(() { scanning = true; dets = []; hist.clear(); lastHint = ''; mood = 'look'; msg = 'Nomi lagi melihat...'; }); bounce.repeat(reverse: true);
    for (var tries = 0; scanning && mounted; tries++) {
      try {
        final fl = await cam.takePicture();
        final r = await http.post(Uri.parse('$url/detect'), headers: {'Content-Type': 'application/octet-stream'}, body: await fl.readAsBytes()).timeout(const Duration(seconds: 8));
        final list = (jsonDecode(r.body)['detections'] as List).map((e) => Det.fromJson(e)).toList();
        if (!scanning) return;
        setState(() => dets = list);
        final sure = list.where((d) => d.conf >= minConf).toList();
        if (list.isEmpty) { hist.clear(); hint('Uangnya belum terlihat. Dekatkan sedikit.', 'look'); }
        else if (sure.length < list.length) { hist.clear(); hint('Belum yakin. Arahkan ulang uangnya.', 'unsure'); }
        else {
          hist.add((sure.map((d) => d.label).toList()..sort()).join(',')); if (hist.length > 3) hist.removeAt(0);
          if (hist.length == 3 && hist.toSet().length == 1) return finish(sure);
          hint('Tahan sebentar...', 'look');
        }
        if (tries >= 12) return stop('Nomi belum yakin. Silakan arahkan ulang uangnya.', 'unsure');
      } catch (_) { return stop('Nomi tidak bisa terhubung ke server. Cek alamat server di pengaturan.', 'unsure'); }
    }
  }

  Map<int, int> hitung(List<Det> l) { final n = <int, int>{}; for (final d in l) { final v = int.parse(d.label); n[v] = (n[v] ?? 0) + 1; } return n; }
  void finish(List<Det> sure) {
    final n = hitung(sure), ks = n.keys.toList()..sort((a, b) => b.compareTo(a));
    final total = ks.fold<int>(0, (a, k) => a + k * n[k]!);
    HapticFeedback.heavyImpact();
    stop('${ks.map((k) => '${_s[n[k]!]} lembar ${ribu(k)}').join(', ')}. Total ${total >= 1000000 ? '$total' : ribu(total)} rupiah.', 'happy');
  }

  void settings() {
    final c = TextEditingController(text: url);
    showDialog(context: context, builder: (_) => AlertDialog(backgroundColor: krem, title: Text('Alamat server', style: f(22)),
        content: TextField(controller: c, keyboardType: TextInputType.url, decoration: const InputDecoration(helperText: 'Contoh: http://192.168.1.10:5000')),
        actions: [TextButton(onPressed: () { setState(() => url = c.text.trim()); Navigator.pop(context); }, child: Text('Simpan', style: f(18)))]));
  }

  @override Widget build(BuildContext context) {
    final bg = hc ? Colors.black : padi, fg = hc ? padi : ink, kartu = hc ? Colors.white : krem;
    final n = hitung(dets.where((d) => d.conf >= minConf).toList());
    final total = n.entries.fold<int>(0, (a, e) => a + e.key * e.value);
    return Scaffold(backgroundColor: bg, body: Column(children: [
      SizedBox(height: 118, child: Stack(fit: StackFit.expand, children: [
        if (!hc) CustomPaint(painter: Alam(t)),
        SafeArea(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Row(children: [
          Text('Nomi', style: f(42, c: hc ? padi : ink, w: FontWeight.w800)), const Spacer(),
          IconButton(tooltip: 'Mode kontras tinggi', onPressed: () => setState(() => hc = !hc), icon: Icon(hc ? Icons.contrast : Icons.contrast_outlined, color: hc ? padi : ink, size: 30)),
          IconButton(tooltip: 'Alamat server', onPressed: settings, icon: Icon(Icons.settings_rounded, color: hc ? padi : ink, size: 30)),
        ]))),
      ])),
      Expanded(child: Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 0), child: Center(child: Container(
          decoration: BoxDecoration(border: Border.all(color: fg, width: 5), borderRadius: BorderRadius.circular(32), boxShadow: [BoxShadow(color: fg, offset: const Offset(6, 6))]),
          child: ClipRRect(borderRadius: BorderRadius.circular(27), child: ready
              ? AspectRatio(aspectRatio: 1 / cam.value.aspectRatio, child: Stack(fit: StackFit.expand, children: [CameraPreview(cam), CustomPaint(painter: Boxes(dets))]))
              : const SizedBox(width: 240, height: 300, child: Center(child: CircularProgressIndicator()))))))),
      Container( // dompet bermotif kawung
          margin: const EdgeInsets.fromLTRB(20, 18, 20, 0), padding: const EdgeInsets.all(12), width: double.infinity,
          decoration: BoxDecoration(color: kartu, border: Border.all(color: hc ? padi : ink, width: 3), borderRadius: BorderRadius.circular(24)),
          child: ClipRRect(borderRadius: BorderRadius.circular(18), child: CustomPaint(painter: Kawung(), child: Padding(padding: const EdgeInsets.all(4), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Text('Dompetku', style: f(18, w: FontWeight.w600)), const Spacer(),
              TweenAnimationBuilder<double>(tween: Tween(end: total.toDouble()), duration: const Duration(milliseconds: 700), curve: Curves.easeOutCubic,
                  builder: (_, v, __) => Text(rp(v), style: f(30, w: FontWeight.w800)))]),
            const SizedBox(height: 6),
            n.isEmpty ? Text('Belum ada uang. Letakkan uang di depan kamera.', style: f(16, w: FontWeight.w600))
                : Wrap(spacing: 8, runSpacing: 6, children: [for (final v in urut.reversed) if (n[v] != null) Lembar(v, n[v]!)]),
          ]))))),
      Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 0), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        AnimatedBuilder(animation: bounce, builder: (_, __) => Transform.translate(offset: Offset(0, -8 * bounce.value), child: SizedBox(width: 78, height: 78, child: CustomPaint(painter: Mascot(mood))))),
        const SizedBox(width: 10),
        Expanded(child: Semantics(liveRegion: true, child: Container(padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: kartu, border: Border.all(color: hc ? padi : ink, width: 3),
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(22), topRight: Radius.circular(22), bottomRight: Radius.circular(22), bottomLeft: Radius.circular(4))),
            child: AnimatedSwitcher(duration: const Duration(milliseconds: 250), child: Text(msg, key: ValueKey(msg), style: f(19, w: FontWeight.w600)))))),
      ])),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(20, 14, 20, 14), child: SizedBox(width: double.infinity, height: 72, child: Semantics(button: true, label: scanning ? 'Berhenti membaca' : 'Baca uang',
          child: FilledButton(style: FilledButton.styleFrom(backgroundColor: scanning ? merah : (hc ? padi : ink), foregroundColor: scanning ? Colors.white : (hc ? Colors.black : padi), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26))),
              onPressed: ready ? () { HapticFeedback.mediumImpact(); scan(); } : null,
              child: Text(scanning ? 'Berhenti' : 'Baca uang', style: GoogleFonts.baloo2(fontSize: 30, fontWeight: FontWeight.w800))))))),
    ]));
  }
}

// kartu nominal: bentuk + angka (bukan hanya warna)
class Lembar extends StatelessWidget {
  final int v, n; const Lembar(this.v, this.n, {super.key});
  @override Widget build(BuildContext context) => TweenAnimationBuilder<double>(
      key: ValueKey('$v-$n'), tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 650), curve: Curves.elasticOut,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: padi, border: Border.all(color: ink, width: 2.5), borderRadius: BorderRadius.circular(16)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(width: 20, height: 20, child: CustomPaint(painter: Bentuk(sisi[urut.indexOf(v)], ink))), const SizedBox(width: 8),
            Text('$n× ${v ~/ 1000}rb', style: f(20, w: FontWeight.w800))])));
}
