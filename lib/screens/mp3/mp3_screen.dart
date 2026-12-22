import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/mp3_repository.dart';
import '../../data/quran_repository.dart';
import '../../providers/app_state.dart';
import '../../providers/audio_controller.dart';
import '../../providers/mp3_controller.dart';
import '../../widgets/error_view.dart';

class Mp3Screen extends StatefulWidget {
  const Mp3Screen({super.key});

  @override
  State<Mp3Screen> createState() => _Mp3ScreenState();
}

class _Mp3ScreenState extends State<Mp3Screen> {
  late Future<_Data> _future;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_Data> _load() async {
    final surahs = await context.read<QuranRepository>().surahs();
    final reciters = await context.read<Mp3Repository>().reciters();
    return _Data(surahs, reciters);
  }

  Reciter _chosen(List<Reciter> all) {
    final id = context.read<AppState>().mp3Reciter;
    final mp3 = context.read<Mp3Controller>();
    if (mp3.reciter != null) return mp3.reciter!;
    for (final r in all) {
      if (r.id == id) return r;
    }
    for (final r in all) {
      if (r.name.toLowerCase().contains('afas')) return r;
    }
    return all.first;
  }

  void _play(Reciter r, int surah) {
    context.read<AudioController>().stop(); // stop verse-by-verse audio
    context.read<Mp3Controller>().play(r, surah);
  }

  void _pickReciter(List<Reciter> all, Reciter current) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _ReciterSheet(
        all: all,
        current: current,
        onPick: (r) {
          Navigator.of(ctx).pop();
          context.read<AppState>().setMp3Reciter(r.id);
          final mp3 = context.read<Mp3Controller>();
          final s = mp3.surah;
          setState(() {});
          if (s != null && r.surahs.contains(s)) {
            _play(r, s);
          } else {
            mp3.stop();
          }
          mp3.reciter = r;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('MP3 Quran')),
      body: FutureBuilder<_Data>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || !snap.hasData) {
            return ErrorView(
              message: 'Could not load the recitation list. Check your internet connection.',
              detail: snap.error,
              onRetry: () => setState(() => _future = _load()),
            );
          }
          final data = snap.data!;
          context.select<AppState, int>((s) => s.mp3Reciter);
          final reciter = _chosen(data.reciters);
          final mp3 = context.read<Mp3Controller>();
          final sel = context.select<Mp3Controller, (int?, bool, int?)>(
            (m) => (m.surah, m.playing, m.reciter?.id),
          );
          final q = _query.trim().toLowerCase();
          final list = data.surahs.where((s) {
            return q.isEmpty ||
                s.englishName.toLowerCase().contains(q) ||
                s.name.contains(q) ||
                s.number.toString() == q;
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => _pickReciter(data.reciters, reciter),
                    child: Ink(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: AppTheme.headerGradient,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Image.asset('assets/icons/mp3.webp', width: 54, height: 54),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Reciter',
                                  style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11.5),
                                ),
                                Text(
                                  reciter.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${reciter.surahs.length} Surahs',
                                  style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11.5),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.unfold_more_rounded, color: AppTheme.goldLight),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search Surah',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: cs.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final s = list[i];
                    final available = reciter.surahs.contains(s.number);
                    final isCurrent = sel.$1 == s.number && sel.$3 == reciter.id;
                    return Opacity(
                      opacity: available ? 1 : 0.4,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: AppTheme.card(context, radius: 18, light: true).copyWith(
                          color: isCurrent ? cs.primaryContainer : cs.surface,
                        ),
                        child: Material(color: Colors.transparent, child: ListTile(
                          enabled: available,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          contentPadding: const EdgeInsets.fromLTRB(14, 2, 8, 2),
                          leading: Container(
                            width: 42,
                            height: 42,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: AppTheme.headerGradient,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Text(
                              '${s.number}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          title: Text(s.englishName, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            available ? '${s.ayahCount} verses  |  ${s.revelation}' : 'Not available for this reciter',
                            style: TextStyle(fontSize: 11.5, color: cs.onSurface.withOpacity(0.6)),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                s.name,
                                style: AppTheme.quran(17, color: AppTheme.emerald).copyWith(height: 1.4),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                isCurrent && sel.$2
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_fill_rounded,
                                color: AppTheme.gold,
                                size: 30,
                              ),
                            ],
                          ),
                          onTap: !available
                              ? null
                              : () {
                                  if (isCurrent) {
                                    mp3.toggle();
                                  } else {
                                    _play(reciter, s.number);
                                  }
                                },
                        )),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: _NowPlaying(surahs: _future),
    );
  }
}

class _Data {
  final List<Surah> surahs;
  final List<Reciter> reciters;

  _Data(this.surahs, this.reciters);
}

class _NowPlaying extends StatelessWidget {
  final Future<_Data> surahs;

  const _NowPlaying({required this.surahs});

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = d.inHours;
    return h > 0 ? '$h:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}' : '${two(d.inMinutes)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final mp3 = context.watch<Mp3Controller>();
    if (!mp3.isActive) return const SizedBox.shrink();
    final total = mp3.duration.inMilliseconds;
    final pos = mp3.position.inMilliseconds.clamp(0, total > 0 ? total : 1).toDouble();

    return FutureBuilder<_Data>(
      future: surahs,
      builder: (context, snap) {
        String title = 'Surah ${mp3.surah}';
        if (snap.hasData) {
          for (final s in snap.data!.surahs) {
            if (s.number == mp3.surah) title = s.englishName;
          }
        }
        return Container(
          decoration: BoxDecoration(
            gradient: AppTheme.headerGradient,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 16, offset: const Offset(0, -4)),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 10, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              mp3.error ?? (mp3.reciter?.name ?? ''),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        color: Colors.white,
                        icon: const Icon(Icons.skip_previous_rounded),
                        onPressed: mp3.previous,
                      ),
                      mp3.loading
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                              ),
                            )
                          : IconButton(
                              iconSize: 42,
                              color: AppTheme.goldLight,
                              icon: Icon(
                                mp3.playing
                                    ? Icons.pause_circle_filled_rounded
                                    : Icons.play_circle_fill_rounded,
                              ),
                              onPressed: mp3.toggle,
                            ),
                      IconButton(
                        color: Colors.white,
                        icon: const Icon(Icons.skip_next_rounded),
                        onPressed: mp3.next,
                      ),
                      IconButton(
                        color: Colors.white70,
                        icon: const Icon(Icons.close_rounded),
                        onPressed: mp3.stop,
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(_fmt(mp3.position), style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            activeTrackColor: AppTheme.goldLight,
                            inactiveTrackColor: Colors.white24,
                            thumbColor: AppTheme.goldLight,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                          ),
                          child: Slider(
                            min: 0,
                            max: total > 0 ? total.toDouble() : 1,
                            value: pos,
                            onChanged: total > 0
                                ? (v) => mp3.seek(Duration(milliseconds: v.round()))
                                : null,
                          ),
                        ),
                      ),
                      Text(_fmt(mp3.duration), style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReciterSheet extends StatefulWidget {
  final List<Reciter> all;
  final Reciter current;
  final void Function(Reciter r) onPick;

  const _ReciterSheet({required this.all, required this.current, required this.onPick});

  @override
  State<_ReciterSheet> createState() => _ReciterSheetState();
}

class _ReciterSheetState extends State<_ReciterSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final list = widget.all.where((r) => q.isEmpty || r.name.toLowerCase().contains(q)).toList();
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.72,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search reciter',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    fillColor: cs.surfaceContainerHighest.withOpacity(0.5),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (v) => setState(() => _q = v),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final r = list[i];
                    final selected = r.id == widget.current.id;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: cs.primaryContainer,
                        child: Icon(Icons.person_rounded, color: cs.primary),
                      ),
                      title: Text(r.name),
                      subtitle: Text('${r.surahs.length} Surahs'),
                      trailing: selected ? Icon(Icons.check_circle_rounded, color: cs.primary) : null,
                      onTap: () => widget.onPick(r),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
