import 'package:flutter/material.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets.dart';
import 'hadith_screen.dart';
import 'quran.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final marks = s.bookmarks.map((k) {
      final p = k.split(':');
      return (int.parse(p[0]), int.parse(p[1]));
    }).toList()
      ..sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.compareTo(b.$2));
    final hadiths = s.hadiths.where((h) => s.favHadith.contains(h.number)).toList();
    final empty = marks.isEmpty && hadiths.isEmpty;
    return Scaffold(
      appBar: AppBar(title: const Text('المفضلة والعلامات')),
      body: empty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Text(
                    'لا توجد عناصر محفوظة. اضغط آية في وضع "آية آية" ثم أيقونة العلامة، أو القلب في الأحاديث.',
                    textAlign: TextAlign.center),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (marks.isNotEmpty) const SectionTitle('آيات محفوظة'),
                ...marks.map((m) {
                  final surah = s.surahs.length >= m.$1 ? s.surahs[m.$1 - 1] : null;
                  final text = surah != null && surah.ayahs.length >= m.$2
                      ? surah.ayahs[m.$2 - 1].text
                      : '';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      onTap: surah == null
                          ? null
                          : () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => SurahReader(number: m.$1))),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Expanded(
                                child: Text(
                                    'سورة ${surah?.name ?? ar(m.$1)} • آية ${ar(m.$2)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: NoorColors.gold)),
                              ),
                              IconButton(
                                icon: const Icon(Icons.bookmark_remove_rounded),
                                onPressed: () => s.toggleBookmark(m.$1, m.$2),
                              ),
                            ]),
                            if (text.isNotEmpty)
                              Text(text,
                                  style: const TextStyle(
                                      fontFamily: 'Amiri',
                                      fontSize: 21,
                                      height: 2)),
                          ]),
                    ),
                  );
                }),
                if (hadiths.isNotEmpty) const SectionTitle('أحاديث محفوظة'),
                ...hadiths.map((h) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const HadithScreen())),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Expanded(
                                  child: Text('حديث ${ar(h.number)}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: NoorColors.gold)),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.favorite_rounded,
                                      color: Colors.redAccent),
                                  onPressed: () => s.toggleFavHadith(h.number),
                                ),
                              ]),
                              Text(
                                  h.text.length > 160
                                      ? '${h.text.substring(0, 160)}…'
                                      : h.text,
                                  style: const TextStyle(fontSize: 16, height: 1.8)),
                            ]),
                      ),
                    )),
              ],
            ),
    );
  }
}
