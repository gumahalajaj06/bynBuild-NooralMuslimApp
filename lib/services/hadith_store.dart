import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class Hadith {
  final int number;
  final String text;
  const Hadith(this.number, this.text);
}

List<Hadith> parseHadith(String text) {
  final j = jsonDecode(text) as Map<String, dynamic>;
  return (j['hadiths'] as List).map((e) {
    final m = e as Map<String, dynamic>;
    return Hadith((m['hadithnumber'] as num).toInt(), m['text'] as String);
  }).toList();
}

/// الأربعون النووية - المصدر: github.com/fawazahmed0/hadith-api (ترخيص Unlicense).
class HadithStore {
  static const url =
      'https://raw.githubusercontent.com/fawazahmed0/hadith-api/1/editions/ara-nawawi.json';
  static const sourceName = 'fawazahmed0/hadith-api (Unlicense)';

  static Future<File> file() async {
    final d = await getApplicationDocumentsDirectory();
    return File('${d.path}/hadith_nawawi.json');
  }

  static Future<bool> exists() async => (await file()).exists();

  static Future<void> download(
      void Function(int got, int total) onProgress) async {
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
        await for (final c in resp.stream) {
          sink.add(c);
          got += c.length;
          onProgress(got, total);
        }
      } finally {
        await sink.close();
      }
      final list = await compute(parseHadith, await part.readAsString());
      if (list.length < 40) {
        await part.delete();
        throw Exception('بيانات الأحاديث غير مكتملة');
      }
      if (await f.exists()) await f.delete();
      await part.rename(f.path);
    } finally {
      client.close();
    }
  }

  static Future<List<Hadith>> load() async {
    final f = await file();
    return compute(parseHadith, await f.readAsString());
  }
}
