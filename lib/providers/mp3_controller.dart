import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../data/mp3_repository.dart';

/// Plays a full Surah recitation (MP3) for the chosen reciter.
class Mp3Controller extends ChangeNotifier {
  final AudioPlayer _player = AudioPlayer();

  Reciter? reciter;
  int? surah;
  bool loading = false;
  bool playing = false;
  String? error;
  Duration position = Duration.zero;
  Duration duration = Duration.zero;

  final List<StreamSubscription<dynamic>> _subs = [];

  Mp3Controller() {
    _subs.add(_player.positionStream.listen((p) {
      position = p;
      notifyListeners();
    }));
    _subs.add(_player.durationStream.listen((d) {
      duration = d ?? Duration.zero;
      notifyListeners();
    }));
    _subs.add(_player.playerStateStream.listen((s) {
      playing = s.playing;
      if (s.processingState == ProcessingState.completed) next();
      notifyListeners();
    }));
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
    await _player.stop();
    surah = null;
    loading = false;
    playing = false;
    position = Duration.zero;
    duration = Duration.zero;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }
}
