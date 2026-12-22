import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/quran_info.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/quran_repository.dart';
import '../../providers/app_state.dart';
import '../../providers/audio_controller.dart';
import '../../providers/mp3_controller.dart';
import '../../widgets/error_view.dart';
import '../../widgets/player_bar.dart';

/// Page-by-page Quran reader (604 pages). Swipe left for the next page.
class MushafScreen extends StatefulWidget {
  final int initialPage;

  /// Start playing this Surah from its first verse when the screen opens.
  final int? playSurah;

  const MushafScreen({super.key, this.initialPage = 1, this.playSurah});

  @override
  State<MushafScreen> createState() => _MushafScreenState();
}

class _MushafScreenState extends State<MushafScreen> {
  late final PageController _pc;
  late int _page;
  bool _translation = false;
  String _surahLabel = '';

  late AudioController _audio;
  late Mp3Controller _mp3;
  late AppState _state;
  late QuranRepository _repo;
  bool _bound = false;
  List<Surah> _surahs = [];

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage.clamp(1, AppConstants.totalPages).toInt();
    _pc = PageController(initialPage: _page - 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_bound) return;
    _bound = true;
    _audio = context.read<AudioController>();
    _mp3 = context.read<Mp3Controller>();
    _state = context.read<AppState>();
    _repo = context.read<QuranRepository>();
    _audio.onQueueEnd = _onQueueEnd;
    _audio.addListener(_onAudio);
    _prefetchAround(_page);
    _repo.surahs().then((s) {
      if (!mounted) return;
      _surahs = s;
      _remember(_page);
    }, onError: (_) {});
    if (widget.playSurah != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _playPage(_page, startSurah: widget.playSurah);
      });
    }
  }

  @override
  void dispose() {
    _audio.removeListener(_onAudio);
    if (_audio.onQueueEnd == _onQueueEnd) _audio.onQueueEnd = null;
    final audio = _audio;
    // Run after the screen is gone, so listeners are not notified mid-teardown.
    Future.microtask(audio.stop);
    _pc.dispose();
    super.dispose();
  }

  // Remember where the person stopped reading.
  void _remember(int page, {Ayah? first}) {
    if (first != null) {
      _state.setLastRead(page, first.surahNumber, first.surahEnglish, first.surahName);
      return;
    }
    final n = surahForPage(page);
    if (_surahs.length >= n) {
      final s = _surahs[n - 1];
      _state.setLastRead(page, n, s.englishName, s.name);
    }
  }

  void _onLoaded(int page, List<Ayah> ayahs) {
    if (ayahs.isEmpty) return;
    if (page == _page) {
      setState(() => _surahLabel = ayahs.first.surahEnglish);
      _remember(page, first: ayahs.first);
    }
  }

  void _onPageChanged(int i) {
    final page = i + 1;
    if (_state.vibrate) HapticFeedback.selectionClick();
    setState(() {
      _page = page;
      _surahLabel = '';
    });
    _remember(page);
    _prefetchAround(page);
  }

  // Load the neighbouring pages in the background so the next swipe is instant.
  void _prefetchAround(int page) {
    _repo.prefetch(page + 1);
    _repo.prefetch(page - 1);
    _repo.prefetch(page + 2);
  }

  void _goToPage(int page) {
    if (!_pc.hasClients) return;
    _pc.animateToPage(
      page - 1,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  // Keep the page in view while the recitation moves on.
  void _onAudio() {
    if (_audio.isPlaying && _mp3.isActive) _mp3.stop();
    final cur = _audio.current;
    if (cur == null || cur.page == _page) return;
    _goToPage(cur.page);
  }

  void _onQueueEnd() {
    final next = (_audio.current?.page ?? _page) + 1;
    if (next > AppConstants.totalPages) {
      _audio.stop();
      return;
    }
    _goToPage(next);
    _playPage(next);
  }

  Future<void> _playPage(int page, {int? startSurah}) async {
    try {
      final ayahs = await _repo.pageAyahs(page);
      if (!mounted || ayahs.isEmpty) return;
      var index = 0;
      if (startSurah != null) {
        final i = ayahs.indexWhere((a) => a.surahNumber == startSurah && a.number == 1);
        if (i >= 0) index = i;
      }
      _audio.playFrom(ayahs, index);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(const SnackBar(content: Text('Could not load this page. Check your internet.')));
    }
  }

  void _openAyah(List<Ayah> ayahs, Ayah a) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => _AyahSheet(
        ayah: a,
        onPlay: () {
          Navigator.of(ctx).pop();
          _audio.playFrom(ayahs, ayahs.indexOf(a));
        },
      ),
    );
  }

  void _gotoDialog() {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) {
        void go() {
          final n = int.tryParse(controller.text.trim());
          if (n == null || n < 1 || n > AppConstants.totalPages) return;
          Navigator.of(ctx).pop();
          _goToPage(n);
        }

        return AlertDialog(
          title: const Text('Go to page'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              hintText: 'Enter a page number (1 - 604)',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => go(),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            FilledButton(onPressed: go, child: const Text('Go')),
          ],
        );
      },
    ).then((_) => controller.dispose());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _surahLabel.isEmpty ? 'Quran' : _surahLabel,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
            ),
            Text(
              'Page $_page  |  Para ${juzForPage(_page)}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w400,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _translation ? 'Mushaf view' : 'Translation view',
            icon: Icon(_translation ? Icons.menu_book_rounded : Icons.translate_rounded),
            onPressed: () => setState(() => _translation = !_translation),
          ),
          IconButton(
            tooltip: 'Go to page',
            icon: const Icon(Icons.find_in_page_rounded),
            onPressed: _gotoDialog,
          ),
        ],
      ),
      body: PageView.builder(
        reverse: true,
        controller: _pc,
        itemCount: AppConstants.totalPages,
        onPageChanged: _onPageChanged,
        itemBuilder: (context, i) => _MushafPage(
          key: ValueKey(i),
          page: i + 1,
          translation: _translation,
          onLoaded: _onLoaded,
          onTapAyah: _openAyah,
        ),
      ),
      floatingActionButton: Consumer<AudioController>(
        builder: (context, a, _) => a.isActive
            ? const SizedBox.shrink()
            : FloatingActionButton(
                backgroundColor: AppTheme.emerald,
                foregroundColor: Colors.white,
                onPressed: () => _playPage(_page),
                child: const Icon(Icons.play_arrow_rounded, size: 32),
              ),
      ),
      bottomNavigationBar: const PlayerBar(),
    );
  }
}

// ---------------------------------------------------------------------------

class _MushafPage extends StatefulWidget {
  final int page;
  final bool translation;
  final void Function(int page, List<Ayah> ayahs) onLoaded;
  final void Function(List<Ayah> ayahs, Ayah ayah) onTapAyah;

  const _MushafPage({
    super.key,
    required this.page,
    required this.translation,
    required this.onLoaded,
    required this.onTapAyah,
  });

  @override
  State<_MushafPage> createState() => _MushafPageState();
}

class _MushafPageState extends State<_MushafPage> {
  late Future<List<Ayah>> _future;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<QuranRepository>().pageAyahs(widget.page);
    _future.then((a) {
      if (mounted) widget.onLoaded(widget.page, a);
    }, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Ayah>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError || !snap.hasData) {
          return ErrorView(
            message:
                'Could not load page ${widget.page}. Check your internet connection. Pages you open are saved for offline use.',
            onRetry: () => setState(_load),
            detail: snap.error,
          );
        }
        final ayahs = snap.data!;
        return widget.translation
            ? _TranslationList(
                ayahs: ayahs,
                onPlay: (i) => context.read<AudioController>().playFrom(ayahs, i),
              )
            : _PaperPage(
                page: widget.page,
                ayahs: ayahs,
                onTapAyah: (a) => widget.onTapAyah(ayahs, a),
              );
      },
    );
  }
}

class _PaperPage extends StatefulWidget {
  final int page;
  final List<Ayah> ayahs;
  final void Function(Ayah ayah) onTapAyah;

  const _PaperPage({required this.page, required this.ayahs, required this.onTapAyah});

  @override
  State<_PaperPage> createState() => _PaperPageState();
}

class _PaperPageState extends State<_PaperPage> {
  final List<TapGestureRecognizer> _recs = [];

  void _clear() {
    for (final r in _recs) {
      r.dispose();
    }
    _recs.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fontSize = context.select<AppState, double>((s) => s.arabicSize);
    final fontStyle = context.select<AppState, int>((s) => s.fontStyle);
    final current = context.select<AudioController, int?>((a) => a.currentGlobal);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final paper = dark ? const Color(0xFF111E19) : const Color(0xFFFFFCF3);
    final ink = dark ? const Color(0xFFF1E8CF) : const Color(0xFF1B1B1B);
    final style = AppTheme.quran(fontSize, color: ink, style: fontStyle);

    _clear();
    final children = <Widget>[];
    var spans = <InlineSpan>[];
    void flush() {
      if (spans.isEmpty) return;
      children.add(
        Text.rich(
          TextSpan(style: style, children: List<InlineSpan>.of(spans)),
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
        ),
      );
      spans = <InlineSpan>[];
    }

    for (final a in widget.ayahs) {
      if (a.number == 1) {
        flush();
        children.add(_SurahBanner(ayah: a));
      }
      final rec = TapGestureRecognizer()..onTap = () => widget.onTapAyah(a);
      _recs.add(rec);
      spans.add(
        TextSpan(
          text: '${a.arabic} ',
          recognizer: rec,
          style: current == a.global
              ? TextStyle(backgroundColor: AppTheme.gold.withOpacity(0.30))
              : null,
        ),
      );
      spans.add(
        TextSpan(
          text: '\uFD3F${arabicDigits(a.number)}\uFD3E ',
          style: TextStyle(color: AppTheme.gold, fontSize: fontSize * 0.8),
        ),
      );
    }
    flush();

    final first = widget.ayahs.first;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.gold, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(dark ? 0.4 : 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppTheme.emerald.withOpacity(0.55), width: 1),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Para ${juzForPage(widget.page)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.emerald.withOpacity(0.9),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    first.surahName,
                    style: AppTheme.quran(15, color: AppTheme.emerald).copyWith(height: 1.4),
                  ),
                ],
              ),
            ),
            const Divider(height: 10, indent: 12, endIndent: 12),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              ),
            ),
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.gold, width: 1.5),
              ),
              child: Text(
                arabicDigits(widget.page),
                style: AppTheme.quran(15, color: AppTheme.emerald).copyWith(height: 1.3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SurahBanner extends StatelessWidget {
  final Ayah ayah;

  const _SurahBanner({required this.ayah});

  @override
  Widget build(BuildContext context) {
    final showBismillah = ayah.surahNumber != 1 && ayah.surahNumber != 9;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      decoration: BoxDecoration(
        gradient: AppTheme.headerGradient,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.gold, width: 1.5),
      ),
      child: Column(
        children: [
          Text(
            ayah.surahName,
            style: AppTheme.quran(26, color: AppTheme.goldLight).copyWith(height: 1.6),
          ),
          if (showBismillah)
            Text(
              AppConstants.bismillah,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: AppTheme.quran(22, color: Colors.white).copyWith(height: 1.7),
            ),
        ],
      ),
    );
  }
}

class _TranslationList extends StatefulWidget {
  final List<Ayah> ayahs;
  final void Function(int index) onPlay;

  const _TranslationList({required this.ayahs, required this.onPlay});

  @override
  State<_TranslationList> createState() => _TranslationListState();
}

class _TranslationListState extends State<_TranslationList> {
  late final Future<Map<int, PageTranslation>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<QuranRepository>().pageTranslations(widget.ayahs.first.page);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<int, PageTranslation>>(
      future: _future,
      builder: (context, snap) {
        final tr = snap.data;
        final ayahs = tr == null
            ? widget.ayahs
            : [for (final a in widget.ayahs) a.withTranslation(tr[a.global])];
        return Column(
          children: [
            if (tr == null && !snap.hasError) const LinearProgressIndicator(minHeight: 2),
            if (snap.hasError)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'Translation needs an internet connection.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            Expanded(child: _buildList(context, ayahs)),
          ],
        );
      },
    );
  }

  Widget _buildList(BuildContext context, List<Ayah> ayahs) {
    final settings = context.select<AppState, (double, int, bool, bool, int)>(
      (s) => (s.arabicSize, s.fontStyle, s.showUrdu, s.showEnglish, s.bookmarkRev),
    );
    final state = context.read<AppState>();
    final onPlay = widget.onPlay;
    final current = context.select<AudioController, int?>((a) => a.currentGlobal);
    final playing = context.select<AudioController, bool>((a) => a.isPlaying);
    final cs = Theme.of(context).colorScheme;
    final neither = !settings.$3 && !settings.$4;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      itemCount: ayahs.length,
      itemBuilder: (context, i) {
        final a = ayahs[i];
        final isCurrent = current == a.global;
        final bookmarked = state.isBookmarked(a.surahNumber, a.number);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (a.number == 1) _SurahBanner(ayah: a),
            Container(
              margin: const EdgeInsets.symmetric(vertical: 5),
              padding: const EdgeInsets.fromLTRB(14, 8, 8, 14),
              decoration: AppTheme.card(context, radius: 18).copyWith(
                color: isCurrent ? cs.primaryContainer : cs.surface,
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
                        child: Text('${a.number}', style: const TextStyle(fontSize: 12)),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: Icon(
                          isCurrent && playing
                              ? Icons.pause_circle_rounded
                              : Icons.play_circle_rounded,
                        ),
                        onPressed: () {
                          if (isCurrent) {
                            context.read<AudioController>().togglePlay();
                          } else {
                            onPlay(i);
                          }
                        },
                      ),
                      IconButton(
                        icon: Icon(
                          bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                        ),
                        onPressed: () => state.toggleBookmark(
                          a.surahNumber,
                          a.number,
                          a.surahEnglish,
                          a.page,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy_rounded),
                        onPressed: () => _copy(context, a, state),
                      ),
                    ],
                  ),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      a.arabic,
                      textAlign: TextAlign.right,
                      style: AppTheme.quran(settings.$1, style: settings.$2),
                    ),
                  ),
                  if (settings.$3 || neither) ...[
                    const SizedBox(height: 8),
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        a.urdu,
                        textAlign: TextAlign.right,
                        style: AppTheme.urdu(settings.$1 * 0.62),
                      ),
                    ),
                  ],
                  if (settings.$4 || neither) ...[
                    const SizedBox(height: 8),
                    Text(a.english, style: const TextStyle(fontSize: 13.5, height: 1.5)),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  void _copy(BuildContext context, Ayah a, AppState state) {
    final text = StringBuffer(a.arabic);
    if (state.showUrdu) text.write('\n\n${a.urdu}');
    if (state.showEnglish) text.write('\n\n${a.english}');
    text.write('\n\n(${a.surahEnglish} ${a.surahNumber}:${a.number})');
    Clipboard.setData(ClipboardData(text: text.toString()));
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(const SnackBar(content: Text('Copied')));
  }
}

class _AyahSheet extends StatefulWidget {
  final Ayah ayah;
  final VoidCallback onPlay;

  const _AyahSheet({required this.ayah, required this.onPlay});

  @override
  State<_AyahSheet> createState() => _AyahSheetState();
}

class _AyahSheetState extends State<_AyahSheet> {
  late final Future<Map<int, PageTranslation>> _future;

  @override
  void initState() {
    super.initState();
    _future = context.read<QuranRepository>().pageTranslations(widget.ayah.page);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<int, PageTranslation>>(
      future: _future,
      builder: (context, snap) => _body(
        context,
        widget.ayah.withTranslation(snap.data?[widget.ayah.global]),
        loading: snap.data == null && !snap.hasError,
      ),
    );
  }

  Widget _body(BuildContext context, Ayah ayah, {required bool loading}) {
    final state = context.watch<AppState>();
    final bookmarked = state.isBookmarked(ayah.surahNumber, ayah.number);
    final neither = !state.showUrdu && !state.showEnglish;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (loading) const LinearProgressIndicator(minHeight: 2),
            Text(
              '${ayah.surahEnglish}  ${ayah.surahNumber}:${ayah.number}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                ayah.arabic,
                textAlign: TextAlign.center,
                style: AppTheme.quran(24, style: state.fontStyle),
              ),
            ),
            if (state.showUrdu || neither) ...[
              const SizedBox(height: 6),
              Directionality(
                textDirection: TextDirection.rtl,
                child: Text(
                  ayah.urdu,
                  textAlign: TextAlign.center,
                  style: AppTheme.urdu(16),
                ),
              ),
            ],
            if (state.showEnglish || neither) ...[
              const SizedBox(height: 6),
              Text(ayah.english, textAlign: TextAlign.center, style: const TextStyle(height: 1.5)),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: widget.onPlay,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Play'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => state.toggleBookmark(
                      ayah.surahNumber,
                      ayah.number,
                      ayah.surahEnglish,
                      ayah.page,
                    ),
                    icon: Icon(bookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded),
                    label: Text(bookmarked ? 'Saved' : 'Bookmark'),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.outlined(
                  tooltip: 'Copy',
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () {
                    final text = StringBuffer(ayah.arabic);
                    if (state.showUrdu) text.write('\n\n${ayah.urdu}');
                    if (state.showEnglish) text.write('\n\n${ayah.english}');
                    text.write('\n\n(${ayah.surahEnglish} ${ayah.surahNumber}:${ayah.number})');
                    Clipboard.setData(ClipboardData(text: text.toString()));
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
