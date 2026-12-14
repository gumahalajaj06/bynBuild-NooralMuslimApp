import 'package:flutter/material.dart';
import '../data/adhkar_data.dart';
import '../data/names_data.dart';
import '../services/search_service.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets.dart';
import 'adhkar.dart';
import 'hadith_screen.dart';
import 'names_screen.dart';
import 'quran.dart';

class _Hit {
  final String section, title, snippet;
  final VoidCallback onTap;
  _Hit(this.section, this.title, this.snippet, this.onTap);
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String q = '';
  List<String>? _quranIndex; // نص كل آية بعد التطبيع بالترتيب
  List<_Hit> hits = [];

  void _buildIndex(AppState s) {
    if (_quranIndex != null || s.surahs.isEmpty) return;
    _quranIndex = [
      for (final su in s.surahs)
        for (final a in su.ayahs) normalizeAr(a.text)
    ];
  }

  void _search(AppState s, String raw) {
    final query = normalizeAr(raw);
    final out = <_Hit>[];
    if (query.length >= 2) {
      _buildIndex(s);
      if (_quranIndex != null) {
        var k = 0;
        var count = 0;
        for (final su in s.surahs) {
          for (final a in su.ayahs) {
            if (count < 40 && _quranIndex![k].contains(query)) {
              count++;
              final suraNo = su.number;
              out.add(_Hit('القرآن', 'سورة ${su.name} • آية ${ar(a.number)}',
                  a.text, () {
                s.setLastSurah(suraNo);
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => SurahReader(number: suraNo)));
              }));
            }
            k++;
          }
        }
      }
      var hc = 0;
      for (final h in s.hadiths) {
        if (hc < 15 && normalizeAr(h.text).contains(query)) {
          hc++;
          out.add(_Hit('الأحاديث', 'الأربعون النووية • حديث ${ar(h.number)}',
              h.text, () {
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const HadithScreen()));
          }));
        }
      }
      for (final n in allahNames) {
        if (normalizeAr(n.name).contains(query) ||
            normalizeAr(n.meaning).contains(query)) {
          out.add(_Hit('الأسماء الحسنى', n.name, n.meaning, () {
            Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const NamesScreen()));
          }));
        }
      }
      for (final c in adhkarCategories) {
        for (final d in c.items) {
          if (normalizeAr(d.text).contains(query)) {
            out.add(_Hit('الأذكار', c.title, d.text, () {
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => AdhkarSession(category: c)));
            }));
            break;
          }
        }
      }
    }
    setState(() {
      q = raw;
      hits = out;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('البحث الشامل')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            autofocus: true,
            onChanged: (v) => _search(s, v),
            decoration: InputDecoration(
              hintText: 'ابحث في القرآن والأحاديث والأذكار والأسماء…',
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: q.trim().length < 2
              ? const Center(
                  child: Text('اكتب حرفين على الأقل. البحث يتجاهل التشكيل.',
                      style: TextStyle(color: Colors.grey)))
              : hits.isEmpty
                  ? const Center(child: Text('لا توجد نتائج'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: hits.length,
                      itemBuilder: (c, i) {
                        final h = hits[i];
                        final snippet = h.snippet.length > 140
                            ? '${h.snippet.substring(0, 140)}…'
                            : h.snippet;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassCard(
                            onTap: h.onTap,
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 2),
                                      decoration: BoxDecoration(
                                          color:
                                              NoorColors.gold.withOpacity(0.25),
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                      child: Text(h.section,
                                          style: const TextStyle(fontSize: 11)),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(h.title,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800)),
                                    ),
                                  ]),
                                  const SizedBox(height: 6),
                                  Text(snippet,
                                      style: const TextStyle(
                                          fontSize: 17, height: 1.8)),
                                ]),
                          ),
                        );
                      },
                    ),
        ),
      ]),
    );
  }
}
