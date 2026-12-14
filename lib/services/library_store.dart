import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class LibraryItem {
  final String title, body, reference;
  const LibraryItem(this.title, this.body, this.reference);
}

class LibraryPack {
  final String id, url, title, license, source;
  final List<LibraryItem> items;
  const LibraryPack({
    required this.id,
    required this.url,
    required this.title,
    required this.license,
    required this.source,
    required this.items,
  });
}

/// يتحقق من الصيغة ويرمي FormatException برسالة عربية عند الخلل.
LibraryPack parsePack(String text, String url) {
  final dynamic j = jsonDecode(text);
  if (j is! Map<String, dynamic>) {
    throw const FormatException('الملف ليس بصيغة حزمة صحيحة');
  }
  String need(String k) {
    final v = j[k];
    if (v is! String || v.trim().isEmpty) {
      throw FormatException('الحقل المطلوب "$k" مفقود');
    }
    return v.trim();
  }

  final items = j['items'];
  if (items is! List || items.isEmpty) {
    throw const FormatException('لا توجد عناصر داخل الحزمة');
  }
  final out = <LibraryItem>[];
  for (final e in items) {
    if (e is! Map<String, dynamic>) continue;
    final t = e['title'], b = e['body'];
    if (t is! String || b is! String || t.trim().isEmpty || b.trim().isEmpty) {
      continue;
    }
    out.add(LibraryItem(t.trim(), b.trim(), (e['reference'] as String?)?.trim() ?? ''));
  }
  if (out.isEmpty) throw const FormatException('لا توجد عناصر صالحة');
  return LibraryPack(
    id: idFor(url),
    url: url,
    title: need('title'),
    license: need('license'),
    source: (j['source'] as String?)?.trim() ?? '',
    items: out,
  );
}

String idFor(String url) => url.hashCode.toUnsigned(32).toRadixString(16);

class LibraryStore {
  static Future<Directory> _dir() async {
    final d = await getApplicationDocumentsDirectory();
    final dir = Directory('${d.path}/library');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static Future<LibraryPack> download(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !uri.hasScheme || !uri.scheme.startsWith('http')) {
      throw const FormatException('الرابط غير صالح');
    }
    final r = await http.get(uri).timeout(const Duration(seconds: 30));
    if (r.statusCode != 200) {
      throw Exception('رمز الخادم ${r.statusCode}');
    }
    final text = utf8.decode(r.bodyBytes);
    final pack = await compute(_parseArgs, [text, url.trim()]);
    final f = File('${(await _dir()).path}/${pack.id}.json');
    await f.writeAsString(jsonEncode({'_url': url.trim(), 'raw': text}));
    return pack;
  }

  static LibraryPack _parseArgs(List<String> a) => parsePack(a[0], a[1]);

  static Future<List<LibraryPack>> loadAll() async {
    final out = <LibraryPack>[];
    await for (final e in (await _dir()).list()) {
      if (e is! File || !e.path.endsWith('.json')) continue;
      try {
        final m = jsonDecode(await e.readAsString()) as Map<String, dynamic>;
        out.add(parsePack(m['raw'] as String, m['_url'] as String));
      } catch (_) {}
    }
    out.sort((a, b) => a.title.compareTo(b.title));
    return out;
  }

  static Future<void> remove(String id) async {
    final f = File('${(await _dir()).path}/$id.json');
    if (await f.exists()) await f.delete();
  }
}
