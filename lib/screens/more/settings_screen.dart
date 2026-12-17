import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../data/quran_repository.dart';
import '../../providers/app_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _Heading('Appearance'),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('System')),
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
            ],
            selected: {s.themeMode},
            onSelectionChanged: (v) => s.setThemeMode(v.first),
          ),
          const SizedBox(height: 24),
          const _Heading('Reading'),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: cs.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                _fatihahSample,
                textAlign: TextAlign.center,
                style: AppTheme.arabic(s.arabicSize),
              ),
            ),
          ),
          Slider(
            min: 20,
            max: 44,
            divisions: 12,
            value: s.arabicSize.clamp(20, 44).toDouble(),
            label: s.arabicSize.round().toString(),
            onChanged: s.setArabicSize,
          ),
          SwitchListTile(
            title: const Text('Urdu translation'),
            value: s.showUrdu,
            onChanged: (v) => s.setTranslations(urdu: v, english: s.showEnglish),
          ),
          SwitchListTile(
            title: const Text('English translation'),
            value: s.showEnglish,
            onChanged: (v) => s.setTranslations(urdu: s.showUrdu, english: v),
          ),
          const SizedBox(height: 16),
          const _Heading('Prayer times'),
          SwitchListTile(
            title: const Text('Hanafi Asr time'),
            subtitle: const Text('Turn off for Shafi / Maliki / Hanbali'),
            value: s.hanafi,
            onChanged: s.setHanafi,
          ),
          const SizedBox(height: 16),
          const _Heading('Data'),
          ListTile(
            leading: const Icon(Icons.delete_sweep_rounded),
            title: const Text('Clear offline Quran data'),
            subtitle: const Text('Surahs will download again when you open them.'),
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              await context.read<QuranRepository>().clearCache();
              messenger.showSnackBar(const SnackBar(content: Text('Offline data cleared')));
            },
          ),
        ],
      ),
    );
  }
}

// Al-Fatihah 1:2 shown as a font-size preview.
const _fatihahSample =
    '\u0671\u0644\u0652\u062D\u064E\u0645\u0652\u062F\u064F \u0644\u0650\u0644\u0651\u064E\u0647\u0650 \u0631\u064E\u0628\u0651\u0650 \u0671\u0644\u0652\u0639\u064E\u0670\u0644\u064E\u0645\u0650\u064A\u0646\u064E';

class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}
