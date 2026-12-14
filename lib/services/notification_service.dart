import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../adhan_flag.dart';
import 'prayer_service.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    // نجدول لحظات مطلقة (غير متكررة) فيكفي UTC، ولا حاجة لإضافة تحديد المنطقة الزمنية.
    tz.setLocalLocation(tz.UTC);
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
        const InitializationSettings(android: android, iOS: ios));
    _ready = true;
  }

  static Future<bool> requestPermission() async {
    await init();
    final a = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final androidOk = await a?.requestNotificationsPermission();
    final i = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    final iosOk =
        await i?.requestPermissions(alert: true, badge: true, sound: true);
    return androidOk ?? iosOk ?? true;
  }

  static Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }

  static NotificationDetails _details({required bool adhan}) {
    final useAdhan = adhan && kHasAdhanSound;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        useAdhan ? 'prayer_adhan' : 'prayer_reminders',
        useAdhan ? 'مواقيت الصلاة' : 'تذكيرات الصلاة',
        channelDescription: 'تنبيهات الصلاة',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        sound: useAdhan
            ? const RawResourceAndroidNotificationSound('adhan')
            : null,
      ),
      iOS: const DarwinNotificationDetails(presentSound: true),
    );
  }

  /// يجدول الأيام السبعة القادمة. pre: دقائق قبل الصلاة، iqama: دقائق بعد الأذان.
  static Future<int> schedulePrayers(Loc loc, String method, bool hanafi,
      {int pre = 0, int iqama = 0}) async {
    await init();
    await _plugin.cancelAll();
    final now = DateTime.now();
    var count = 0;
    for (var d = 0; d < 7; d++) {
      final day = PrayerService.compute(loc, method, hanafi,
          date: now.add(Duration(days: d)));
      for (var i = 0; i < day.today.length; i++) {
        final p = day.today[i];
        if (p.name == 'الشروق') continue;
        final id = d * 10 + i;
        if (p.time.isAfter(now)) {
          await _schedule(id, 'حان الآن وقت صلاة ${p.name}', 'حيَّ على الصلاة',
              p.time, _details(adhan: true));
          count++;
        }
        if (pre > 0) {
          final t = p.time.subtract(Duration(minutes: pre));
          if (t.isAfter(now)) {
            await _schedule(100 + id, 'اقترب وقت صلاة ${p.name}',
                'بقي $pre دقيقة', t, _details(adhan: false));
            count++;
          }
        }
        if (iqama > 0) {
          final t = p.time.add(Duration(minutes: iqama));
          if (t.isAfter(now)) {
            await _schedule(200 + id, 'إقامة الصلاة',
                'حان وقت إقامة صلاة ${p.name}', t, _details(adhan: false));
            count++;
          }
        }
      }
    }
    return count;
  }

  static Future<void> _schedule(int id, String title, String body,
      DateTime time, NotificationDetails details) async {
    final when = tz.TZDateTime.from(time, tz.UTC);
    try {
      await _zoned(id, title, body, when, details,
          AndroidScheduleMode.exactAllowWhileIdle);
    } catch (_) {
      await _zoned(id, title, body, when, details,
          AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  static Future<void> _zoned(int id, String title, String body,
      tz.TZDateTime when, NotificationDetails details, AndroidScheduleMode mode) {
    return _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      details,
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}
