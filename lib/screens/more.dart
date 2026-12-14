import 'package:flutter/material.dart';
import '../services/hadith_store.dart';
import '../services/prayer_service.dart';
import '../services/quran_store.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'audio_screen.dart';
import 'hadith_screen.dart';
import 'library_screen.dart';
import 'names_screen.dart';
import 'calendar_screen.dart';
import 'favorites_screen.dart';
import 'qibla.dart';
import 'stats_screen.dart';
import 'search_screen.dart';
import 'setup.dart';

Widget navTile(BuildContext c, IconData i, String t, Widget page) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        onTap: () =>
            Navigator.of(c).push(MaterialPageRoute(builder: (_) => page)),
        child: Row(children: [
          Icon(i, color: NoorColors.gold),
          const SizedBox(width: 12),
          Text(t,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const Spacer(),
          const Icon(Icons.chevron_left_rounded),
        ]),
      ),
    );

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});
  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  int quranBytes = 0;

  @override
  void initState() {
    super.initState();
    _size();
  }

  Future<void> _size() async {
    final b = await QuranStore.sizeBytes();
    if (mounted) setState(() => quranBytes = b);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      children: [
        const PageHeader('المزيد', subtitle: 'الإعدادات والخدمات'),
        navTile(context, Icons.manage_search_rounded, 'البحث الشامل',
            const SearchScreen()),
        navTile(context, Icons.bookmarks_rounded, 'المفضلة والعلامات',
            const FavoritesScreen()),
        navTile(context, Icons.calendar_month_rounded, 'التقويم ورمضان',
            const CalendarScreen()),
        navTile(context, Icons.insights_rounded, 'إحصائياتي والنسخ الاحتياطي',
            const StatsScreen()),
        navTile(context, Icons.headphones_rounded, 'التلاوات الصوتية',
            const AudioScreen()),
        navTile(context, Icons.explore_rounded, 'اتجاه القبلة',
            const QiblaScreen()),
        navTile(context, Icons.auto_awesome_rounded, 'أسماء الله الحسنى',
            const NamesScreen()),
        navTile(context, Icons.local_library_rounded, 'المكتبة (السيرة والقصص)',
            const LibraryScreen()),
        navTile(context, Icons.format_quote_rounded, 'الأربعون النووية',
            const HadithScreen()),
        const SectionTitle('المظهر'),
        GlassCard(
          child: SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('تلقائي')),
              ButtonSegment(value: ThemeMode.light, label: Text('فاتح')),
              ButtonSegment(value: ThemeMode.dark, label: Text('داكن')),
            ],
            selected: {s.themeMode},
            onSelectionChanged: (v) => s.setTheme(v.first),
          ),
        ),
        const SectionTitle('إعدادات الصلاة'),
        GlassCard(
          child: Column(children: [
            DropdownButtonFormField<String>(
              value: s.method,
              decoration: const InputDecoration(labelText: 'طريقة الحساب'),
              items: PrayerService.methods.entries
                  .map((e) =>
                      DropdownMenuItem(value: e.key, child: Text(e.value)))
                  .toList(),
              onChanged: (v) {
                if (v != null) s.setMethod(v);
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('المذهب الحنفي لحساب العصر'),
              value: s.hanafi,
              onChanged: s.setHanafi,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('تنبيه دخول وقت الصلاة'),
              subtitle: const Text('إشعار عند كل صلاة (بصوت الإشعار الافتراضي)'),
              value: s.notifyPrayer,
              onChanged: (v) async {
                final ok = await s.setNotifyPrayer(v);
                if (!ok && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('لم يُمنح إذن الإشعارات. فعّله من إعدادات الجهاز.')));
                }
              },
            ),
            DropdownButtonFormField<int>(
              value: s.preMinutes,
              decoration:
                  const InputDecoration(labelText: 'تنبيه قبل الصلاة'),
              items: const [0, 5, 10, 15, 20, 30]
                  .map((m) => DropdownMenuItem(
                      value: m, child: Text(m == 0 ? 'بدون' : 'قبل $m دقيقة')))
                  .toList(),
              onChanged: (v) {
                if (v != null) s.setPre(v);
              },
            ),
            DropdownButtonFormField<int>(
              value: s.iqamaMinutes,
              decoration:
                  const InputDecoration(labelText: 'تنبيه الإقامة بعد الأذان'),
              items: const [0, 10, 15, 20, 25]
                  .map((m) => DropdownMenuItem(
                      value: m, child: Text(m == 0 ? 'بدون' : 'بعد $m دقيقة')))
                  .toList(),
              onChanged: (v) {
                if (v != null) s.setIqama(v);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.my_location_rounded),
              title: const Text('تحديث الموقع'),
              onTap: () async {
                await s.ensureLocation(refresh: true);
                s.setMethod(s.method);
              },
            ),
          ]),
        ),
        const SectionTitle('التنزيلات والتخزين'),
        GlassCard(
          child: Column(children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                  s.surahs.isEmpty
                      ? Icons.cloud_off_rounded
                      : Icons.check_circle_rounded,
                  color: s.surahs.isEmpty ? Colors.orange : Colors.green),
              title: const Text('نص القرآن الكريم'),
              subtitle: Text(s.surahs.isEmpty
                  ? 'غير منزّل'
                  : 'منزّل ومتحقَّق منه • ${(quranBytes / 1048576).toStringAsFixed(2)} م.ب'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                  s.hadiths.isEmpty
                      ? Icons.cloud_off_rounded
                      : Icons.check_circle_rounded,
                  color: s.hadiths.isEmpty ? Colors.orange : Colors.green),
              title: const Text('الأربعون النووية'),
              subtitle: Text(s.hadiths.isEmpty
                  ? 'غير منزّلة'
                  : 'منزّلة • ${HadithStore.sourceName}'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                  s.tafsir.isEmpty
                      ? Icons.cloud_off_rounded
                      : Icons.check_circle_rounded,
                  color: s.tafsir.isEmpty ? Colors.orange : Colors.green),
              title: const Text('التفسير الميسر'),
              subtitle: Text(s.tafsir.isEmpty ? 'غير منزّل' : 'منزّل'),
            ),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const SetupScreen(standalone: true)));
                    _size();
                  },
                  child: Text(
                      s.surahs.isEmpty || s.hadiths.isEmpty || s.tafsir.isEmpty ? 'تنزيل' : 'تحقق / تحديث'),
                ),
              ),
              if (s.surahs.isNotEmpty) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      await QuranStore.delete();
                      s.surahs = [];
                      s.setMethod(s.method);
                      _size();
                    },
                    child: const Text('حذف نص القرآن'),
                  ),
                ),
              ],
            ]),
            const SizedBox(height: 6),
            const Text(
                'الصوتيات تُنزَّل سورةً سورة من شاشة التلاوات الصوتية.',
                style: TextStyle(color: Colors.grey, fontSize: 11)),
          ]),
        ),
        const SectionTitle('حول التطبيق'),
        const GlassCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('نُور | NOOR  •  الإصدار 1.4.0',
                style: TextStyle(fontWeight: FontWeight.w800)),
            SizedBox(height: 4),
            Text('نورٌ يرافق يومك، وذكرٌ يعمر قلبك.'),
            SizedBox(height: 4),
            Text('المطوّر: Gumah Alajaj – جمعه العجاج',
                style: TextStyle(color: Colors.grey)),
            SizedBox(height: 4),
            Text('المصادر: نص القرآن AlQuran Cloud • الأحاديث github.com/fawazahmed0/hadith-api (Unlicense) • التلاوات cdn.islamic.network',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
          ]),
        ),
      ],
    );
  }
}
