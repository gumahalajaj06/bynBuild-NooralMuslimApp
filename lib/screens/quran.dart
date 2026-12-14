import 'package:flutter/material.dart';
import '../services/quran_store.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets.dart';
import 'package:flutter/services.dart';
import 'audio_screen.dart';
import 'mushaf_screen.dart';
import '../share_card.dart';
import 'search_screen.dart';
import 'setup.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});
  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    if (s.surahs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_download_rounded,
                size: 64, color: NoorColors.gold),
            const SizedBox(height: 16),
            const Text('المصحف غير منزّل بعد',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('نزّل نص القرآن الكريم مرة واحدة ليعمل دون إنترنت.',
                textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () async {
                await Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const SetupScreen(standalone: true)));
              },
              icon: const Icon(Icons.download_rounded),
              label: const Text('تنزيل القرآن الكريم'),
            ),
          ]),
        ),
      );
    }
    final list = s.surahs.where((e) {
      if (q.isEmpty) return true;
      return e.name.contains(q) ||
          e.englishName.toLowerCase().contains(q.toLowerCase()) ||
          e.number.toString() == q;
    }).toList();
    return Column(children: [
      const PageHeader('القرآن الكريم', subtitle: '١١٤ سورة • نص عثماني'),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AudioScreen())),
            icon: const Icon(Icons.headphones_rounded),
            label: const Text('التلاوات الصوتية'),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => MushafScreen(initialPage: s.lastPage))),
            icon: const Icon(Icons.auto_stories_rounded),
            label: const Text('المصحف المصور'),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SearchScreen())),
            icon: const Icon(Icons.manage_search_rounded),
            label: const Text('البحث الشامل'),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          onChanged: (v) => setState(() => q = v.trim()),
          decoration: InputDecoration(
            hintText: 'ابحث عن سورة…',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none),
          ),
        ),
      ),
      if (q.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: GlassCard(
            onTap: () => _open(context, s.lastSurah),
            child: Row(children: [
              const Icon(Icons.bookmark_rounded, color: NoorColors.gold),
              const SizedBox(width: 10),
              Text('متابعة القراءة: سورة ${s.surahs[s.lastSurah - 1].name}',
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
      Expanded(
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
          itemCount: list.length,
          itemBuilder: (c, i) {
            final e = list[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                onTap: () => _open(context, e.number),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: NoorColors.gold),
                    ),
                    child: Text(ar(e.number),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.name,
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w800)),
                          Text(
                              '${e.typeAr} • ${ar(e.ayahs.length)} آية',
                              style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.6),
                                  fontSize: 12)),
                        ]),
                  ),
                  Text(e.englishName,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.primary)),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }

  void _open(BuildContext context, int n) {
    final s = AppScope.of(context);
    s.setLastSurah(n);
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => SurahReader(number: n)));
  }
}

class SurahReader extends StatefulWidget {
  final int number;
  const SurahReader({super.key, required this.number});
  @override
  State<SurahReader> createState() => _SurahReaderState();
}

class _SurahReaderState extends State<SurahReader> {
  late int n = widget.number;
  bool verseMode = false;

  void _showTafsir(AppState s, Surah surah, int i) {
    final a = surah.ayahs[i];
    String? tafsir;
    if (s.tafsir.length >= n && s.tafsir[n - 1].ayahs.length > i) {
      tafsir = s.tafsir[n - 1].ayahs[i].text;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (c, ctl) => ListView(
          controller: ctl,
          padding: const EdgeInsets.all(20),
          children: [
            Text('سورة ${surah.name} • الآية ${ar(a.number)}',
                style: const TextStyle(
                    color: NoorColors.gold, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text(a.text,
                style: const TextStyle(
                    fontFamily: 'Amiri', fontSize: 26, height: 2)),
            const Divider(height: 28),
            const Text('التفسير الميسر',
                style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(tafsir ?? 'التفسير غير منزّل. نزّله من المزيد ← التنزيلات.',
                style: const TextStyle(fontSize: 17, height: 1.9)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(
                      text: '${a.text} (${surah.name}: ${a.number})'));
                  Navigator.pop(c);
                },
                icon: const Icon(Icons.copy_rounded),
                label: const Text('نسخ'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  s.toggleBookmark(n, a.number);
                  Navigator.pop(c);
                },
                icon: Icon(s.isBookmarked(n, a.number)
                    ? Icons.bookmark_remove_rounded
                    : Icons.bookmark_add_rounded),
                label: Text(s.isBookmarked(n, a.number) ? 'إزالة العلامة' : 'حفظ علامة'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(c);
                  showShareCard(context,
                      title: 'سورة ${surah.name} • آية ${ar(a.number)}',
                      body: a.text);
                },
                icon: const Icon(Icons.image_rounded),
                label: const Text('بطاقة'),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final Surah surah = s.surahs[n - 1];
    final dark = Theme.of(context).brightness == Brightness.dark;
    final textColor = dark ? NoorColors.ivory : const Color(0xFF1B1B1B);
    final header = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: noorGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(children: [
        Text(surah.name,
            style: const TextStyle(
                color: NoorColors.gold,
                fontSize: 28,
                fontWeight: FontWeight.w900)),
        Text('${surah.typeAr} • ${ar(surah.ayahs.length)} آية',
            style: const TextStyle(color: Colors.white70)),
      ]),
    );
    final Widget body;
    if (verseMode) {
      body = ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: surah.ayahs.length + 2,
        itemBuilder: (c, i) {
          if (i == 0) {
            return Padding(
                padding: const EdgeInsets.only(bottom: 12), child: header);
          }
          if (i == surah.ayahs.length + 1) return _navButtons();
          final a = surah.ayahs[i - 1];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              onTap: () => _showTafsir(s, surah, i - 1),
              child: Column(children: [
                Text(a.text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: s.quranFontSize, height: 2, color: textColor)),
                const SizedBox(height: 6),
                Text('﴿${ar(a.number)}﴾  اضغط للتفسير',
                    style: const TextStyle(color: NoorColors.gold, fontSize: 12)),
              ]),
            ),
          );
        },
      );
    } else {
      final spans = <InlineSpan>[];
      for (final a in surah.ayahs) {
        spans.add(TextSpan(text: '${a.text} '));
        spans.add(TextSpan(
          text: '﴿${ar(a.number)}﴾ ',
          style: TextStyle(
              color: NoorColors.gold, fontSize: s.quranFontSize * 0.75),
        ));
      }
      body = ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          header,
          const SizedBox(height: 20),
          Text.rich(
            TextSpan(children: spans),
            textAlign: TextAlign.justify,
            style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: s.quranFontSize,
                height: 2.1,
                color: textColor),
          ),
          const SizedBox(height: 24),
          _navButtons(),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text('سورة ${surah.name}'),
        actions: [
          IconButton(
            tooltip: verseMode ? 'عرض متصل' : 'عرض آية آية مع التفسير',
            icon: Icon(verseMode
                ? Icons.chrome_reader_mode_rounded
                : Icons.view_agenda_rounded),
            onPressed: () => setState(() => verseMode = !verseMode),
          ),
          IconButton(
            icon: const Icon(Icons.text_fields_rounded),
            onPressed: () => showModalBottomSheet(
              context: context,
              builder: (c) => StatefulBuilder(
                builder: (c, setSheet) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('حجم الخط',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                    Slider(
                      value: s.quranFontSize,
                      min: 20,
                      max: 48,
                      onChanged: (v) {
                        s.setQuranFont(v);
                        setSheet(() {});
                      },
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ),
      body: body,
    );
  }

  Widget _navButtons() => Row(children: [
        if (n > 1)
          Expanded(
            child: OutlinedButton(
              onPressed: () => _go(n - 1),
              child: const Text('السورة السابقة'),
            ),
          ),
        if (n > 1 && n < 114) const SizedBox(width: 10),
        if (n < 114)
          Expanded(
            child: FilledButton(
              onPressed: () => _go(n + 1),
              child: const Text('السورة التالية'),
            ),
          ),
      ]);

  void _go(int to) {
    AppScope.of(context).setLastSurah(to);
    setState(() => n = to);
  }
}
