import 'package:flutter/material.dart';
import '../services/hadith_store.dart';
import '../services/quran_store.dart';
import '../services/tafsir_store.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/format.dart';

class SetupScreen extends StatefulWidget {
  /// عند true تُفتح الشاشة من داخل التطبيق (إعادة التنزيل) وتُغلق بعد النجاح.
  final bool standalone;
  const SetupScreen({super.key, this.standalone = false});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

enum _Phase { intro, running, error, done }

class _SetupScreenState extends State<SetupScreen>
    with SingleTickerProviderStateMixin {
  _Phase phase = _Phase.intro;
  int got = 0, total = -1;
  String? error;
  String stage = 'القرآن الكريم';
  late final AnimationController glow;
  final sw = Stopwatch();

  @override
  void initState() {
    super.initState();
    glow = AnimationController(
        vsync: this, duration: const Duration(seconds: 3))
      ..repeat(reverse: true);
    Future.delayed(const Duration(milliseconds: 1600), () {
      if (mounted) start();
    });
  }

  @override
  void dispose() {
    glow.dispose();
    super.dispose();
  }

  Future<void> start() async {
    final state = AppScope.of(context);
    setState(() {
      phase = _Phase.running;
      got = 0;
      total = -1;
      error = null;
    });
    sw
      ..reset()
      ..start();
    try {
      stage = 'القرآن الكريم';
      if (!await QuranStore.exists()) {
        await QuranStore.download((g, t) {
          if (mounted) {
            setState(() {
              got = g;
              total = t;
            });
          }
        });
      }
      if (mounted) {
        setState(() {
          stage = 'الأربعون النووية';
          got = 0;
          total = -1;
        });
      }
      if (!await HadithStore.exists()) {
        await HadithStore.download((g, t) {
          if (mounted) {
            setState(() {
              got = g;
              total = t;
            });
          }
        });
      }
      if (mounted) {
        setState(() {
          stage = 'التفسير الميسر';
          got = 0;
          total = -1;
        });
      }
      if (!await TafsirStore.exists()) {
        await TafsirStore.download((g, t) {
          if (mounted) {
            setState(() {
              got = g;
              total = t;
            });
          }
        });
      }
      await state.loadQuran();
      if (!mounted) return;
      setState(() => phase = _Phase.done);
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      if (widget.standalone) {
        Navigator.of(context).pop();
      } else {
        await state.completeSetup();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        phase = _Phase.error;
        error = e.toString();
      });
    }
  }

  Future<void> skip() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('تخطي التنزيل؟'),
        content: const Text(
            'المصحف غير المنزّل لن يعمل دون إنترنت. يمكنك تنزيله لاحقاً من تبويب القرآن.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('رجوع')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('تخطي')),
        ],
      ),
    );
    if (ok == true && mounted) {
      if (widget.standalone) {
        Navigator.of(context).pop();
      } else {
        await AppScope.of(context).completeSetup();
      }
    }
  }

  String mb(int b) => (b / 1048576).toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final determinate = total > 0 && got <= total;
    final value = determinate ? got / total : null;
    final secs = sw.elapsedMilliseconds / 1000;
    final speed = secs > 0.5 ? got / 1024 / secs : 0;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: noorGradient),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: glow,
                  builder: (c, _) => Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: NoorColors.gold, width: 2),
                      boxShadow: [
                        BoxShadow(
                            color: NoorColors.gold
                                .withOpacity(0.15 + 0.3 * glow.value),
                            blurRadius: 30 + 30 * glow.value,
                            spreadRadius: 2),
                      ],
                    ),
                    child: const Icon(Icons.nightlight_round,
                        size: 66, color: NoorColors.gold),
                  ),
                ),
                const SizedBox(height: 28),
                const Text('نُور',
                    style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        color: NoorColors.gold)),
                const Text('نورٌ يرافق يومك، وذكرٌ يعمر قلبك.',
                    style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 40),
                if (phase != _Phase.intro) ...[
                  const Text('جاري إعداد مكتبتك الإسلامية',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  const Text(
                      'نجهّز لك القرآن الكريم ليكون معك أينما كنت، حتى دون اتصال بالإنترنت.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, height: 1.6)),
                  const SizedBox(height: 28),
                  if (phase == _Phase.running || phase == _Phase.done) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: phase == _Phase.done ? 1 : value,
                        minHeight: 10,
                        backgroundColor: Colors.white12,
                        color: NoorColors.gold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      phase == _Phase.done
                          ? 'اكتمل الإعداد ✓'
                          : determinate
                              ? '$stage • ${ar((value! * 100).round())}٪  •  ${mb(got)} / ${mb(total)} م.ب  •  ${speed.toStringAsFixed(0)} ك.ب/ث'
                              : 'تنزيل $stage: ${mb(got)} م.ب …',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                  if (phase == _Phase.error) ...[
                    const Icon(Icons.wifi_off_rounded,
                        color: NoorColors.gold, size: 36),
                    const SizedBox(height: 8),
                    const Text('تعذّر التنزيل. تحقق من الاتصال ثم أعد المحاولة.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white)),
                    const SizedBox(height: 4),
                    Text(error ?? '',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 11)),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                          backgroundColor: NoorColors.gold,
                          foregroundColor: NoorColors.midnight),
                      onPressed: start,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('إعادة المحاولة'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (phase != _Phase.done)
                    TextButton(
                        onPressed: skip,
                        child: const Text('تخطي الآن',
                            style: TextStyle(color: Colors.white60))),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
