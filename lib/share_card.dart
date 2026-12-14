import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'theme.dart';

Future<void> showShareCard(BuildContext context,
    {required String title, required String body}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (c) => _ShareSheet(title: title, body: body),
  );
}

class _ShareSheet extends StatefulWidget {
  final String title, body;
  const _ShareSheet({required this.title, required this.body});
  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  final key = GlobalKey();
  int tpl = 0;
  bool busy = false;

  static const _bgs = <List<Color>>[
    [NoorColors.emerald, NoorColors.deep, NoorColors.midnight],
    [Color(0xFF2B2111), Color(0xFF4A3818), Color(0xFF1E170B)],
    [NoorColors.ivory, Color(0xFFEFE6CF), Color(0xFFE6D9B8)],
  ];

  Future<void> _share() async {
    setState(() => busy = true);
    try {
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 3);
      final data = await img.toByteData(format: ui.ImageByteFormat.png);
      final dir = await getTemporaryDirectory();
      final f = File(
          '${dir.path}/noor_${DateTime.now().millisecondsSinceEpoch}.png');
      await f.writeAsBytes(data!.buffer.asUint8List());
      await Share.shareXFiles([XFile(f.path)], text: 'من تطبيق نُور');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تعذّرت المشاركة')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final light = tpl == 2;
    final fg = light ? NoorColors.deep : Colors.white;
    final accent = light ? NoorColors.emerald : NoorColors.gold;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          RepaintBoundary(
            key: key,
            child: AspectRatio(
              aspectRatio: 4 / 5,
              child: Container(
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: _bgs[tpl]),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: accent.withOpacity(0.6), width: 2),
                ),
                child: Column(children: [
                  Icon(Icons.nightlight_round, color: accent, size: 30),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: 300,
                          child: Text(widget.body,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontFamily: 'Amiri',
                                  fontSize: 26,
                                  height: 2,
                                  color: fg)),
                        ),
                      ),
                    ),
                  ),
                  Text(widget.title,
                      style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.w800,
                          fontSize: 14)),
                  const SizedBox(height: 6),
                  Text('NOOR • نُور',
                      style: TextStyle(
                          color: fg.withOpacity(0.5),
                          fontSize: 11,
                          letterSpacing: 2)),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < _bgs.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: GestureDetector(
                  onTap: () => setState(() => tpl = i),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: _bgs[i]),
                      border: Border.all(
                          color: tpl == i ? NoorColors.gold : Colors.grey,
                          width: tpl == i ? 3 : 1),
                    ),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: busy ? null : _share,
              icon: const Icon(Icons.ios_share_rounded),
              label: Text(busy ? 'جاري التجهيز…' : 'مشاركة كصورة'),
            ),
          ),
        ]),
      ),
    );
  }
}
