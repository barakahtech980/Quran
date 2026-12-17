import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/quran_repository.dart';
import '../../providers/app_state.dart';
import '../../providers/audio_controller.dart';
import '../../widgets/error_view.dart';

class ReaderScreen extends StatefulWidget {
  final String title;
  final Future<List<Ayah>> Function(QuranRepository repo) loader;

  /// Verse number to scroll to (Surah mode).
  final int initialAyah;

  const ReaderScreen({
    super.key,
    required this.title,
    required this.loader,
    this.initialAyah = 1,
  });

  static Future<void> openSurah(
    BuildContext context,
    int number,
    String title, {
    int ayah = 1,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReaderScreen(
          title: title,
          initialAyah: ayah,
          loader: (repo) => repo.surahAyahs(number),
        ),
      ),
    );
  }

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _Entry {
  final Ayah ayah;
  final bool header;

  const _Entry(this.ayah, {this.header = false});
}

class _ReaderScreenState extends State<ReaderScreen> {
  late Future<List<Ayah>> _future;
  final ItemScrollController _scroll = ItemScrollController();
  final ItemPositionsListener _positions = ItemPositionsListener.create();

  List<Ayah> _ayahs = [];
  List<_Entry> _entries = [];
  final Map<int, int> _indexByGlobal = {};

  late AudioController _audio;
  late AppState _state;
  bool _bound = false;
  int _lastScrolled = -1;
  Ayah? _visible;

  @override
  void initState() {
    super.initState();
    _future = widget.loader(context.read<QuranRepository>());
    _positions.itemPositions.addListener(_trackVisible);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_bound) {
      _audio = context.read<AudioController>();
      _state = context.read<AppState>();
      _audio.addListener(_onAudio);
      _bound = true;
    }
  }

  @override
  void dispose() {
    _positions.itemPositions.removeListener(_trackVisible);
    _audio.removeListener(_onAudio);
    final audio = _audio;
    final state = _state;
    final v = _visible;
    // Run after the screen is gone, so listeners are not notified mid-teardown.
    Future.microtask(() {
      audio.stop();
      if (v != null) state.setLastRead(v.surahNumber, v.number, v.surahEnglish);
    });
    super.dispose();
  }

  void _setAyahs(List<Ayah> ayahs) {
    _ayahs = ayahs;
    _entries = [];
    _indexByGlobal.clear();
    for (var i = 0; i < ayahs.length; i++) {
      final a = ayahs[i];
      _indexByGlobal[a.global] = i;
      if (a.number == 1) _entries.add(_Entry(a, header: true));
      _entries.add(_Entry(a));
    }
  }

  int _initialIndex() {
    if (widget.initialAyah <= 1) return 0;
    final i = _entries.indexWhere((e) => !e.header && e.ayah.number == widget.initialAyah);
    return i < 0 ? 0 : i;
  }

  void _trackVisible() {
    final pos = _positions.itemPositions.value;
    if (pos.isEmpty || _entries.isEmpty) return;
    int? top;
    for (final p in pos) {
      if (p.itemTrailingEdge > 0.05 && (top == null || p.index < top)) {
        top = p.index;
      }
    }
    if (top == null || top >= _entries.length) return;
    _visible = _entries[top].ayah;
  }

  void _onAudio() {
    final g = _audio.currentGlobal;
    if (g == null || _entries.isEmpty) return;
    final idx = _entries.indexWhere((e) => !e.header && e.ayah.global == g);
    if (idx >= 0 && idx != _lastScrolled && _scroll.isAttached) {
      _lastScrolled = idx;
      _scroll.scrollTo(
        index: idx,
        alignment: 0.1,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
      final a = _entries[idx].ayah;
      _state.setLastRead(a.surahNumber, a.number, a.surahEnglish);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: FutureBuilder<List<Ayah>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || !snap.hasData) {
            return ErrorView(
              message:
                  'Could not load this text. Check your internet connection. It is saved on your phone after the first load.',
              onRetry: () => setState(() {
                _future = widget.loader(context.read<QuranRepository>());
              }),
            );
          }
          if (!identical(_ayahs, snap.data)) _setAyahs(snap.data!);

          return ScrollablePositionedList.builder(
            itemScrollController: _scroll,
            itemPositionsListener: _positions,
            initialScrollIndex: _initialIndex(),
            itemCount: _entries.length,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
            itemBuilder: (context, i) {
              final e = _entries[i];
              if (e.header) return _SurahHeader(ayah: e.ayah);
              return _AyahTile(
                ayah: e.ayah,
                ayahs: _ayahs,
                index: _indexByGlobal[e.ayah.global] ?? 0,
              );
            },
          );
        },
      ),
      bottomNavigationBar: const _PlayerBar(),
    );
  }
}

class _SurahHeader extends StatelessWidget {
  final Ayah ayah;

  const _SurahHeader({required this.ayah});

  @override
  Widget build(BuildContext context) {
    final showBismillah = ayah.surahNumber != 1 && ayah.surahNumber != 9;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [AppTheme.deepGreen, AppTheme.green],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          Text(
            ayah.surahName,
            style: AppTheme.arabic(32, color: AppTheme.gold).copyWith(height: 1.5),
          ),
          Text(
            ayah.surahEnglish,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (showBismillah) ...[
            const SizedBox(height: 8),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                AppConstants.bismillah,
                textAlign: TextAlign.center,
                style: AppTheme.arabic(26, color: Colors.white).copyWith(height: 1.8),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AyahTile extends StatelessWidget {
  final Ayah ayah;
  final List<Ayah> ayahs;
  final int index;

  const _AyahTile({required this.ayah, required this.ayahs, required this.index});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isCurrent = context.select<AudioController, bool>(
      (a) => a.currentGlobal == ayah.global,
    );
    final isPlaying = context.select<AudioController, bool>(
      (a) => a.currentGlobal == ayah.global && a.isPlaying,
    );
    final bookmarked = state.isBookmarked(ayah.surahNumber, ayah.number);
    final cs = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: isCurrent ? cs.primaryContainer : cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
                child: Text('${ayah.number}', style: const TextStyle(fontSize: 12)),
              ),
              const Spacer(),
              IconButton(
                tooltip: isPlaying ? 'Pause' : 'Play',
                icon: Icon(isPlaying ? Icons.pause_circle_rounded : Icons.play_circle_rounded),
                onPressed: () {
                  final audio = context.read<AudioController>();
                  if (isCurrent) {
                    audio.togglePlay();
                  } else {
                    audio.playFrom(ayahs, index);
                    state.setLastRead(ayah.surahNumber, ayah.number, ayah.surahEnglish);
                  }
                },
              ),
              IconButton(
                tooltip: 'Bookmark',
                icon: Icon(bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded),
                onPressed: () =>
                    state.toggleBookmark(ayah.surahNumber, ayah.number, ayah.surahEnglish),
              ),
              IconButton(
                tooltip: 'Copy',
                icon: const Icon(Icons.copy_rounded),
                onPressed: () {
                  final text = StringBuffer(ayah.arabic);
                  if (state.showUrdu) text.write('\n\n${ayah.urdu}');
                  if (state.showEnglish) text.write('\n\n${ayah.english}');
                  text.write('\n\n(${ayah.surahEnglish} ${ayah.surahNumber}:${ayah.number})');
                  Clipboard.setData(ClipboardData(text: text.toString()));
                  ScaffoldMessenger.of(context)
                    ..clearSnackBars()
                    ..showSnackBar(const SnackBar(content: Text('Copied')));
                },
              ),
            ],
          ),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              ayah.arabic,
              textAlign: TextAlign.right,
              style: AppTheme.arabic(state.arabicSize),
            ),
          ),
          if (state.showUrdu) ...[
            const SizedBox(height: 8),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                ayah.urdu,
                textAlign: TextAlign.right,
                style: AppTheme.urdu(state.arabicSize * 0.62),
              ),
            ),
          ],
          if (state.showEnglish) ...[
            const SizedBox(height: 8),
            Text(ayah.english, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class _PlayerBar extends StatelessWidget {
  const _PlayerBar();

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AudioController>();
    if (!a.isActive) return const SizedBox.shrink();
    final cur = a.current!;
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: cs.primaryContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${cur.surahEnglish}, Ayah ${cur.number}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      a.error ?? 'Mishary Alafasy',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.skip_previous_rounded),
                onPressed: a.previous,
              ),
              a.isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                    )
                  : IconButton(
                      iconSize: 40,
                      icon: Icon(
                        a.isPlaying
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_fill_rounded,
                      ),
                      onPressed: a.togglePlay,
                    ),
              IconButton(
                icon: const Icon(Icons.skip_next_rounded),
                onPressed: a.next,
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: a.stop,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
