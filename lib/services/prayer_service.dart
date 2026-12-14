import 'package:adhan/adhan.dart';
import 'package:geolocator/geolocator.dart';

class Loc {
  final double lat, lng;
  final bool fallback;
  const Loc(this.lat, this.lng, this.fallback);
}

class PrayerEntry {
  final String name;
  final DateTime time;
  const PrayerEntry(this.name, this.time);
}

class PrayerDay {
  final List<PrayerEntry> today;
  final DateTime tomorrowFajr;
  const PrayerDay(this.today, this.tomorrowFajr);
}

class PrayerService {
  static const meccaLat = 21.4225;
  static const meccaLng = 39.8262;

  static const methods = <String, String>{
    'umm_al_qura': 'أم القرى',
    'muslim_world_league': 'رابطة العالم الإسلامي',
    'egyptian': 'الهيئة المصرية العامة للمساحة',
    'karachi': 'جامعة العلوم الإسلامية - كراتشي',
    'north_america': 'ISNA - أمريكا الشمالية',
  };

  static Future<Loc> locate() async {
    const fb = Loc(meccaLat, meccaLng, true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return fb;
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) {
        p = await Geolocator.requestPermission();
      }
      if (p == LocationPermission.denied ||
          p == LocationPermission.deniedForever) {
        return fb;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return Loc(pos.latitude, pos.longitude, false);
    } catch (_) {
      return fb;
    }
  }

  static CalculationParameters _params(String method, bool hanafi) {
    CalculationMethod m;
    switch (method) {
      case 'muslim_world_league':
        m = CalculationMethod.muslim_world_league;
        break;
      case 'egyptian':
        m = CalculationMethod.egyptian;
        break;
      case 'karachi':
        m = CalculationMethod.karachi;
        break;
      case 'north_america':
        m = CalculationMethod.north_america;
        break;
      default:
        m = CalculationMethod.umm_al_qura;
    }
    final p = m.getParameters();
    p.madhab = hanafi ? Madhab.hanafi : Madhab.shafi;
    return p;
  }

  static PrayerDay compute(Loc loc, String method, bool hanafi,
      {DateTime? date}) {
    final coords = Coordinates(loc.lat, loc.lng);
    final params = _params(method, hanafi);
    final d = date ?? DateTime.now();
    final pt = PrayerTimes(coords, DateComponents.from(d), params);
    final next = PrayerTimes(
        coords, DateComponents.from(d.add(const Duration(days: 1))), params);
    DateTime t(dynamic x) => (x as DateTime).toLocal();
    return PrayerDay([
      PrayerEntry('الفجر', t(pt.fajr)),
      PrayerEntry('الشروق', t(pt.sunrise)),
      PrayerEntry('الظهر', t(pt.dhuhr)),
      PrayerEntry('العصر', t(pt.asr)),
      PrayerEntry('المغرب', t(pt.maghrib)),
      PrayerEntry('العشاء', t(pt.isha)),
    ], t(next.fajr));
  }

  static double qiblaBearing(Loc loc) =>
      Qibla(Coordinates(loc.lat, loc.lng)).direction;

  static double distanceToMeccaKm(Loc loc) =>
      Geolocator.distanceBetween(loc.lat, loc.lng, meccaLat, meccaLng) / 1000;
}
