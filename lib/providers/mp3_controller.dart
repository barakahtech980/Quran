import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/mp3_repository.dart';

/// Plays a full Surah recitation (MP3) for the chosen reciter.
class Mp3Controller extends ChangeNotifier {
  AudioPlayer? _p;

  Reciter? reciter;
  int? surah;
  bool loading = false;
  bool playing = false;
  String? error;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;

  final List<StreamSubscription<dynamic>> _subs = [];

  AudioPlayer get _player => _p ??= _create();

  AudioPlayer _create() {
    final p = AudioPlayer();
    _subs.add(p.positionStream.listen((v) {
      // The player reports the position many times a second; twice a second is enough.
      if ((v.inMilliseconds - position.inMilliseconds).abs() >= 500 || v == Duration.zero) {
        position = v;
        notifyListeners();
      }
    }));
    _subs.add(p.durationStream.listen((d) {
      duration = d ?? Duration.zero;
      notifyListeners();
    }));
    _subs.add(p.playerStateStream.listen((s) {
      playing = s.playing;
      if (s.processingState == ProcessingState.completed) next();
      notifyListeners();
    }));
    return p;
  }

  /// Shows a fixed "now playing" state without playing anything (store screenshots).
  void showSample(Reciter r, int surahNumber, Duration pos, Duration total) {
    reciter = r;
    surah = surahNumber;
    position = pos;
    duration = total;
    playing = true;
    notifyListeners();
  }

  bool get isActive => surah != null;

  Future<void> play(Reciter r, int n) async {
    reciter = r;
    surah = n;
    loading = true;
    error = null;
    position = Duration.zero;
    duration = Duration.zero;
    notifyListeners();
    try {
      await _player.setUrl(r.urlFor(n));
      loading = false;
      notifyListeners();
      unawaited(_player.play());
    } catch (_) {
      loading = false;
      error = 'Could not play this recitation. Check your internet connection.';
      notifyListeners();
    }
  }

  Future<void> toggle() async {
    if (surah == null) return;
    if (_player.playing) {
      await _player.pause();
    } else {
      unawaited(_player.play());
    }
  }

  Future<void> seek(Duration d) => _player.seek(d);

  Future<void> next() async {
    final r = reciter;
    final s = surah;
    if (r == null || s == null) return;
    final later = r.surahs.where((x) => x > s).toList()..sort();
    if (later.isEmpty) {
      await stop();
    } else {
      await play(r, later.first);
    }
  }

  Future<void> previous() async {
    final r = reciter;
    final s = surah;
    if (r == null || s == null) return;
    if (position > const Duration(seconds: 5)) {
      await _player.seek(Duration.zero);
      return;
    }
    final before = r.surahs.where((x) => x < s).toList()..sort();
    if (before.isNotEmpty) await play(r, before.last);
  }

  Future<void> stop() async {
    await _p?.stop();
    surah = null;
    loading = false;
    playing = false;
    position = Duration.zero;
    duration = Duration.zero;
    notifyListeners();
  }

  bool _disposed = false;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final s in _subs) {
      s.cancel();
    }
    _p?.dispose();
    super.dispose();
  }
}
