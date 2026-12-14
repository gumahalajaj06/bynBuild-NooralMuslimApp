import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/hadith_store.dart';
import 'services/notification_service.dart';
import 'services/prayer_service.dart';
import 'services/tafsir_store.dart';
import 'services/quran_store.dart';

class AppState extends ChangeNotifier {
  AppState._(this.prefs) {
    themeMode = ThemeMode.values[prefs.getInt('theme') ?? 0];
    setupDone = prefs.getBool('setupDone') ?? false;
    method = prefs.getString('method') ?? 'umm_al_qura';
    hanafi = prefs.getBool('hanafi') ?? false;
    tasbeehCount = prefs.getInt('tCount') ?? 0;
    tasbeehTarget = prefs.getInt('tTarget') ?? 33;
    dhikrIndex = prefs.getInt('tDhikr') ?? 0;
    lastSurah = prefs.getInt('lastSurah') ?? 1;
    quranFontSize = prefs.getDouble('qFont') ?? 28;
    notifyPrayer = prefs.getBool('notifyPrayer') ?? false;
    bookmarks = (prefs.getStringList('bm') ?? []).toSet();
    favHadith = (prefs.getStringList('fh') ?? []).map(int.parse).toSet();
    preMinutes = prefs.getInt('pre') ?? 0;
    iqamaMinutes = prefs.getInt('iqama') ?? 0;
    tasbeehAll = prefs.getInt('tAll') ?? 0;
    lastPage = prefs.getInt('lastPage') ?? 1;
    final today = _dayKey();
    if (prefs.getString('tDay') == today) {
      todayTotal = prefs.getInt('tToday') ?? 0;
    }
  }

  final SharedPreferences prefs;
  late ThemeMode themeMode;
  late bool setupDone;
  late String method;
  late bool hanafi;
  late int tasbeehCount, tasbeehTarget, dhikrIndex, lastSurah;
  late double quranFontSize;
  late bool notifyPrayer;
  List<Hadith> hadiths = [];
  List<Surah> tafsir = [];
  int todayTotal = 0;
  Set<String> bookmarks = {};
  Set<int> favHadith = {};
  int preMinutes = 0, iqamaMinutes = 0, tasbeehAll = 0, lastPage = 1;
  List<Surah> surahs = [];
  Future<Loc>? _loc;

  static Future<AppState> load() async =>
      AppState._(await SharedPreferences.getInstance());

  static String _dayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  Future<void> loadQuran() async {
    if (await QuranStore.exists()) {
      try {
        surahs = await QuranStore.load();
      } catch (_) {
        surahs = [];
      }
      notifyListeners();
    }
    if (await TafsirStore.exists()) {
      try {
        tafsir = await TafsirStore.load();
      } catch (_) {
        tafsir = [];
      }
      notifyListeners();
    }
    if (await HadithStore.exists()) {
      try {
        hadiths = await HadithStore.load();
      } catch (_) {
        hadiths = [];
      }
      notifyListeners();
    }
  }

  Future<void> reschedulePrayers() async {
    try {
      if (!notifyPrayer) {
        await NotificationService.cancelAll();
        return;
      }
      final loc = await ensureLocation();
      await NotificationService.schedulePrayers(loc, method, hanafi,
          pre: preMinutes, iqama: iqamaMinutes);
    } catch (_) {}
  }

  /// يعيد false إذا رفض المستخدم إذن الإشعارات.
  Future<bool> setNotifyPrayer(bool v) async {
    if (v) {
      final ok = await NotificationService.requestPermission();
      if (!ok) return false;
    }
    notifyPrayer = v;
    await prefs.setBool('notifyPrayer', v);
    notifyListeners();
    await reschedulePrayers();
    return true;
  }

  Future<void> completeSetup() async {
    setupDone = true;
    await prefs.setBool('setupDone', true);
    notifyListeners();
  }

  Future<Loc> ensureLocation({bool refresh = false}) {
    if (refresh) _loc = null;
    return _loc ??= PrayerService.locate();
  }

  void setTheme(ThemeMode m) {
    themeMode = m;
    prefs.setInt('theme', m.index);
    notifyListeners();
  }

  void setMethod(String m) {
    method = m;
    prefs.setString('method', m);
    notifyListeners();
    reschedulePrayers();
  }

  void setHanafi(bool v) {
    hanafi = v;
    prefs.setBool('hanafi', v);
    notifyListeners();
    reschedulePrayers();
  }

  void setLastSurah(int n) {
    lastSurah = n;
    prefs.setInt('lastSurah', n);
  }

  void setQuranFont(double v) {
    quranFontSize = v;
    prefs.setDouble('qFont', v);
    notifyListeners();
  }

  void tasbeehTap() {
    tasbeehCount++;
    todayTotal++;
    tasbeehAll++;
    prefs.setInt('tAll', tasbeehAll);
    prefs.setInt('tCount', tasbeehCount);
    prefs.setInt('tToday', todayTotal);
    prefs.setString('tDay', _dayKey());
    notifyListeners();
  }

  String bmKey(int surah, int ayah) => '$surah:$ayah';
  bool isBookmarked(int surah, int ayah) => bookmarks.contains(bmKey(surah, ayah));

  void toggleBookmark(int surah, int ayah) {
    final k = bmKey(surah, ayah);
    if (!bookmarks.remove(k)) bookmarks.add(k);
    prefs.setStringList('bm', bookmarks.toList());
    notifyListeners();
  }

  void toggleFavHadith(int n) {
    if (!favHadith.remove(n)) favHadith.add(n);
    prefs.setStringList('fh', favHadith.map((e) => '$e').toList());
    notifyListeners();
  }

  void setPre(int m) {
    preMinutes = m;
    prefs.setInt('pre', m);
    notifyListeners();
    reschedulePrayers();
  }

  void setIqama(int m) {
    iqamaMinutes = m;
    prefs.setInt('iqama', m);
    notifyListeners();
    reschedulePrayers();
  }

  void setLastPage(int p) {
    lastPage = p;
    prefs.setInt('lastPage', p);
  }

  /// نسخة احتياطية JSON لكل إعدادات المستخدم وسجله.
  String exportBackup() {
    final m = <String, Object?>{};
    for (final k in prefs.getKeys()) {
      m[k] = prefs.get(k);
    }
    return const JsonEncoder.withIndent('  ').convert({'app': 'noor', 'v': 1, 'data': m});
  }

  /// يعيد عدد المفاتيح المستعادة. يُنصح بإعادة تشغيل التطبيق بعدها.
  Future<int> importBackup(String text) async {
    final j = jsonDecode(text) as Map<String, dynamic>;
    if (j['app'] != 'noor') throw const FormatException('ليست نسخة نُور');
    final data = j['data'] as Map<String, dynamic>;
    var n = 0;
    for (final e in data.entries) {
      final v = e.value;
      if (v is bool) {
        await prefs.setBool(e.key, v);
      } else if (v is int) {
        await prefs.setInt(e.key, v);
      } else if (v is double) {
        await prefs.setDouble(e.key, v);
      } else if (v is String) {
        await prefs.setString(e.key, v);
      } else if (v is List) {
        await prefs.setStringList(e.key, v.map((x) => '$x').toList());
      } else {
        continue;
      }
      n++;
    }
    return n;
  }

  void tasbeehReset() {
    tasbeehCount = 0;
    prefs.setInt('tCount', 0);
    notifyListeners();
  }

  void setDhikr(int i, int target) {
    dhikrIndex = i;
    tasbeehTarget = target;
    tasbeehCount = 0;
    prefs.setInt('tDhikr', i);
    prefs.setInt('tTarget', target);
    prefs.setInt('tCount', 0);
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
