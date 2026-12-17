import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/app_state.dart';
import '../../providers/prayer_controller.dart';
import '../../widgets/error_view.dart';
import '../../widgets/pattern_header.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  static const _icons = <String, IconData>{
    'Fajr': Icons.nightlight_round,
    'Sunrise': Icons.wb_twilight_rounded,
    'Dhuhr': Icons.wb_sunny_rounded,
    'Asr': Icons.wb_sunny_outlined,
    'Maghrib': Icons.wb_twilight_rounded,
    'Isha': Icons.dark_mode_rounded,
  };

  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    final pc = context.read<PrayerController>();
    final hanafi = context.read<AppState>().hanafi;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Ask for location here, because the person opened this screen on purpose.
      pc.load(hanafi: hanafi, askPermission: true);
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pc = context.watch<PrayerController>();
    final hanafi = context.read<AppState>().hanafi;
    final cs = Theme.of(context).colorScheme;
    final d = pc.data;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Prayer Times'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => pc.load(hanafi: hanafi, askPermission: true),
          ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (d == null) {
            if (pc.failed) {
              return ErrorView(
                message: 'Could not load prayer times. Check your internet connection.',
                onRetry: () => pc.load(hanafi: hanafi, askPermission: true),
              );
            }
            return const Center(child: CircularProgressIndicator());
          }
          final now = DateTime.now();
          final next = pc.nextPrayer(now)!;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              PatternHeader(
                borderRadius: BorderRadius.circular(24),
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.location_on_rounded, color: AppTheme.goldLight, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${pc.place}  |  ${d.hijri}',
                            style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Next prayer: ${next.name}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      countdown(next.time.difference(now)),
                      style: const TextStyle(
                        color: AppTheme.goldLight,
                        fontSize: 42,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final k in prayerOrder)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: AppTheme.card(context, radius: 18).copyWith(
                    color: k == next.name ? cs.primaryContainer : cs.surface,
                  ),
                  child: ListTile(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: cs.primary.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(_icons[k], color: cs.primary),
                    ),
                    title: Text(k, style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: Text(
                      clock12(d.timings[k]!),
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              Text(
                pc.locationOn
                    ? 'Method: University of Islamic Sciences, Karachi. Check with your local mosque for exact times.'
                    : 'Showing ${pc.place}. Allow location to see times for where you are.',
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
