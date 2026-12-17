import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../quran/reader_screen.dart';

class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final keys = state.bookmarks.keys.toList()
      ..sort((a, b) {
        final pa = a.split(':').map(int.parse).toList();
        final pb = b.split(':').map(int.parse).toList();
        return pa[0] != pb[0] ? pa[0].compareTo(pb[0]) : pa[1].compareTo(pb[1]);
      });

    return Scaffold(
      appBar: AppBar(title: const Text('Bookmarks')),
      body: keys.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No bookmarks yet. Tap the bookmark icon on any verse to save it here.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView.builder(
              itemCount: keys.length,
              itemBuilder: (context, i) {
                final key = keys[i];
                final parts = key.split(':').map(int.parse).toList();
                final name = state.bookmarks[key] ?? 'Surah ${parts[0]}';
                return ListTile(
                  leading: const Icon(Icons.bookmark_rounded),
                  title: Text(name),
                  subtitle: Text('Surah ${parts[0]}, Ayah ${parts[1]}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => state.toggleBookmark(parts[0], parts[1], name),
                  ),
                  onTap: () => ReaderScreen.openSurah(
                    context,
                    parts[0],
                    name,
                    ayah: parts[1],
                  ),
                );
              },
            ),
    );
  }
}
