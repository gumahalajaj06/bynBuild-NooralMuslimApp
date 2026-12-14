import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class Ayah {
  final int number, page, juz;
  final String text;
  const Ayah(this.number, this.text, this.page, this.juz);
}

class Surah {
  final int number;
  final String name, englishName, revelationType;
  final List<Ayah> ayahs;
  const Surah({
    required this.number,
    required this.name,
    required this.englishName,
    required this.revelationType,
    required this.ayahs,
  });
  String get typeAr => revelationType == 'Meccan' ? 'مكية' : 'مدنية';
}

List<Surah> parseQuran(String text) {
  final j = jsonDecode(text) as Map<String, dynamic>;
  final list = (j['data'] as Map<String, dynamic>)['surahs'] as List;
  return list.map((s) {
    final m = s as Map<String, dynamic>;
    return Surah(
      number: m['number'] as int,
      name: m['name'] as String,
      englishName: m['englishName'] as String,
      revelationType: m['revelationType'] as String,
      ayahs: (m['ayahs'] as List).map((a) {
        final x = a as Map<String, dynamic>;
        return Ayah(x['numberInSurah'] as int, x['text'] as String,
            x['page'] as int, x['juz'] as int);
      }).toList(),
    );
  }).toList();
}

class QuranStore {
  static const url = 'https://api.alquran.cloud/v1/quran/quran-uthmani';

  static Future<File> file() async {
    final d = await getApplicationDocumentsDirectory();
    return File('${d.path}/quran_uthmani.json');
  }

  static Future<bool> exists() async => (await file()).exists();

  static Future<int> sizeBytes() async {
    final f = await file();
    return await f.exists() ? await f.length() : 0;
  }

  static Future<void> delete() async {
    final f = await file();
    if (await f.exists()) await f.delete();
  }

  /// تنزيل حقيقي مع تحقق: لا يُعتمد الملف إلا بعد التأكد من 114 سورة.
  static Future<void> download(void Function(int got, int total) onProgress) async {
    final client = http.Client();
    try {
      final resp = await client
          .send(http.Request('GET', Uri.parse(url)))
          .timeout(const Duration(seconds: 30));
      if (resp.statusCode != 200) {
        throw Exception('رمز الخادم ${resp.statusCode}');
      }
      final f = await file();
      final part = File('${f.path}.part');
      final sink = part.openWrite();
      var got = 0;
      final total = resp.contentLength ?? -1;
      try {
        await for (final chunk in resp.stream) {
          sink.add(chunk);
          got += chunk.length;
          onProgress(got, total);
        }
      } finally {
        await sink.close();
      }
      final text = await part.readAsString();
      final surahs = await compute(parseQuran, text);
      if (surahs.length != 114) {
        await part.delete();
        throw Exception('البيانات غير مكتملة');
      }
      if (await f.exists()) await f.delete();
      await part.rename(f.path);
    } finally {
      client.close();
    }
  }

  static Future<List<Surah>> load() async {
    final f = await file();
    final text = await f.readAsString();
    return compute(parseQuran, text);
  }
}
