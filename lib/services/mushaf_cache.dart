import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../mushaf_config.dart';

class MushafCache {
  static bool get configured => kMushafPageUrl.contains('{page}');

  static Future<File> _file(int page) async {
    final d = await getApplicationDocumentsDirectory();
    final dir = Directory('${d.path}/mushaf');
    if (!await dir.exists()) await dir.create(recursive: true);
    return File('${dir.path}/$page.img');
  }

  static Future<bool> has(int page) async => (await _file(page)).exists();

  /// يعيد الملف المحلي، وينزّل الصفحة إن لم تكن موجودة. يرمي استثناء عند الفشل.
  static Future<File> get(int page) async {
    final f = await _file(page);
    if (await f.exists()) return f;
    if (!configured) throw Exception('مصدر الصور غير مضبوط');
    final r = await http
        .get(Uri.parse(kMushafPageUrl.replaceAll('{page}', '$page')))
        .timeout(const Duration(seconds: 30));
    if (r.statusCode != 200 || r.bodyBytes.length < 2000) {
      throw Exception('تعذّر تنزيل الصفحة $page');
    }
    final part = File('${f.path}.part');
    await part.writeAsBytes(r.bodyBytes);
    await part.rename(f.path);
    return f;
  }

  static Future<int> downloadedCount() async {
    final d = await getApplicationDocumentsDirectory();
    final dir = Directory('${d.path}/mushaf');
    if (!await dir.exists()) return 0;
    return dir.listSync().where((e) => e.path.endsWith('.img')).length;
  }

  static Future<void> clear() async {
    final d = await getApplicationDocumentsDirectory();
    final dir = Directory('${d.path}/mushaf');
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
