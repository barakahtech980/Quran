/// The app's "now". It is only replaced when the store screenshots are made,
/// so that every screenshot shows the same date and time.
class AppClock {
  static DateTime Function() _now = DateTime.now;

  static DateTime now() => _now();

  static void override(DateTime Function()? f) {
    _now = f ?? DateTime.now;
  }
}
