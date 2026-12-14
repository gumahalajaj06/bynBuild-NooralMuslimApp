import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/hadith_store.dart';
import '../state.dart';
import '../theme.dart';
import '../share_card.dart';
import '../utils/format.dart';
import '../widgets.dart';

class HadithScreen extends StatefulWidget {
  const HadithScreen({super.key});
  @override
  State<HadithScreen> createState() => _HadithScreenState();
}

class _HadithScreenState extends State<HadithScreen> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final list = s.hadiths
        .where((h) => q.isEmpty || h.text.contains(q) || h.number.toString() == q)
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('الأربعون النووية')),
      body: s.hadiths.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                    'الأحاديث غير منزّلة. من تبويب المزيد ← التنزيلات ← تنزيل الأحاديث.',
                    textAlign: TextAlign.center),
              ),
            )
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  onChanged: (v) => setState(() => q = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'ابحث في الأحاديث…',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: list.length + 1,
                  itemBuilder: (c, i) {
                    if (i == list.length) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('المصدر: ${HadithStore.sourceName}',
                            style: TextStyle(color: Colors.grey, fontSize: 11)),
                      );
                    }
                    final h = list[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GlassCard(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                      color: NoorColors.gold.withOpacity(0.25),
                                      borderRadius: BorderRadius.circular(12)),
                                  child: Text('حديث ${ar(h.number)}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                ),
                                const Spacer(),
                                IconButton(
                                  icon: Icon(
                                      s.favHadith.contains(h.number)
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      size: 20,
                                      color: Colors.redAccent),
                                  onPressed: () => s.toggleFavHadith(h.number),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.image_rounded, size: 20),
                                  onPressed: () => showShareCard(context,
                                      title: 'الأربعون النووية • حديث ${ar(h.number)}',
                                      body: h.text.length > 420
                                          ? '${h.text.substring(0, 420)}…'
                                          : h.text),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.copy_rounded, size: 20),
                                  onPressed: () {
                                    Clipboard.setData(
                                        ClipboardData(text: h.text));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text('تم النسخ')));
                                  },
                                ),
                              ]),
                              const SizedBox(height: 8),
                              Text(h.text,
                                  style: const TextStyle(
                                      fontSize: 18, height: 1.9)),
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
