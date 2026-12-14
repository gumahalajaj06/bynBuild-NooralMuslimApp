import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/adhkar_data.dart';
import '../share_card.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets.dart';

class AdhkarScreen extends StatelessWidget {
  const AdhkarScreen({super.key});

  static const icons = [
    Icons.wb_sunny_rounded,
    Icons.nights_stay_rounded,
    Icons.bedtime_rounded,
    Icons.alarm_rounded,
    Icons.mosque_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      children: [
        const PageHeader('الأذكار', subtitle: 'حصن المسلم'),
        ...List.generate(adhkarCategories.length, (i) {
          final c = adhkarCategories[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassCard(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => AdhkarSession(category: c))),
              child: Row(children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: noorGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icons[i % icons.length], color: NoorColors.gold),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.title,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800)),
                        Text('${ar(c.items.length)} أذكار',
                            style: const TextStyle(color: Colors.grey)),
                      ]),
                ),
                const Icon(Icons.chevron_left_rounded),
              ]),
            ),
          );
        }),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text(
              'يُنصح بمراجعة النصوص مع مصدر موثوق ومتخصص قبل النشر العام.',
              style: TextStyle(color: Colors.grey, fontSize: 11)),
        ),
      ],
    );
  }
}

class AdhkarSession extends StatefulWidget {
  final DhikrCategory category;
  const AdhkarSession({super.key, required this.category});
  @override
  State<AdhkarSession> createState() => _AdhkarSessionState();
}

class _AdhkarSessionState extends State<AdhkarSession> {
  late final List<int> remaining =
      widget.category.items.map((e) => e.count).toList();

  @override
  Widget build(BuildContext context) {
    final items = widget.category.items;
    final done = remaining.where((r) => r == 0).length;
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.title)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: Column(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: done / items.length,
                minHeight: 8,
                color: NoorColors.gold,
                backgroundColor: NoorColors.gold.withOpacity(0.2),
              ),
            ),
            const SizedBox(height: 6),
            Text(done == items.length
                ? 'أتممت الأذكار، تقبّل الله منك ✓'
                : 'أُنجز ${ar(done)} من ${ar(items.length)}'),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            itemCount: items.length,
            itemBuilder: (c, i) {
              final d = items[i];
              final finished = remaining[i] == 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GlassCard(
                  onTap: () {
                    if (remaining[i] > 0) {
                      HapticFeedback.selectionClick();
                      setState(() => remaining[i]--);
                    }
                  },
                  child: Column(children: [
                    Text(d.text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'Amiri',
                            fontSize: 22,
                            height: 2,
                            color: finished
                                ? Colors.grey
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurface)),
                    const SizedBox(height: 8),
                    Text(d.source,
                        style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context).colorScheme.primary)),
                    const SizedBox(height: 10),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 8),
                        decoration: BoxDecoration(
                          color: finished
                              ? Colors.green.withOpacity(0.2)
                              : NoorColors.gold.withOpacity(0.25),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                            finished ? 'تم ✓' : 'المتبقي: ${ar(remaining[i])}',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.image_rounded, size: 20),
                        onPressed: () => showShareCard(context,
                            title: widget.category.title, body: d.text),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded, size: 20),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: d.text));
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم النسخ')));
                        },
                      ),
                    ]),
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
