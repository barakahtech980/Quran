import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/quran_info.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/quran_repository.dart';
import '../../widgets/error_view.dart';
import 'mushaf_screen.dart';

class SurahIndexScreen extends StatefulWidget {
  const SurahIndexScreen({super.key});

  @override
  State<SurahIndexScreen> createState() => _SurahIndexScreenState();
}

class _SurahIndexScreenState extends State<SurahIndexScreen> {
  late Future<List<Surah>> _future;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = context.read<QuranRepository>().surahs();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Surah Index')),
      body: FutureBuilder<List<Surah>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || !snap.hasData) {
            return ErrorView(
              message: 'Could not load the Surah list. Check your internet connection.',
              onRetry: () => setState(() {
                _future = context.read<QuranRepository>().surahs();
              }),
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

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search Surah by name or number',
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
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final s = list[i];
                    final page = surahStartPages[s.number - 1];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: AppTheme.card(context, radius: 18, light: true),
                      child: Material(color: Colors.transparent, child: ListTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        contentPadding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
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
                        title: Text(
                          s.englishName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          '${s.ayahCount} verses  |  Page $page',
                          style: TextStyle(fontSize: 11.5, color: cs.onSurface.withOpacity(0.6)),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              s.name,
                              style: AppTheme.quran(17, color: AppTheme.emerald).copyWith(height: 1.4),
                            ),
                            IconButton(
                              tooltip: 'Play',
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                              icon: const Icon(Icons.play_circle_fill_rounded, color: AppTheme.gold),
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => MushafScreen(initialPage: page, playSurah: s.number),
                                ),
                              ),
                            ),
                          ],
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => MushafScreen(initialPage: page)),
                        ),
                      )),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
