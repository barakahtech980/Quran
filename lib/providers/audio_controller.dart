import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../core/constants.dart';
import '../data/models.dart';

/// Plays a list of verses one after another (Mishary Alafasy).
class AudioController extends ChangeNotifier {
  AudioPlayer? _p;
  List<Ayah> _queue = [];
  int? _index;
  bool _loading = false;
  String? error;

  /// Called when the last verse of the queue ends (the reader then loads
  /// the next page and keeps playing).
  VoidCallback? onQueueEnd;

  StreamSubscription<ProcessingState>? _stateSub;
  StreamSubscription<bool>? _playingSub;

  AudioPlayer get _player => _p ??= _create();

  AudioPlayer _create() {
    final p = AudioPlayer();
    _stateSub = p.processingStateStream.listen((s) {
      if (s == ProcessingState.completed) next();
    });
    _playingSub = p.playingStream.listen((_) => notifyListeners());
    return p;
  }

  Ayah? get current =>
      (_index == null || _index! >= _queue.length) ? null : _queue[_index!];
  int? get currentGlobal => current?.global;
  bool get isActive => _index != null;
  bool get isPlaying => _p?.playing ?? false;
  bool get isLoading => _loading;

  Future<void> playFrom(List<Ayah> ayahs, int index) async {
    _queue = ayahs;
    await _load(index);
  }

  Future<void> _load(int i) async {
    if (i >= _queue.length) {
      final cb = onQueueEnd;
      if (cb != null) {
        cb();
      } else {
        await stop();
      }
      return;
    }
    if (i < 0) i = 0;
    _index = i;
    _loading = true;
    error = null;
    notifyListeners();
    try {
      await _player.setUrl('${AppConstants.audioBase}/${_queue[i].global}.mp3');
      _loading = false;
      notifyListeners();
      unawaited(_player.play());
    } catch (_) {
      _loading = false;
      error = 'Could not play audio. Check your internet connection.';
      notifyListeners();
    }
  }

  Future<void> togglePlay() async {
    if (_index == null) return;
    if (_player.playing) {
      await _player.pause();
    } else {
      unawaited(_player.play());
    }
  }

  Future<void> next() => _load((_index ?? -1) + 1);

  Future<void> previous() => _load((_index ?? 1) - 1);

  Future<void> stop() async {
    await _p?.stop();
    _index = null;
    _loading = false;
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
    _stateSub?.cancel();
    _playingSub?.cancel();
    _p?.dispose();
    super.dispose();
  }
}
