import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:path_provider/path_provider.dart';

class Reciter {
  final String id, name;
  const Reciter(this.id, this.name);
}

const reciters = <Reciter>[
  Reciter('ar.alafasy', 'مشاري العفاسي'),
  Reciter('ar.abdurrahmaansudais', 'عبدالرحمن السديس'),
  Reciter('ar.husary', 'محمود خليل الحصري'),
  Reciter('ar.minshawi', 'محمد صديق المنشاوي'),
  Reciter('ar.hudhaify', 'علي الحذيفي'),
];

class NoorAudio extends ChangeNotifier {
  NoorAudio._() {
    player.processingStateStream.listen((s) {
      if (s == ProcessingState.completed) next();
    });
    refreshDownloaded();
  }
  static final NoorAudio i = NoorAudio._();

  final AudioPlayer player = AudioPlayer();
  Reciter reciter = reciters.first;
  int? surah;
  List<String> names = [];
  bool loading = false;
  String? error;
  Set<int> downloaded = {};
  final Map<int, double> downloading = {};
  Timer? _sleep;
  DateTime? sleepAt;

  String titleFor(int n) =>
      names.length >= n ? 'سورة ${names[n - 1]}' : 'سورة $n';

  static String urlFor(Reciter r, int n) =>
      'https://cdn.islamic.network/quran/audio-surah/128/${r.id}/$n.mp3';

  static Future<Directory> _dir(Reciter r) async {
    final d = await getApplicationDocumentsDirectory();
    final dir = Directory('${d.path}/audio/${r.id}');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<void> refreshDownloaded() async {
    final dir = await _dir(reciter);
    final set = <int>{};
    await for (final e in dir.list()) {
      if (e is File && e.path.endsWith('.mp3')) {
        final n = int.tryParse(e.uri.pathSegments.last.replaceAll('.mp3', ''));
        if (n != null) set.add(n);
      }
    }
    downloaded = set;
    notifyListeners();
  }

  Future<void> setReciter(Reciter r) async {
    reciter = r;
    notifyListeners();
    await refreshDownloaded();
  }

  Future<void> play(int n) async {
    loading = true;
    error = null;
    surah = n;
    notifyListeners();
    try {
      final f = File('${(await _dir(reciter)).path}/$n.mp3');
      final tag = MediaItem(
        id: '${reciter.id}-$n',
        title: titleFor(n),
        artist: reciter.name,
        album: 'نُور',
      );
      if (await f.exists()) {
        await player.setAudioSource(
            ProgressiveAudioSource(Uri.file(f.path), tag: tag));
      } else {
        await player.setAudioSource(
            ProgressiveAudioSource(Uri.parse(urlFor(reciter, n)), tag: tag));
      }
      unawaited(player.play());
    } catch (e) {
      error = 'تعذّر التشغيل. تحقق من الاتصال أو نزّل السورة.';
    }
    loading = false;
    notifyListeners();
  }

  void toggle() {
    if (player.playing) {
      player.pause();
    } else {
      player.play();
    }
  }

  Future<void> next() async {
    if (surah != null && surah! < 114) await play(surah! + 1);
  }

  Future<void> prev() async {
    if (surah != null && surah! > 1) await play(surah! - 1);
  }

  Future<void> download(int n) async {
    if (downloading.containsKey(n)) return;
    downloading[n] = 0;
    notifyListeners();
    final client = http.Client();
    try {
      final resp = await client.send(http.Request('GET', Uri.parse(urlFor(reciter, n))));
      if (resp.statusCode != 200) throw Exception('HTTP ${resp.statusCode}');
      final dir = await _dir(reciter);
      final part = File('${dir.path}/$n.part');
      final sink = part.openWrite();
      var got = 0;
      final total = resp.contentLength ?? -1;
      var last = 0.0;
      try {
        await for (final c in resp.stream) {
          sink.add(c);
          got += c.length;
          if (total > 0) {
            final p = got / total;
            if (p - last > 0.02) {
              last = p;
              downloading[n] = p;
              notifyListeners();
            }
          }
        }
      } finally {
        await sink.close();
      }
      if (got < 20000) {
        await part.delete();
        throw Exception('ملف غير صالح');
      }
      await part.rename('${dir.path}/$n.mp3');
      downloaded = {...downloaded, n};
    } catch (e) {
      error = 'فشل تنزيل السورة $n';
    } finally {
      client.close();
      downloading.remove(n);
      notifyListeners();
    }
  }

  Future<void> deleteLocal(int n) async {
    final f = File('${(await _dir(reciter)).path}/$n.mp3');
    if (await f.exists()) await f.delete();
    await refreshDownloaded();
  }

  void setSleep(Duration? d) {
    _sleep?.cancel();
    if (d == null) {
      sleepAt = null;
    } else {
      sleepAt = DateTime.now().add(d);
      _sleep = Timer(d, () {
        player.pause();
        sleepAt = null;
        notifyListeners();
      });
    }
    notifyListeners();
  }
}
