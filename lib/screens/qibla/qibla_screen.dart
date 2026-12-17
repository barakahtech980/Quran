import 'dart:math';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/theme.dart';
import '../../data/compass.dart';
import '../../widgets/error_view.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  late Future<double> _bearing = _init();

  Future<double> _init() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw Exception('Location is off');
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) {
      p = await Geolocator.requestPermission();
    }
    if (p != LocationPermission.whileInUse && p != LocationPermission.always) {
      throw Exception('Permission denied');
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return qiblaBearing(pos.latitude, pos.longitude);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Qibla')),
      body: FutureBuilder<double>(
        future: _bearing,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || !snap.hasData) {
            return ErrorView(
              message: 'Location is needed to find the Qibla. Turn on location and allow access.',
              onRetry: () => setState(() => _bearing = _init()),
            );
          }
          return _Compass(bearing: snap.data!);
        },
      ),
    );
  }
}

class _Compass extends StatefulWidget {
  final double bearing;

  const _Compass({required this.bearing});

  @override
  State<_Compass> createState() => _CompassState();
}

class _CompassState extends State<_Compass> {
  late final Stream<double> _heading = headingStream();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return StreamBuilder<double>(
      stream: _heading,
      builder: (context, s) {
        if (s.hasError) {
          return const ErrorView(
            message: 'The compass sensor is not available on this device.',
            onRetry: _noop,
          );
        }
        if (!s.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final heading = s.data!;
        final diff = ((widget.bearing - heading + 540) % 360) - 180;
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
                      angle: -heading * pi / 180,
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
                      angle: diff * pi / 180,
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
              Text('Qibla is ${widget.bearing.toStringAsFixed(0)}\u00B0 from North'),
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
      },
    );
  }
}

void _noop() {}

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
