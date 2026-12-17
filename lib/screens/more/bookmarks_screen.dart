import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/app_state.dart';
import '../quran/mushaf_screen.dart';

class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final keys = state.bookmarks.keys.toList()
      ..sort((a, b) {
        final pa = a.split(':').map(int.parse).toList();
        final pb = b.split(':').map(int.parse).toList();
        return pa[0] != pb[0] ? pa[0].compareTo(pb[0]) : pa[1].compareTo(pb[1]);
      });

    return Scaffold(
      appBar: AppBar(title: const Text('Bookmarks')),
      body: keys.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bookmark_border_rounded, size: 64, color: cs.primary.withOpacity(0.5)),
                    const SizedBox(height: 12),
                    const Text(
                      'No bookmarks yet',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tap any verse while reading, then choose Bookmark to save it here.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: keys.length,
              itemBuilder: (context, i) {
                final key = keys[i];
                final parts = key.split(':').map(int.parse).toList();
                final raw = (state.bookmarks[key] ?? '').split('|');
                final name = raw.first.isEmpty ? 'Surah ${parts[0]}' : raw.first;
                final page = raw.length > 1 ? int.tryParse(raw[1]) ?? 1 : 1;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: AppTheme.card(context, radius: 18),
                  child: ListTile(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    leading: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppTheme.gold.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: const Icon(Icons.bookmark_rounded, color: AppTheme.gold),
                    ),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('Ayah ${parts[1]}  |  Page $page'),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => state.toggleBookmark(parts[0], parts[1], name, page),
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => MushafScreen(initialPage: page)),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
