import 'package:flutter/material.dart';

import '../../core/quran_info.dart';
import '../../core/theme.dart';
import 'mushaf_screen.dart';

class JuzIndexScreen extends StatelessWidget {
  const JuzIndexScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Para (Juz) Index')),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: 30,
        itemBuilder: (context, i) {
          final n = i + 1;
          final page = juzStartPage(n);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: AppTheme.card(context, radius: 18, light: true),
            child: Material(color: Colors.transparent, child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              contentPadding: const EdgeInsets.fromLTRB(14, 4, 16, 4),
              leading: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: AppTheme.goldGradient,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  '$n',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              title: Text(juzNames[i][0], style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                'Page $page',
                style: TextStyle(fontSize: 11.5, color: cs.onSurface.withOpacity(0.6)),
              ),
              trailing: Text(
                juzNames[i][1],
                style: AppTheme.quran(20, color: AppTheme.emerald).copyWith(height: 1.4),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => MushafScreen(initialPage: page)),
              ),
            )),
          );
        },
      ),
    );
  }
}
