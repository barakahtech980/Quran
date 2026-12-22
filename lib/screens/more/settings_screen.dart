import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../data/quran_repository.dart';
import '../../providers/app_state.dart';

// Al-Fatihah 1:2, shown as a font preview.
const _preview =
    '\u0671\u0644\u0652\u062D\u064E\u0645\u0652\u062F\u064F \u0644\u0650\u0644\u0651\u064E\u0647\u0650 \u0631\u064E\u0628\u0651\u0650 \u0671\u0644\u0652\u0639\u064E\u0670\u0644\u064E\u0645\u0650\u064A\u0646\u064E';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          const _Heading('Quran font'),
          Row(
            children: [
              Expanded(
                child: _FontCard(
                  title: 'Amiri Quran',
                  selected: s.fontStyle == 0,
                  style: 0,
                  onTap: () => s.setFontStyle(0),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _FontCard(
                  title: 'Scheherazade',
                  selected: s.fontStyle == 1,
                  style: 1,
                  onTap: () => s.setFontStyle(1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: AppTheme.card(context),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(
              children: [
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Text(
                    _preview,
                    textAlign: TextAlign.center,
                    style: AppTheme.quran(s.arabicSize, style: s.fontStyle),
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
              ],
            ),
          ),
          const SizedBox(height: 20),
          const _Heading('Translation'),
          Container(
            decoration: AppTheme.card(context),
            child: Material(color: Colors.transparent, child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Urdu translation'),
                  subtitle: const Text('Shown in Translation view'),
                  value: s.showUrdu,
                  onChanged: (v) => s.setTranslations(urdu: v, english: s.showEnglish),
                ),
                SwitchListTile(
                  title: const Text('English translation'),
                  value: s.showEnglish,
                  onChanged: (v) => s.setTranslations(urdu: s.showUrdu, english: v),
                ),
              ],
            )),
          ),
          const SizedBox(height: 20),
          const _Heading('General'),
          Container(
            decoration: AppTheme.card(context),
            child: Material(color: Colors.transparent, child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Vibrate on page swipe'),
                  value: s.vibrate,
                  onChanged: s.setVibrate,
                ),
                SwitchListTile(
                  title: const Text('Hanafi Asr time'),
                  subtitle: const Text('Turn off for Shafi, Maliki and Hanbali'),
                  value: s.hanafi,
                  onChanged: (v) {
                    s.setHanafi(v);
                  },
                ),
              ],
            )),
          ),
          const SizedBox(height: 20),
          const _Heading('App theme'),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('System'), icon: Icon(Icons.phone_android_rounded)),
              ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode_rounded)),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode_rounded)),
            ],
            selected: {s.themeMode},
            onSelectionChanged: (v) => s.setThemeMode(v.first),
          ),
          const SizedBox(height: 20),
          const _Heading('Data'),
          Container(
            decoration: AppTheme.card(context),
            child: Material(color: Colors.transparent, child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              leading: Icon(Icons.delete_sweep_rounded, color: cs.primary),
              title: const Text('Clear offline Quran data'),
              subtitle: const Text('Pages will download again when you open them.'),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                await context.read<QuranRepository>().clearCache();
                messenger.showSnackBar(const SnackBar(content: Text('Offline data cleared')));
              },
            )),
          ),
          const SizedBox(height: 20),
          const _Heading('About'),
          Container(
            decoration: AppTheme.card(context),
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                leading: Icon(Icons.privacy_tip_rounded, color: cs.primary),
                title: const Text('Privacy Policy'),
                subtitle: const Text('How the app treats your data'),
                trailing: const Icon(Icons.open_in_new_rounded, size: 20),
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final ok = await launchUrl(
                    Uri.parse(AppConstants.privacyPolicyUrl),
                    mode: LaunchMode.externalApplication,
                  );
                  if (!ok) {
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Could not open the link')),
                    );
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 28),
          Center(
            child: Text(
              '${AppConstants.shortName}  |  Version ${AppConstants.version}',
              style: TextStyle(fontSize: 12, color: cs.onSurface.withOpacity(0.55)),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Text: alquran.cloud  |  Audio: islamic.network  |  Times: aladhan.com',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10.5, color: cs.onSurface.withOpacity(0.45)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 10),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}

class _FontCard extends StatelessWidget {
  final String title;
  final bool selected;
  final int style;
  final VoidCallback onTap;

  const _FontCard({
    required this.title,
    required this.selected,
    required this.style,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: AppTheme.card(context, radius: 18).copyWith(
          border: Border.all(color: selected ? cs.primary : Colors.transparent, width: 2),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ),
                if (selected) Icon(Icons.check_circle_rounded, color: cs.primary, size: 20),
              ],
            ),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                '\u0628\u0650\u0633\u0652\u0645\u0650 \u0671\u0644\u0644\u0651\u064E\u0647\u0650',
                style: AppTheme.quran(22, style: style),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
