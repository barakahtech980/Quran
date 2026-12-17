import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../providers/app_state.dart';
import '../../widgets/error_view.dart';

class PrayerTimesData {
  final Map<String, String> timings;
  final String place;
  final String hijri;
  final DateTime loadedOn;

  const PrayerTimesData({
    required this.timings,
    required this.place,
    required this.hijri,
    required this.loadedOn,
  });
}

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const _order = ['Fajr', 'Sunrise', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];
  static const _icons = <String, IconData>{
    'Fajr': Icons.nightlight_round,
    'Sunrise': Icons.wb_twilight_rounded,
    'Dhuhr': Icons.wb_sunny_rounded,
    'Asr': Icons.wb_sunny_outlined,
    'Maghrib': Icons.wb_twilight_rounded,
    'Isha': Icons.dark_mode_rounded,
  };

  late Future<PrayerTimesData> _future;
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _future = _load();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _reload() {
    setState(() => _future = _load());
  }

  Future<PrayerTimesData> _load() async {
    final hanafi = context.read<AppState>().hanafi;
    var lat = AppConstants.defaultLat;
    var lng = AppConstants.defaultLng;
    var place = '${AppConstants.defaultPlace} (default)';

    try {
      if (await Geolocator.isLocationServiceEnabled()) {
        var perm = await Geolocator.checkPermission();
        if (perm == LocationPermission.denied) {
          perm = await Geolocator.requestPermission();
        }
        if (perm == LocationPermission.whileInUse || perm == LocationPermission.always) {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: Duration(seconds: 12),
            ),
          );
          lat = pos.latitude;
          lng = pos.longitude;
          place = 'Your location';
        }
      }
    } catch (_) {
      // Fall back to the default city.
    }

    // method 1 = University of Islamic Sciences, Karachi. school 1 = Hanafi.
    final url = Uri.parse(
      '${AppConstants.prayerApi}?latitude=$lat&longitude=$lng&method=1&school=${hanafi ? 1 : 0}',
    );
    final res = await http.get(url).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) throw Exception('Server error ${res.statusCode}');
    final data = jsonDecode(utf8.decode(res.bodyBytes))['data'];
    final t = data['timings'] as Map<String, dynamic>;
    final hj = data['date']['hijri'];

    return PrayerTimesData(
      timings: {for (final k in _order) k: (t[k] as String).substring(0, 5)},
      place: place,
      hijri: '${hj['day']} ${hj['month']['en']} ${hj['year']} AH',
      loadedOn: DateTime.now(),
    );
  }

  DateTime _at(String hhmm, DateTime day) {
    final p = hhmm.split(':');
    return DateTime(day.year, day.month, day.day, int.parse(p[0]), int.parse(p[1]));
  }

  ({String name, DateTime time}) _next(PrayerTimesData d) {
    for (final k in _order) {
      final t = _at(d.timings[k]!, _now);
      if (t.isAfter(_now)) return (name: k, time: t);
    }
    final tomorrow = _now.add(const Duration(days: 1));
    return (name: 'Fajr', time: _at(d.timings['Fajr']!, tomorrow));
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  String _clock(String hhmm) {
    final p = hhmm.split(':');
    final h = int.parse(p[0]);
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${p[1]} ${h >= 12 ? 'PM' : 'AM'}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer times'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _reload,
          ),
        ],
      ),
      body: FutureBuilder<PrayerTimesData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || !snap.hasData) {
            return ErrorView(
              message: 'Could not load prayer times. Check your internet connection.',
              onRetry: _reload,
            );
          }
          final d = snap.data!;
          // A new day started while the app was open.
          if (d.loadedOn.day != _now.day) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _reload();
            });
          }
          final next = _next(d);
          final left = next.time.difference(_now);
          final cs = Theme.of(context).colorScheme;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [AppTheme.deepGreen, AppTheme.green],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${d.place}  |  ${d.hijri}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Next: ${next.name}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _fmt(left),
                      style: const TextStyle(
                        color: AppTheme.gold,
                        fontSize: 40,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final k in _order)
                Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: k == next.name ? cs.primaryContainer : cs.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cs.outlineVariant),
                  ),
                  child: ListTile(
                    leading: Icon(_icons[k], color: cs.primary),
                    title: Text(k, style: const TextStyle(fontWeight: FontWeight.w700)),
                    trailing: Text(
                      _clock(d.timings[k]!),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                'Method: University of Islamic Sciences, Karachi. Check with your local mosque for exact times.',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }
}
