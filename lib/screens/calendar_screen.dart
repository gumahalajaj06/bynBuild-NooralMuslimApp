import 'package:flutter/material.dart';
import '../services/prayer_service.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../utils/hijri.dart';
import '../widgets.dart';

class _Event {
  final String name;
  final int month, day;
  const _Event(this.name, this.month, this.day);
}

const _events = <_Event>[
  _Event('رأس السنة الهجرية', 1, 1),
  _Event('يوم عاشوراء', 1, 10),
  _Event('بداية شهر رمضان', 9, 1),
  _Event('بداية العشر الأواخر من رمضان', 9, 21),
  _Event('عيد الفطر', 10, 1),
  _Event('بداية العشر من ذي الحجة', 12, 1),
  _Event('يوم عرفة', 12, 9),
  _Event('عيد الأضحى', 12, 10),
];

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  PrayerDay? today;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (today == null) _load();
  }

  Future<void> _load() async {
    final s = AppScope.of(context);
    final l = await s.ensureLocation();
    if (!mounted) return;
    setState(() => today = PrayerService.compute(l, s.method, s.hanafi));
  }

  /// عدد الأيام حتى أول يوم يطابق الشهر/اليوم الهجري (يبحث 400 يوماً).
  int? _daysUntil(DateTime from, int m, int d) {
    for (var i = 0; i <= 400; i++) {
      final h = HijriDate.fromGregorian(from.add(Duration(days: i)));
      if (h.month == m && h.day == d) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final base = DateTime(now.year, now.month, now.day);
    final h = HijriDate.fromGregorian(base);
    final rows = <MapEntry<String, int>>[];
    for (final e in _events) {
      final d = _daysUntil(base, e.month, e.day);
      if (d != null) rows.add(MapEntry(e.name, d));
    }
    // الأيام البيض: 13 من الشهر الهجري
    final white = _daysUntil(base, h.day <= 13 ? h.month : (h.month % 12) + 1, 13);
    if (white != null) rows.add(MapEntry('الأيام البيض (١٣-١٥)', white));
    rows.sort((a, b) => a.value.compareTo(b.value));

    final inRamadan = h.month == 9;
    final toRamadan = _daysUntil(base, 9, 1);
    return Scaffold(
      appBar: AppBar(title: const Text('التقويم ورمضان')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          GlassCard(
            gradient: noorGradient,
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Text('${ar(h.day)} ${h.monthName} ${ar(h.year)} هـ',
                  style: const TextStyle(
                      color: NoorColors.gold,
                      fontSize: 26,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              const Text('حساب جدولي تقريبي، وقد يختلف يوماً عن الرؤية المحلية',
                  style: TextStyle(color: Colors.white60, fontSize: 11)),
            ]),
          ),
          const SectionTitle('رمضان'),
          GlassCard(
            child: inRamadan
                ? Column(children: [
                    Text('اليوم ${ar(h.day)} من رمضان',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10),
                    if (today == null)
                      const CircularProgressIndicator()
                    else
                      Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _time('الإمساك (الفجر)', today!.today[0].time),
                            _time('الإفطار (المغرب)', today!.today[4].time),
                          ]),
                  ])
                : Row(children: [
                    const Icon(Icons.nights_stay_rounded,
                        color: NoorColors.gold),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(toRamadan == null
                          ? 'تعذّر الحساب'
                          : 'يبدأ رمضان بعد حوالي ${ar(toRamadan)} يوماً'),
                    ),
                  ]),
          ),
          const SectionTitle('المناسبات القادمة'),
          ...rows.map((r) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: GlassCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(children: [
                    Expanded(
                        child: Text(r.key,
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 15))),
                    Text(r.value == 0 ? 'اليوم' : 'بعد ${ar(r.value)} يوماً',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.w800)),
                  ]),
                ),
              )),
        ],
      ),
    );
  }

  Widget _time(String label, DateTime t) {
    final h12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return Column(children: [
      Text('${ar(h12)}:${ar(t.minute).padLeft(2, '٠')} ${t.hour >= 12 ? 'م' : 'ص'}',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
      Text(label, style: const TextStyle(color: Colors.grey)),
    ]);
  }
}
