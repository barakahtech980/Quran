import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/app_state.dart';

class TasbeehScreen extends StatefulWidget {
  const TasbeehScreen({super.key});

  @override
  State<TasbeehScreen> createState() => _TasbeehScreenState();
}

class _TasbeehScreenState extends State<TasbeehScreen> {
  static const _dhikr = <List<String>>[
    ['سُبْحَانَ ٱللَّهِ', 'SubhanAllah'],
    ['ٱلْحَمْدُ لِلَّهِ', 'Alhamdulillah'],
    ['ٱللَّهُ أَكْبَرُ', 'Allahu Akbar'],
    ['لَا إِلَٰهَ إِلَّا ٱللَّهُ', 'La ilaha illallah'],
    ['أَسْتَغْفِرُ ٱللَّهَ', 'Astaghfirullah'],
  ];
  static const _targets = [33, 99, 100, 0];

  int _selected = 0;

  void _tap() {
    final s = context.read<AppState>();
    final next = s.tasbeehCount + 1;
    s.setTasbeehCount(next);
    if (s.tasbeehTarget > 0 && next % s.tasbeehTarget == 0) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text('${s.tasbeehTarget} completed')));
    } else {
      HapticFeedback.selectionClick();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;
    final target = s.tasbeehTarget;
    double progress = 0;
    if (target > 0 && s.tasbeehCount > 0) {
      final r = s.tasbeehCount % target;
      progress = r == 0 ? 1 : r / target;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasbeeh'),
        actions: [
          IconButton(
            tooltip: 'Reset',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => s.setTasbeehCount(0),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _dhikr.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ChoiceChip(
                label: Text(_dhikr[i][1]),
                selected: _selected == i,
                onSelected: (_) => setState(() => _selected = i),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(_dhikr[_selected][0], style: AppTheme.quran(36, color: AppTheme.emerald)),
          ),
          const Spacer(),
          GestureDetector(
            onTap: _tap,
            child: SizedBox(
              width: 260,
              height: 260,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 260,
                    height: 260,
                    child: CircularProgressIndicator(
                      value: target > 0 ? progress : 0,
                      strokeWidth: 8,
                      backgroundColor: cs.outlineVariant,
                      color: AppTheme.gold,
                    ),
                  ),
                  Container(
                    width: 216,
                    height: 216,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [AppTheme.deepGreen, AppTheme.green],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${s.tasbeehCount}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 64,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(target > 0 ? 'Tap to count. Target $target' : 'Tap to count'),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final t in _targets)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(t == 0 ? 'No limit' : '$t'),
                      selected: target == t,
                      onSelected: (_) => s.setTasbeehTarget(t),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
