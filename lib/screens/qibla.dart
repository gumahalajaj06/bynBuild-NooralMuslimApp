import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import '../services/prayer_service.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});
  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  Loc? loc;
  double? bearing;
  double? km;
  bool aligned = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (loc == null) _load();
  }

  Future<void> _load() async {
    final l = await AppScope.of(context).ensureLocation();
    if (!mounted) return;
    setState(() {
      loc = l;
      bearing = PrayerService.qiblaBearing(l);
      km = PrayerService.distanceToMeccaKm(l);
    });
  }

  @override
  Widget build(BuildContext context) {
    final stream = FlutterCompass.events;
    return Scaffold(
      appBar: AppBar(title: const Text('اتجاه القبلة')),
      body: bearing == null
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                if (loc!.fallback)
                  const GlassCard(
                    child: Text(
                        'تعذّر تحديد موقعك (فعّل الموقع وامنح الإذن). النتيجة الحالية محسوبة من مكة المكرمة نفسها ولا تصلح للاتجاه.'),
                  ),
                const SizedBox(height: 12),
                Expanded(
                  child: stream == null
                      ? const Center(
                          child: Text('جهازك لا يدعم حساس البوصلة'))
                      : StreamBuilder<CompassEvent>(
                          stream: stream,
                          builder: (c, snap) {
                            final h = snap.data?.heading;
                            if (h == null) {
                              return const Center(
                                  child: Text('بانتظار قراءة الحساس…'));
                            }
                            final diff = ((bearing! - h + 540) % 360) - 180;
                            final ok = diff.abs() < 3;
                            if (ok && !aligned) {
                              aligned = true;
                              HapticFeedback.mediumImpact();
                            } else if (!ok) {
                              aligned = false;
                            }
                            return Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 280,
                                    height: 280,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: NoorColors.gold,
                                          width: ok ? 6 : 2),
                                      boxShadow: ok
                                          ? [
                                              BoxShadow(
                                                  color: NoorColors.gold
                                                      .withOpacity(0.5),
                                                  blurRadius: 40)
                                            ]
                                          : null,
                                    ),
                                    child: Transform.rotate(
                                      angle: (bearing! - h) * math.pi / 180,
                                      child: const Icon(
                                          Icons.navigation_rounded,
                                          size: 190,
                                          color: NoorColors.gold),
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Text(
                                      ok
                                          ? 'أنت في اتجاه القبلة ✓'
                                          : 'أدر الجهاز حتى يشير السهم للأعلى',
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800)),
                                ]);
                          },
                        ),
                ),
                GlassCard(
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(children: [
                          Text('${ar(bearing!.round())}°',
                              style: const TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.w900)),
                          const Text('زاوية القبلة'),
                        ]),
                        Column(children: [
                          Text('${ar(km!.round())} كم',
                              style: const TextStyle(
                                  fontSize: 22, fontWeight: FontWeight.w900)),
                          const Text('المسافة إلى مكة'),
                        ]),
                      ]),
                ),
                const SizedBox(height: 8),
                const Text('عايِر البوصلة بتحريك الجهاز على شكل ٨، وابتعد عن المعادن.',
                    style: TextStyle(color: Colors.grey, fontSize: 11)),
              ]),
            ),
    );
  }
}
