import 'dart:async';
import 'dart:math';

import 'package:sensors_plus/sensors_plus.dart';

const _kaabaLat = 21.4225;
const _kaabaLng = 39.8262;

/// Direction of the Kaaba from a place, in degrees clockwise from true North.
double qiblaBearing(double lat, double lng) {
  final p1 = lat * pi / 180;
  final p2 = _kaabaLat * pi / 180;
  final dl = (_kaabaLng - lng) * pi / 180;
  final y = sin(dl) * cos(p2);
  final x = cos(p1) * sin(p2) - sin(p1) * cos(p2) * cos(dl);
  return (atan2(y, x) * 180 / pi + 360) % 360;
}

List<double> _smooth(List<double>? prev, List<double> cur) {
  if (prev == null) return cur;
  return [for (var i = 0; i < 3; i++) prev[i] + 0.15 * (cur[i] - prev[i])];
}

/// Compass heading of the top of the phone, degrees clockwise from magnetic
/// North (0..360). Works best with the phone held flat.
Stream<double> headingStream() {
  late StreamController<double> controller;
  StreamSubscription<AccelerometerEvent>? accSub;
  StreamSubscription<MagnetometerEvent>? magSub;
  List<double>? acc;
  List<double>? mag;

  controller = StreamController<double>(
    onListen: () {
      accSub = accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
          .listen((e) => acc = _smooth(acc, [e.x, e.y, e.z]), onError: controller.addError);
      magSub = magnetometerEventStream(samplingPeriod: SensorInterval.uiInterval).listen(
        (e) {
          mag = _smooth(mag, [e.x, e.y, e.z]);
          final h = _heading(acc, mag);
          if (h != null) controller.add(h);
        },
        onError: controller.addError,
      );
    },
    onCancel: () {
      accSub?.cancel();
      magSub?.cancel();
    },
  );
  return controller.stream;
}

double? _heading(List<double>? a, List<double>? m) {
  if (a == null || m == null) return null;
  // East = magnetic x gravity.
  var hx = m[1] * a[2] - m[2] * a[1];
  var hy = m[2] * a[0] - m[0] * a[2];
  var hz = m[0] * a[1] - m[1] * a[0];
  final nh = sqrt(hx * hx + hy * hy + hz * hz);
  final na = sqrt(a[0] * a[0] + a[1] * a[1] + a[2] * a[2]);
  if (nh < 0.1 || na < 0.1) return null;
  hx /= nh;
  hy /= nh;
  hz /= nh;
  final ax = a[0] / na;
  final ay = a[1] / na;
  final az = a[2] / na;
  // North = gravity x East. Only the y component is needed.
  final northY = az * hx - ax * hz;
  final azimuth = atan2(hy, northY);
  return (azimuth * 180 / pi + 360) % 360;
}
