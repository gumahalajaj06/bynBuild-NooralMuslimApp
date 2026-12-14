import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
import '../state.dart';
import '../utils/format.dart';
import '../widgets.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    Widget stat(String l, String v, IconData i) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: GlassCard(
              child: Column(children: [
                Icon(i, color: const Color(0xFFD8B978)),
                const SizedBox(height: 6),
                Text(v,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w900)),
                Text(l,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ]),
            ),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('إحصائياتي والنسخ الاحتياطي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('إحصائيات اختيارية للتحفيز فقط، تبقى على جهازك ولا تُقارَن بأحد.',
              style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 8),
          Row(children: [
            stat('تسبيحات اليوم', ar(s.todayTotal), Icons.today_rounded),
            stat('إجمالي التسبيحات', ar(s.tasbeehAll), Icons.blur_circular_rounded),
          ]),
          Row(children: [
            stat('آيات محفوظة', ar(s.bookmarks.length), Icons.bookmark_rounded),
            stat('أحاديث مفضلة', ar(s.favHadith.length), Icons.favorite_rounded),
          ]),
          const SectionTitle('النسخ الاحتياطي'),
          GlassCard(
            child: Column(children: [
              const Text(
                  'يحفظ الإعدادات والعلامات والتسبيح في ملف نصي. لا يتضمن الملفات المنزّلة (تُنزَّل من جديد).',
                  style: TextStyle(height: 1.7)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.upload_rounded),
                    label: const Text('تصدير'),
                    onPressed: () async {
                      final dir = await getTemporaryDirectory();
                      final f = File('${dir.path}/noor_backup.json');
                      await f.writeAsString(s.exportBackup());
                      await Share.shareXFiles([XFile(f.path)],
                          text: 'نسخة نُور الاحتياطية');
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('استعادة'),
                    onPressed: () => _restore(context, s),
                  ),
                ),
              ]),
            ]),
          ),
        ],
      ),
    );
  }

  Future<void> _restore(BuildContext context, AppState s) async {
    final ctl = TextEditingController();
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.contains('"app"')) {
      ctl.text = data.text!;
    }
    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('استعادة نسخة احتياطية'),
        content: TextField(
          controller: ctl,
          maxLines: 8,
          decoration: const InputDecoration(
              hintText: 'الصق هنا محتوى ملف النسخة الاحتياطية'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('استعادة')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      final n = await s.importBackup(ctl.text);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('تمت استعادة ${ar(n)} عنصراً. أعد تشغيل التطبيق.')));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('الملف غير صالح')));
      }
    }
  }
}
