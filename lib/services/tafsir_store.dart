import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'quran_store.dart';

/// التفسير الميسر (ar.muyassar) من AlQuran Cloud - نفس بنية نص القرآن.
class TafsirStore {
  static const url = 'https://api.alquran.cloud/v1/quran/ar.muyassar';

  static Future<File> file() async {
    final d = await getApplicationDocumentsDirectory();
    return File('${d.path}/tafsir_muyassar.json');
  }

  static Future<bool> exists() async => (await file()).exists();

  static Future<void> delete() async {
    final f = await file();
    if (await f.exists()) await f.delete();
  }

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
      final list = await compute(parseQuran, await part.readAsString());
      if (list.length != 114) {
        await part.delete();
        throw Exception('بيانات التفسير غير مكتملة');
      }
      if (await f.exists()) await f.delete();
      await part.rename(f.path);
    } finally {
      client.close();
    }
  }

  static Future<List<Surah>> load() async {
    final f = await file();
    return compute(parseQuran, await f.readAsString());
  }
}
