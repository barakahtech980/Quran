import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/quran_repository.dart';
import '../../providers/app_state.dart';
import '../../widgets/error_view.dart';
import 'reader_screen.dart';

class QuranHome extends StatelessWidget {
  const QuranHome({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppConstants.shortName),
          bottom: const TabBar(
            tabs: [Tab(text: 'Surah'), Tab(text: 'Para (Juz)')],
          ),
        ),
        body: const TabBarView(children: [SurahList(), JuzList()]),
      ),
    );
  }
}

class SurahList extends StatefulWidget {
  const SurahList({super.key});

  @override
  State<SurahList> createState() => _SurahListState();
}

class _SurahListState extends State<SurahList> with AutomaticKeepAliveClientMixin {
  late Future<List<Surah>> _future;
  String _query = '';

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _future = context.read<QuranRepository>().surahs();
  }

  void _retry() {
    setState(() => _future = context.read<QuranRepository>().surahs());
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<List<Surah>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError || !snap.hasData) {
          return ErrorView(
            message: 'Could not load the Surah list. Check your internet connection.',
            onRetry: _retry,
          );
        }
        final q = _query.trim().toLowerCase();
        final list = snap.data!.where((s) {
          return q.isEmpty ||
              s.englishName.toLowerCase().contains(q) ||
              s.translation.toLowerCase().contains(q) ||
              s.name.contains(q) ||
              s.number.toString() == q;
        }).toList();

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
          itemCount: list.length + 2,
          itemBuilder: (context, i) {
            if (i == 0) return const _HeaderCard();
            if (i == 1) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search Surah by name or number',
                    prefixIcon: const Icon(Icons.search_rounded),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              );
            }
            return _SurahTile(surah: list[i - 2]);
          },
        );
      },
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final h = HijriCalendar.now();
    final hasLast = s.lastSurah > 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [AppTheme.deepGreen, AppTheme.green],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${h.hDay} ${h.longMonthName} ${h.hYear} AH',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 6),
          Text(
            hasLast ? 'Continue reading' : 'Start reading',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasLast ? '${s.lastSurahName}, Ayah ${s.lastAyah}' : 'Begin with Al-Fatihah',
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.gold,
              foregroundColor: Colors.black,
            ),
            onPressed: () => hasLast
                ? ReaderScreen.openSurah(
                    context,
                    s.lastSurah,
                    s.lastSurahName,
                    ayah: s.lastAyah,
                  )
                : ReaderScreen.openSurah(context, 1, 'Al-Faatiha'),
            child: Text(hasLast ? 'Continue' : 'Open Al-Fatihah'),
          ),
        ],
      ),
    );
  }
}

class _SurahTile extends StatelessWidget {
  final Surah surah;

  const _SurahTile({required this.surah});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: cs.primaryContainer,
        foregroundColor: cs.onPrimaryContainer,
        child: Text('${surah.number}', style: const TextStyle(fontSize: 13)),
      ),
      title: Text(surah.englishName, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(
        '${surah.translation}  |  ${surah.ayahCount} verses  |  ${surah.revelation}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(surah.name, style: AppTheme.arabic(22).copyWith(height: 1.4)),
      onTap: () => ReaderScreen.openSurah(context, surah.number, surah.englishName),
    );
  }
}

class JuzList extends StatelessWidget {
  const JuzList({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      itemCount: 30,
      itemBuilder: (context, i) {
        final n = i + 1;
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: cs.primaryContainer,
            foregroundColor: cs.onPrimaryContainer,
            child: Text('$n', style: const TextStyle(fontSize: 13)),
          ),
          title: Text('Para $n', style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('Juz $n of 30'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ReaderScreen(
                title: 'Para $n',
                loader: (repo) => repo.juzAyahs(n),
              ),
            ),
          ),
        );
      },
    );
  }
}
