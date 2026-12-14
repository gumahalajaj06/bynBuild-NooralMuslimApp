import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/adhkar_data.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets.dart';

class _RingPainter extends CustomPainter {
  final double progress;
  final Color track;
  _RingPainter(this.progress, this.track);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 10;
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawCircle(c, r, base);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        colors: [NoorColors.gold, Color(0xFFF3DFA8), NoorColors.gold],
        transform: GradientRotation(-math.pi / 2),
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 2,
        2 * math.pi * progress, false, p);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.track != track;
}

class _BeadsPainter extends CustomPainter {
  final int lit, total;
  _BeadsPainter(this.lit, this.total);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final n = total > 40 ? 33 : total;
    final litN = total > 40 ? ((lit / total) * n).floor() : lit;
    final r = size.width / 2 - 24;
    final beadR = math.min(17.0, (2 * math.pi * r / n) / 2 * 0.86);
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = NoorColors.gold.withOpacity(0.5));
    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + 2 * math.pi * i / n;
      final pos = c + Offset(math.cos(a), math.sin(a)) * r;
      final isLit = i < litN;
      canvas.drawCircle(
          pos + const Offset(2, 3),
          beadR,
          Paint()
            ..color = Colors.black.withOpacity(0.28)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      final colors = isLit
          ? const [Color(0xFFFBEFC4), NoorColors.gold, Color(0xFF8A6A2A)]
          : const [Color(0xFF3AA286), NoorColors.emerald, NoorColors.deep];
      canvas.drawCircle(
          pos,
          beadR,
          Paint()
            ..shader = RadialGradient(
                    center: const Alignment(-0.4, -0.45),
                    radius: 0.95,
                    colors: colors)
                .createShader(Rect.fromCircle(center: pos, radius: beadR)));
      canvas.drawCircle(pos + Offset(-beadR * 0.32, -beadR * 0.36), beadR * 0.2,
          Paint()..color = Colors.white.withOpacity(0.55));
    }
  }

  @override
  bool shouldRepaint(_BeadsPainter old) => old.lit != lit || old.total != total;
}

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});
  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  bool beads = false;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final preset = tasbeehPresets[s.dhikrIndex.clamp(0, tasbeehPresets.length - 1).toInt()];
    final target = s.tasbeehTarget;
    final inRound = s.tasbeehCount % target;
    final rounds = s.tasbeehCount ~/ target;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 120),
      children: [
        const PageHeader('المسبحة', subtitle: 'اضغط على الدائرة للتسبيح'),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => setState(() => beads = !beads),
            icon: Icon(beads ? Icons.donut_large_rounded : Icons.blur_circular_rounded),
            label: Text(beads ? 'عرض الحلقة' : 'عرض الخرز'),
          ),
        ),
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: tasbeehPresets.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (c, i) => ChoiceChip(
              label: Text(tasbeehPresets[i].text),
              selected: i == s.dhikrIndex,
              onSelected: (_) => s.setDhikr(i, tasbeehPresets[i].target),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: GestureDetector(
            onTap: () {
              s.tasbeehTap();
              if (s.tasbeehCount % s.tasbeehTarget == 0) {
                HapticFeedback.heavyImpact();
              } else {
                HapticFeedback.lightImpact();
              }
            },
            child: beads
                ? SizedBox(
                    width: 280,
                    height: 280,
                    child: CustomPaint(
                      painter: _BeadsPainter(inRound, target),
                      child: Center(
                        child: Text(ar(inRound),
                            style: const TextStyle(
                                fontSize: 56, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  )
                : SizedBox(
              width: 280,
              height: 280,
              child: CustomPaint(
                painter: _RingPainter(inRound / target,
                    NoorColors.gold.withOpacity(0.18)),
                child: Center(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, gradient: noorGradient),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(ar(inRound),
                              style: const TextStyle(
                                  color: NoorColors.gold,
                                  fontSize: 64,
                                  fontWeight: FontWeight.w900)),
                          Text('من ${ar(target)}',
                              style: const TextStyle(color: Colors.white70)),
                        ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(preset.text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, height: 1.8)),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _stat('الدورات', ar(rounds))),
          const SizedBox(width: 10),
          Expanded(child: _stat('إجمالي اليوم', ar(s.todayTotal))),
        ]),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: s.tasbeehReset,
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Text('إعادة تعيين العداد'),
        ),
      ],
    );
  }

  Widget _stat(String l, String v) => GlassCard(
        child: Column(children: [
          Text(v,
              style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w900)),
          Text(l, style: const TextStyle(color: Colors.grey)),
        ]),
      );
}
