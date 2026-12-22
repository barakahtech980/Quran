import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../core/clock.dart';
import '../core/constants.dart';

const prayerOrder = ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

String prayerIconAsset(String name) => 'assets/icons/p_${name.toLowerCase()}.webp';

class PrayerTimesData {
  final Map<String, String> timings;
  final String hijri;
  final DateTime date;

  const PrayerTimesData({
    required this.timings,
    required this.hijri,
    required this.date,
  });
}

String clock12(String hhmm) {
  final p = hhmm.split(':');
  final h = int.parse(p[0]);
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${p[1]} ${h >= 12 ? 'PM' : 'AM'}';
}

String countdown(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}

/// Prayer times for the current place, shared by the home and prayer screens.
class PrayerController extends ChangeNotifier {
  PrayerTimesData? data;
  bool loading = false;
  bool failed = false;

  /// True when the times use the phone's location (not the default city).
  bool locationOn = false;

  String get place => locationOn ? 'Your location' : '${AppConstants.defaultPlace} (default)';

  Future<void> load({required bool hanafi, bool askPermission = false}) async {
    if (loading) return;
    loading = true;
    failed = false;
    notifyListeners();

    var lat = AppConstants.defaultLat;
    var lng = AppConstants.defaultLng;
    locationOn = false;
    try {
      if (await Geolocator.isLocationServiceEnabled()) {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied && askPermission) {
          perm = await Geolocator.requestPermission();
        }
        if (perm == LocationPermission.whileInUse || perm == LocationPermission.always) {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: Duration(seconds: 10),
            ),
          );
          lat = pos.latitude;
          lng = pos.longitude;
          locationOn = true;
        }
      }
    } catch (_) {
      // Fall back to the default city.
    }

    try {
      // method 1 = University of Islamic Sciences, Karachi. school 1 = Hanafi.
      final url = Uri.parse(
        '${AppConstants.prayerApi}?latitude=$lat&longitude=$lng&method=1&school=${hanafi ? 1 : 0}',
      );
      final res = await http.get(url).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) throw Exception('Server error ${res.statusCode}');
      final d = jsonDecode(utf8.decode(res.bodyBytes))['data'];
      final t = d['timings'] as Map<String, dynamic>;
      final hj = d['date']['hijri'];
      data = PrayerTimesData(
        timings: {for (final k in prayerOrder) k: (t[k] as String).substring(0, 5)},
        hijri: '${hj['day']} ${hj['month']['en']} ${hj['year']} AH',
        date: DateTime.now(),
      );
    } catch (_) {
      failed = data == null;
    }
    loading = false;
    notifyListeners();
  }

  /// Reload when a new day has started.
  void ensureFresh({required bool hanafi}) {
    final d = data;
    if (d != null && d.date.day != DateTime.now().day && !loading) {
      load(hanafi: hanafi);
    }
  }

  ({String name, DateTime time})? nextPrayer(DateTime now) {
    final d = data;
    if (d == null) return null;
    DateTime at(String hhmm, DateTime day) {
      final p = hhmm.split(':');
      return DateTime(day.year, day.month, day.day, int.parse(p[0]), int.parse(p[1]));
    }

    for (final k in prayerOrder) {
      final t = at(d.timings[k]!, now);
      if (t.isAfter(now)) return (name: k, time: t);
    }
    final tomorrow = now.add(const Duration(days: 1));
    return (name: 'Fajr', time: at(d.timings['Fajr']!, tomorrow));
  }

  String gregorian() => DateFormat('EEEE, d MMMM y').format(AppClock.now());
}
