import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_qiblah/flutter_qiblah.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/theme.dart';
import '../../widgets/error_view.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  late Future<bool> _permission = _check();

  Future<bool> _check() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      var p = await Geolocator.checkPermission();
      if (p == LocationPermission.denied) {
        p = await Geolocator.requestPermission();
      }
      return p == LocationPermission.whileInUse || p == LocationPermission.always;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Qibla')),
      body: FutureBuilder<bool>(
        future: _permission,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.data != true) {
            return ErrorView(
              message: 'Location is needed to find the Qibla. Turn on location and allow access.',
              onRetry: () => setState(() => _permission = _check()),
            );
          }
          return StreamBuilder<QiblahDirection>(
            stream: FlutterQiblah.qiblahStream,
            builder: (context, s) {
              if (s.hasError) {
                return ErrorView(
                  message: 'The compass sensor is not available on this device.',
                  onRetry: () => setState(() => _permission = _check()),
                );
              }
              if (!s.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return _Compass(q: s.data!);
            },
          );
        },
      ),
    );
  }
}

class _Compass extends StatelessWidget {
  final QiblahDirection q;

  const _Compass({required this.q});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final diff = ((q.qiblah + 540) % 360) - 180;
    final aligned = diff.abs() < 4;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 290,
            height: 290,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Dial that keeps North pointing north.
                Transform.rotate(
                  angle: q.direction * (pi / 180) * -1,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: cs.outlineVariant, width: 3),
                      color: cs.surface,
                    ),
                    child: const Stack(
                      children: [
                        Align(alignment: Alignment.topCenter, child: _Mark('N')),
                        Align(alignment: Alignment.centerRight, child: _Mark('E')),
                        Align(alignment: Alignment.bottomCenter, child: _Mark('S')),
                        Align(alignment: Alignment.centerLeft, child: _Mark('W')),
                      ],
                    ),
                  ),
                ),
                // Arrow that points to the Qibla.
                Transform.rotate(
                  angle: q.qiblah * (pi / 180) * -1,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.navigation_rounded,
                        size: 120,
                        color: aligned ? AppTheme.green : AppTheme.gold,
                      ),
                      const SizedBox(height: 120),
                    ],
                  ),
                ),
                const Icon(Icons.circle, size: 14),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            aligned ? 'You are facing the Qibla' : 'Turn until the arrow points up',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: aligned ? AppTheme.green : null,
                ),
          ),
          const SizedBox(height: 8),
          Text('Qibla ${q.offset.toStringAsFixed(0)}\u00B0 from North'),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Hold the phone flat and away from metal or magnets. Move it in a figure 8 if the compass is off.',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  final String text;

  const _Mark(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
    );
  }
}
