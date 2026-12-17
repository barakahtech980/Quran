import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/app_state.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _count = 4;
  final PageController _controller = PageController();
  int _page = 0;
  String _locationStatus = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _count - 1) {
      context.read<AppState>().completeOnboarding();
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  void _back() {
    _controller.previousPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _askLocation() async {
    String status;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        status = 'Turn on location services in your phone settings.';
      } else {
        var p = await Geolocator.checkPermission();
        if (p == LocationPermission.denied) {
          p = await Geolocator.requestPermission();
        }
        final ok = p == LocationPermission.whileInUse || p == LocationPermission.always;
        status = ok
            ? 'Location is on. Prayer times will match where you are.'
            : 'Location is off. Islamabad times will be shown. You can change this later.';
      }
    } catch (_) {
      status = 'Location is not available on this device.';
    }
    if (!mounted) return;
    setState(() => _locationStatus = status);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => context.read<AppState>().completeOnboarding(),
                child: const Text('Skip'),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _OnboardPage(
                    icon: Icons.auto_awesome_rounded,
                    title: 'Your daily Quran companion',
                    subtitle: 'Everything you need, in one app.',
                    child: const Column(
                      children: [
                        _FeatureRow(
                          icon: Icons.menu_book_rounded,
                          title: 'Read',
                          text: '114 Surahs and 30 Paras with translation.',
                        ),
                        _FeatureRow(
                          icon: Icons.headphones_rounded,
                          title: 'Listen',
                          text: 'Verse-by-verse recitation that follows along.',
                        ),
                        _FeatureRow(
                          icon: Icons.access_time_rounded,
                          title: 'Pray',
                          text: 'Prayer times and Qibla direction.',
                        ),
                        _FeatureRow(
                          icon: Icons.touch_app_rounded,
                          title: 'Remember',
                          text: 'Tasbeeh counter, bookmarks and last read.',
                        ),
                      ],
                    ),
                  ),
                  _OnboardPage(
                    icon: Icons.translate_rounded,
                    title: 'Choose your translation',
                    subtitle: 'You can change this any time in Settings.',
                    child: Column(
                      children: [
                        for (final o in _options)
                          Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: _mode(state) == o.mode
                                    ? cs.primary
                                    : cs.outlineVariant,
                                width: _mode(state) == o.mode ? 2 : 1,
                              ),
                            ),
                            child: ListTile(
                              title: Text(o.label),
                              trailing: _mode(state) == o.mode
                                  ? Icon(Icons.check_circle_rounded, color: cs.primary)
                                  : null,
                              onTap: () => state.setTranslations(
                                urdu: o.urdu,
                                english: o.english,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _OnboardPage(
                    icon: Icons.location_on_rounded,
                    title: 'Prayer times',
                    subtitle: 'Allow location for accurate prayer times and Qibla.',
                    child: Column(
                      children: [
                        FilledButton.icon(
                          onPressed: _askLocation,
                          icon: const Icon(Icons.my_location_rounded),
                          label: const Text('Allow location'),
                        ),
                        if (_locationStatus.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(_locationStatus, textAlign: TextAlign.center),
                          ),
                        const SizedBox(height: 24),
                        const Text('Asr prayer time'),
                        const SizedBox(height: 8),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(value: true, label: Text('Hanafi')),
                            ButtonSegment(value: false, label: Text('Shafi')),
                          ],
                          selected: {state.hanafi},
                          onSelectionChanged: (s) => state.setHanafi(s.first),
                        ),
                      ],
                    ),
                  ),
                  const _OnboardPage(
                    icon: Icons.check_circle_rounded,
                    title: 'You are ready',
                    subtitle: 'Start with Al-Fatihah, or continue where you stop next time.',
                    child: SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Row(
                children: [
                  SizedBox(
                    width: 80,
                    child: _page > 0
                        ? TextButton(onPressed: _back, child: const Text('Back'))
                        : null,
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _count; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _page ? 22 : 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: i == _page ? cs.primary : cs.outlineVariant,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 120,
                    child: FilledButton(
                      onPressed: _next,
                      child: Text(_page == _count - 1 ? 'Get started' : 'Next'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static const _options = <_Option>[
    _Option(0, 'Arabic + Urdu', true, false),
    _Option(1, 'Arabic + English', false, true),
    _Option(2, 'Arabic + Urdu + English', true, true),
    _Option(3, 'Arabic only', false, false),
  ];

  int _mode(AppState s) {
    if (s.showUrdu && s.showEnglish) return 2;
    if (s.showUrdu) return 0;
    if (s.showEnglish) return 1;
    return 3;
  }
}

class _Option {
  final int mode;
  final String label;
  final bool urdu;
  final bool english;

  const _Option(this.mode, this.label, this.urdu, this.english);
}

class _OnboardPage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget child;

  const _OnboardPage({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 8),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 96,
            height: 96,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [AppTheme.deepGreen, AppTheme.green],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Icon(icon, size: 46, color: AppTheme.gold),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 28),
          child,
        ],
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _FeatureRow({required this.icon, required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(text),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
