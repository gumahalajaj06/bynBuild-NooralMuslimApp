import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../services/audio_service.dart';
import '../state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets.dart';

class AudioScreen extends StatelessWidget {
  const AudioScreen({super.key});

  String _t(Duration d) =>
      '${ar(d.inMinutes)}:${ar(d.inSeconds % 60).padLeft(2, '٠')}';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final a = NoorAudio.i;
    if (s.surahs.isNotEmpty) a.names = s.surahs.map((e) => e.name).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('التلاوات الصوتية')),
      body: ListenableBuilder(
        listenable: a,
        builder: (context, _) {
          return Column(children: [
            SizedBox(
              height: 48,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: reciters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (c, i) => ChoiceChip(
                  label: Text(reciters[i].name),
                  selected: a.reciter.id == reciters[i].id,
                  onSelected: (_) => a.setReciter(reciters[i]),
                ),
              ),
            ),
            if (a.surah != null) _player(context, s, a),
            if (a.error != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(a.error!,
                    style: const TextStyle(color: Colors.redAccent)),
              ),
            Expanded(
              child: s.surahs.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                            'نزّل نص القرآن أولاً (تبويب القرآن) لتظهر أسماء السور.',
                            textAlign: TextAlign.center),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: 114,
                      itemBuilder: (c, i) {
                        final n = i + 1;
                        final playing = a.surah == n;
                        final dl = a.downloading[n];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: GlassCard(
                            onTap: () => a.play(n),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            child: Row(children: [
                              Text(ar(n),
                                  style: TextStyle(
                                      color: playing
                                          ? NoorColors.gold
                                          : Colors.grey,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(s.surahs[i].name,
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: playing
                                            ? FontWeight.w900
                                            : FontWeight.w600)),
                              ),
                              if (dl != null)
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                      value: dl > 0 ? dl : null,
                                      strokeWidth: 3),
                                )
                              else if (a.downloaded.contains(n))
                                IconButton(
                                  tooltip: 'حذف التنزيل',
                                  icon: const Icon(
                                      Icons.download_done_rounded,
                                      color: Colors.green),
                                  onPressed: () => a.deleteLocal(n),
                                )
                              else
                                IconButton(
                                  tooltip: 'تنزيل للاستماع دون إنترنت',
                                  icon: const Icon(
                                      Icons.download_for_offline_outlined),
                                  onPressed: () => a.download(n),
                                ),
                            ]),
                          ),
                        );
                      },
                    ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _player(BuildContext context, AppState s, NoorAudio a) {
    final name = s.surahs.isEmpty ? 'سورة ${ar(a.surah!)}' : 'سورة ${s.surahs[a.surah! - 1].name}';
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          gradient: noorGradient, borderRadius: BorderRadius.circular(28)),
      child: Column(children: [
        Text(name,
            style: const TextStyle(
                color: NoorColors.gold,
                fontSize: 24,
                fontWeight: FontWeight.w900)),
        Text(a.reciter.name, style: const TextStyle(color: Colors.white70)),
        StreamBuilder<Duration?>(
          stream: a.player.durationStream,
          builder: (c, ds) {
            final dur = ds.data ?? Duration.zero;
            return StreamBuilder<Duration>(
              stream: a.player.positionStream,
              builder: (c, ps) {
                final pos = ps.data ?? Duration.zero;
                final max = dur.inMilliseconds.toDouble();
                final v = pos.inMilliseconds.toDouble().clamp(0.0, max > 0 ? max : 1.0).toDouble();
                return Column(children: [
                  Slider(
                    value: v,
                    max: max > 0 ? max : 1.0,
                    activeColor: NoorColors.gold,
                    inactiveColor: Colors.white24,
                    onChanged: (x) =>
                        a.player.seek(Duration(milliseconds: x.round())),
                  ),
                  Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_t(pos),
                            style: const TextStyle(color: Colors.white70)),
                        Text(_t(dur),
                            style: const TextStyle(color: Colors.white70)),
                      ]),
                ]);
              },
            );
          },
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          PopupMenuButton<double>(
            icon: const Icon(Icons.speed_rounded, color: Colors.white70),
            onSelected: a.player.setSpeed,
            itemBuilder: (c) => const [0.75, 1.0, 1.25, 1.5]
                .map((v) => PopupMenuItem(value: v, child: Text('${v}x')))
                .toList(),
          ),
          IconButton(
            iconSize: 34,
            color: Colors.white,
            icon: const Icon(Icons.skip_next_rounded),
            onPressed: a.next,
          ),
          StreamBuilder<PlayerState>(
            stream: a.player.playerStateStream,
            builder: (c, snap) {
              final playing = snap.data?.playing ?? false;
              return a.loading
                  ? const SizedBox(
                      width: 64,
                      height: 64,
                      child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(
                              color: NoorColors.gold)))
                  : IconButton.filled(
                      iconSize: 40,
                      style: IconButton.styleFrom(
                          backgroundColor: NoorColors.gold,
                          foregroundColor: NoorColors.midnight),
                      icon: Icon(playing
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded),
                      onPressed: a.toggle,
                    );
            },
          ),
          IconButton(
            iconSize: 34,
            color: Colors.white,
            icon: const Icon(Icons.skip_previous_rounded),
            onPressed: a.prev,
          ),
          PopupMenuButton<int>(
            icon: Icon(Icons.bedtime_rounded,
                color: a.sleepAt == null ? Colors.white70 : NoorColors.gold),
            onSelected: (m) => a.setSleep(m == 0 ? null : Duration(minutes: m)),
            itemBuilder: (c) => const [
              PopupMenuItem(value: 15, child: Text('إيقاف بعد ١٥ دقيقة')),
              PopupMenuItem(value: 30, child: Text('إيقاف بعد ٣٠ دقيقة')),
              PopupMenuItem(value: 60, child: Text('إيقاف بعد ساعة')),
              PopupMenuItem(value: 0, child: Text('إلغاء المؤقت')),
            ],
          ),
        ]),
      ]),
    );
  }
}
