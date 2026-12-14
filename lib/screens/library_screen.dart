import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../library_config.dart';
import '../services/library_store.dart';
import '../share_card.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<LibraryPack> packs = [];
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final p = await LibraryStore.loadAll();
    if (mounted) setState(() => packs = p);
  }

  Future<void> _add([String? preset]) async {
    final ctl = TextEditingController(text: preset ?? '');
    final url = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('إضافة حزمة محتوى'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(
              'الصق رابط ملف JSON مباشر. أضف فقط محتوى تملك حقوقه أو ترخيصه يسمح بذلك.',
              style: TextStyle(fontSize: 13, height: 1.6)),
          const SizedBox(height: 8),
          TextField(
            controller: ctl,
            keyboardType: TextInputType.url,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(hintText: 'https://…/pack.json'),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(c, ctl.text),
              child: const Text('تنزيل')),
        ],
      ),
    );
    if (url == null || url.trim().isEmpty) return;
    setState(() => busy = true);
    try {
      await LibraryStore.download(url);
      await _reload();
    } on FormatException catch (e) {
      _msg(e.message);
    } catch (_) {
      _msg('تعذّر التنزيل. تحقق من الرابط والاتصال.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _msg(String m) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final suggested = kSuggestedPackUrls
        .where((u) => !packs.any((p) => p.url == u))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('المكتبة (السيرة والقصص والكتب)')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: busy ? null : _add,
        icon: busy
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.add_rounded),
        label: const Text('إضافة حزمة'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          const GlassCard(
            child: Text(
              'تعرض هذه المكتبة حزم محتوى بصيغة JSON تضيفها أنت من رابط. لا يضمّن التطبيق نصوص سيرة أو قصص '
              'من عنده؛ كل حزمة تُعرض مع ترخيصها ومصدرها ومراجع فصولها. صيغة الحزمة في docs/CONTENT_PACK_FORMAT.md.',
              style: TextStyle(height: 1.8, fontSize: 13),
            ),
          ),
          if (packs.isEmpty && suggested.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('لا توجد حزم بعد. اضغط "إضافة حزمة".')),
            ),
          ...packs.map((p) => Padding(
                padding: const EdgeInsets.only(top: 10),
                child: GlassCard(
                  onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => PackScreen(pack: p))),
                  child: Row(children: [
                    const Icon(Icons.menu_book_rounded, color: NoorColors.gold),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800, fontSize: 16)),
                            Text('${ar(p.items.length)} عنصر • الترخيص: ${p.license}',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12)),
                          ]),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () async {
                        await LibraryStore.remove(p.id);
                        _reload();
                      },
                    ),
                  ]),
                ),
              )),
          ...suggested.map((u) => Padding(
                padding: const EdgeInsets.only(top: 10),
                child: GlassCard(
                  onTap: () => _add(u),
                  child: Row(children: [
                    const Icon(Icons.cloud_download_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(u,
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(fontSize: 12))),
                  ]),
                ),
              )),
        ],
      ),
    );
  }
}

class PackScreen extends StatefulWidget {
  final LibraryPack pack;
  const PackScreen({super.key, required this.pack});
  @override
  State<PackScreen> createState() => _PackScreenState();
}

class _PackScreenState extends State<PackScreen> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final p = widget.pack;
    final items = p.items
        .where((e) => q.isEmpty || e.title.contains(q) || e.body.contains(q))
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(p.title)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => q = v.trim()),
            decoration: InputDecoration(
              hintText: 'بحث داخل الحزمة…',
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
            itemCount: items.length + 1,
            itemBuilder: (c, i) {
              if (i == items.length) {
                return Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                      'الترخيص: ${p.license}${p.source.isEmpty ? '' : '\nالمصدر: ${p.source}'}',
                      style: const TextStyle(color: Colors.grey, fontSize: 11)),
                );
              }
              final e = items[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.title,
                            style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 17,
                                color: NoorColors.gold)),
                        const SizedBox(height: 8),
                        Text(e.body, style: const TextStyle(fontSize: 17, height: 1.9)),
                        if (e.reference.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text('المرجع: ${e.reference}',
                              style: const TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                        Row(children: [
                          IconButton(
                            icon: const Icon(Icons.copy_rounded, size: 20),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: e.body));
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('تم النسخ')));
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.image_rounded, size: 20),
                            onPressed: () => showShareCard(context,
                                title: e.title,
                                body: e.body.length > 420
                                    ? '${e.body.substring(0, 420)}…'
                                    : e.body),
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
