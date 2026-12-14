import 'dart:io';
import 'package:flutter/material.dart';
import '../mushaf_config.dart';
import '../services/mushaf_cache.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/format.dart';

const _invert = ColorFilter.matrix(<double>[
  -1, 0, 0, 0, 255,
  0, -1, 0, 0, 255,
  0, 0, -1, 0, 255,
  0, 0, 0, 1, 0,
]);

class MushafScreen extends StatefulWidget {
  final int initialPage;
  const MushafScreen({super.key, this.initialPage = 1});
  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  late final PageController pc;
  late int page = widget.initialPage.clamp(1, kMushafPages).toInt();
  bool night = false;
  int? bulk; // تقدم التنزيل الكامل

  @override
  void initState() {
    super.initState();
    pc = PageController(initialPage: page - 1);
  }

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  void _jump(int p) {
    p = p.clamp(1, kMushafPages).toInt();
    pc.jumpToPage(p - 1);
  }

  Future<void> _askPage() async {
    final ctl = TextEditingController();
    final v = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('الانتقال إلى صفحة'),
        content: TextField(
          controller: ctl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: '١ – ٦٠٤'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(c, int.tryParse(ctl.text)),
              child: const Text('انتقال')),
        ],
      ),
    );
    if (v != null) _jump(v);
  }

  void _askSurah() {
    final s = AppScope.of(context);
    if (s.surahs.isEmpty) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: ListView.builder(
          itemCount: 114,
          itemBuilder: (c, i) => ListTile(
            leading: Text(ar(i + 1)),
            title: Text(s.surahs[i].name),
            trailing: Text('ص ${ar(s.surahs[i].ayahs.first.page)}'),
            onTap: () {
              Navigator.pop(c);
              _jump(s.surahs[i].ayahs.first.page);
            },
          ),
        ),
      ),
    );
  }

  Future<void> _downloadAll() async {
    setState(() => bulk = 0);
    var done = 0;
    try {
      for (var p = 1; p <= kMushafPages; p++) {
        await MushafCache.get(p);
        done++;
        if (mounted && done % 5 == 0) setState(() => bulk = done);
        if (!mounted) return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('اكتمل تنزيل المصحف')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('توقف التنزيل عند الصفحة ${done + 1}')));
      }
    } finally {
      if (mounted) setState(() => bulk = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      backgroundColor: night ? Colors.black : const Color(0xFFF3ECD8),
      appBar: AppBar(
        title: Text('صفحة ${ar(page)} من ${ar(kMushafPages)}'),
        actions: [
          IconButton(
              tooltip: 'سورة',
              icon: const Icon(Icons.list_alt_rounded),
              onPressed: _askSurah),
          IconButton(
              tooltip: 'صفحة',
              icon: const Icon(Icons.pin_rounded),
              onPressed: _askPage),
          IconButton(
              tooltip: 'الوضع الليلي',
              icon: Icon(night ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
              onPressed: () => setState(() => night = !night)),
          if (MushafCache.configured && bulk == null)
            IconButton(
                tooltip: 'تنزيل كل الصفحات للقراءة دون إنترنت',
                icon: const Icon(Icons.download_for_offline_rounded),
                onPressed: _downloadAll),
        ],
        bottom: bulk == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(
                    value: bulk! / kMushafPages, color: NoorColors.gold)),
      ),
      body: !MushafCache.configured
          ? const _NotConfigured()
          : PageView.builder(
              controller: pc,
              itemCount: kMushafPages,
              onPageChanged: (i) {
                setState(() => page = i + 1);
                s.setLastPage(i + 1);
              },
              itemBuilder: (c, i) => AnimatedBuilder(
                animation: pc,
                builder: (c, child) {
                  double v = 0;
                  if (pc.hasClients && pc.position.haveDimensions) {
                    v = (pc.page ?? i.toDouble()) - i;
                  }
                  final a = v.clamp(-1.0, 1.0).toDouble();
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateY(a * 0.55),
                    child: Opacity(opacity: (1 - a.abs() * 0.6), child: child),
                  );
                },
                child: _PageView(page: i + 1, night: night),
              ),
            ),
    );
  }
}

class _PageView extends StatefulWidget {
  final int page;
  final bool night;
  const _PageView({required this.page, required this.night});
  @override
  State<_PageView> createState() => _PageViewState();
}

class _PageViewState extends State<_PageView> {
  final tc = TransformationController();
  bool zoomed = false;
  late Future<File> future = MushafCache.get(widget.page);

  @override
  void initState() {
    super.initState();
    tc.addListener(() {
      final z = tc.value.getMaxScaleOnAxis() > 1.02;
      if (z != zoomed) setState(() => zoomed = z);
    });
  }

  @override
  void dispose() {
    tc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<File>(
      future: future,
      builder: (c, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.wifi_off_rounded, size: 40),
              const SizedBox(height: 8),
              const Text('تعذّر تحميل الصفحة'),
              TextButton(
                  onPressed: () => setState(
                      () => future = MushafCache.get(widget.page)),
                  child: const Text('إعادة المحاولة')),
            ]),
          );
        }
        Widget img = Image.file(snap.data!, fit: BoxFit.contain);
        if (widget.night) {
          img = ColorFiltered(colorFilter: _invert, child: img);
        }
        return InteractiveViewer(
          transformationController: tc,
          panEnabled: zoomed,
          minScale: 1,
          maxScale: 4,
          child: Padding(padding: const EdgeInsets.all(8), child: img),
        );
      },
    );
  }
}

class _NotConfigured extends StatelessWidget {
  const _NotConfigured();
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Text(
          'عارض المصحف المصور جاهز (تقليب 3D وتكبير ووضع ليلي والانتقال لصفحة أو سورة)، لكن مصدر الصور غير مضبوط.\n\n'
          'لم أُضمّن مصدراً لأني لم أجد صور مصحف بترخيص واضح. ضع رابطاً تملك حقوقه في الملف lib/mushaf_config.dart '
          '(المتغير kMushafPageUrl، مع {page} مكان رقم الصفحة) ثم أعد البناء.',
          textAlign: TextAlign.center,
          style: TextStyle(height: 1.9),
        ),
      ),
    );
  }
}
