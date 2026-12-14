import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/prayer_service.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../utils/hijri.dart';
import '../widgets.dart';
import 'qibla.dart';

class HomeScreen extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  const HomeScreen({super.key, required this.onNavigate});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  PrayerDay? day;
  Loc? loc;
  Timer? timer;
  DateTime now = DateTime.now();
  String? lastKey;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => now = DateTime.now());
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.of(context);
    final key = '${s.method}-${s.hanafi}';
    if (key != lastKey) {
      lastKey = key;
      _load(s);
    }
  }

  Future<void> _load(AppState s) async {
    final l = await s.ensureLocation();
    if (!mounted) return;
    setState(() {
      loc = l;
      day = PrayerService.compute(l, s.method, s.hanafi);
    });
    if (s.notifyPrayer) s.reschedulePrayers();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  String greeting() {
    final h = now.hour;
    if (h < 5) return 'طاب ليلك';
    if (h < 12) return 'صباح الخير';
    if (h < 17) return 'طاب يومك';
    if (h < 20) return 'مساء الخير';
    return 'طاب مساؤك';
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final hijri = HijriDate.fromGregorian(now);
    final greg = DateFormat('EEEE، d MMMM y', 'ar').format(now);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        GlassCard(
          gradient: noorGradient,
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(greeting(),
                style: const TextStyle(
                    color: NoorColors.gold,
                    fontSize: 24,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text('${ar(hijri.day)} ${hijri.monthName} ${ar(hijri.year)} هـ',
                style: const TextStyle(color: Colors.white, fontSize: 16)),
            Text(greg, style: const TextStyle(color: Colors.white60)),
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.location_on_rounded,
                  size: 16, color: NoorColors.gold),
              const SizedBox(width: 4),
              Text(
                  loc == null
                      ? 'جاري تحديد الموقع…'
                      : loc!.fallback
                          ? 'الموقع غير متاح - تُعرض مواقيت مكة المكرمة'
                          : 'حسب موقعك الحالي',
                  style:
                      const TextStyle(color: Colors.white70, fontSize: 12)),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        _nextPrayerCard(),
        const SectionTitle('اختصارات'),
        Row(children: [
          _shortcut(Icons.menu_book_rounded, 'القرآن', () => widget.onNavigate(1)),
          _shortcut(Icons.wb_twilight_rounded, 'الأذكار', () => widget.onNavigate(2)),
          _shortcut(Icons.blur_circular_rounded, 'المسبحة', () => widget.onNavigate(3)),
          _shortcut(Icons.explore_rounded, 'القبلة', () {
            Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const QiblaScreen()));
          }),
        ]),
        const SectionTitle('مواقيت اليوم'),
        if (day == null)
          const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()))
        else
          GlassCard(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
            child: Column(
              children: day!.today.map((p) {
                final isNext = _next()?.name == p.name;
                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isNext
                        ? NoorColors.gold.withOpacity(0.2)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(children: [
                    Text(p.name,
                        style: TextStyle(
                            fontWeight:
                                isNext ? FontWeight.w900 : FontWeight.w600,
                            fontSize: 16)),
                    const Spacer(),
                    Text(_fmt(p.time),
                        style: TextStyle(
                            fontWeight:
                                isNext ? FontWeight.w900 : FontWeight.w500,
                            fontSize: 16)),
                  ]),
                );
              }).toList(),
            ),
          ),
        const SectionTitle('آية اليوم'),
        _ayahOfDay(s),
        if (s.hadiths.isNotEmpty) ...[
          const SectionTitle('حديث اليوم'),
          _hadithOfDay(s),
        ],
      ],
    );
  }

  String _fmt(DateTime t) {
    final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '${ar(h12)}:${ar(t.minute).padLeft(2, '٠')} ${t.hour >= 12 ? 'م' : 'ص'}';
  }

  PrayerEntry? _next() {
    if (day == null) return null;
    for (final p in day!.today) {
      if (p.name == 'الشروق') continue;
      if (p.time.isAfter(now)) return p;
    }
    return PrayerEntry('الفجر', day!.tomorrowFajr);
  }

  Widget _nextPrayerCard() {
    final n = _next();
    if (n == null) {
      return const GlassCard(
          child: SizedBox(
              height: 90, child: Center(child: CircularProgressIndicator())));
    }
    final diff = n.time.difference(now);
    final d = diff.isNegative ? Duration.zero : diff;
    final cd =
        '${ar(d.inHours)}:${ar(d.inMinutes % 60).padLeft(2, '٠')}:${ar(d.inSeconds % 60).padLeft(2, '٠')}';
    // تقدم زمني بين الصلاة السابقة والقادمة
    DateTime prev = now.subtract(const Duration(hours: 4));
    for (final p in day!.today) {
      if (p.name != 'الشروق' && p.time.isBefore(now)) prev = p.time;
    }
    final span = n.time.difference(prev).inSeconds;
    final prog = span <= 0
        ? 0.0
        : (now.difference(prev).inSeconds / span).clamp(0.0, 1.0).toDouble();
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.access_time_filled_rounded,
              color: NoorColors.gold),
          const SizedBox(width: 8),
          Text('الصلاة القادمة: ${n.name}',
              style: const TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 16)),
          const Spacer(),
          Text(_fmt(n.time),
              style: const TextStyle(
                  fontWeight: FontWeight.w800, fontSize: 16)),
        ]),
        const SizedBox(height: 14),
        Center(
          child: Text(cd,
              style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2)),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
              value: prog,
              minHeight: 8,
              color: NoorColors.gold,
              backgroundColor: NoorColors.gold.withOpacity(0.2)),
        ),
      ]),
    );
  }

  Widget _shortcut(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: GlassCard(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(children: [
            Icon(icon, size: 28, color: NoorColors.gold),
            const SizedBox(height: 6),
            Text(label,
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }

  Widget _hadithOfDay(AppState s) {
    final doy = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
    final h = s.hadiths[doy % s.hadiths.length];
    final text = h.text.length > 260 ? '${h.text.substring(0, 260)}…' : h.text;
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(text, style: const TextStyle(fontSize: 18, height: 1.9)),
        const SizedBox(height: 8),
        Text('الأربعون النووية • حديث ${ar(h.number)}',
            style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget _ayahOfDay(AppState s) {
    if (s.surahs.isEmpty) {
      return GlassCard(
        child: Row(children: [
          const Icon(Icons.cloud_download_rounded, color: NoorColors.gold),
          const SizedBox(width: 12),
          const Expanded(
              child: Text('نزّل المصحف من تبويب القرآن لتظهر آية اليوم هنا.')),
        ]),
      );
    }
    final doy = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
    final surah = s.surahs[(doy * 7) % s.surahs.length];
    final ayah = surah.ayahs[doy % surah.ayahs.length];
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Text(ayah.text,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontFamily: 'Amiri', fontSize: 26, height: 2)),
        const SizedBox(height: 10),
        Text('سورة ${surah.name} • الآية ${ar(ayah.number)}',
            style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700)),
      ]),
    );
  }
}
