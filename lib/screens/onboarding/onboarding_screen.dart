import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/app_state.dart';
import '../../widgets/star_painter.dart';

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
    final dark = Theme.of(context).brightness == Brightness.dark;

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
                  const _OnboardPage(
                    icon: Icons.menu_book_rounded,
                    title: 'Read the Holy Quran',
                    subtitle: 'The complete Mushaf, page by page.',
                    child: Column(
                      children: [
                        _Check('604 Mushaf pages with Surah banners'),
                        _Check('Para and Surah index'),
                        _Check('Go to any page, resume where you stopped'),
                        _Check('Bookmark your favourite verses'),
                      ],
                    ),
                  ),
                  const _OnboardPage(
                    icon: Icons.headphones_rounded,
                    title: 'Listen to recitation',
                    subtitle: 'Beautiful verse-by-verse audio.',
                    child: Column(
                      children: [
                        _Check('Mishary Alafasy recitation'),
                        _Check('Follows along and turns pages for you'),
                        _Check('Urdu and English translation'),
                        _Check('Pages you open are saved for offline reading'),
                      ],
                    ),
                  ),
                  const _OnboardPage(
                    icon: Icons.access_time_filled_rounded,
                    title: 'Pray on time',
                    subtitle: 'Everything for your daily worship.',
                    child: Column(
                      children: [
                        _Check('Prayer times for your location'),
                        _Check('Qibla compass'),
                        _Check('Digital Tasbeeh counter'),
                        _Check('Hijri date and Ayah of the day'),
                      ],
                    ),
                  ),
                  _OnboardPage(
                    icon: Icons.tune_rounded,
                    title: 'Make it yours',
                    subtitle: 'You can change these any time in Settings.',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Translation', style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        SegmentedButton<int>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(value: 0, label: Text('Urdu')),
                            ButtonSegment(value: 1, label: Text('English')),
                            ButtonSegment(value: 2, label: Text('Both')),
                          ],
                          selected: {_mode(state)},
                          onSelectionChanged: (v) => state.setTranslations(
                            urdu: v.first == 0 || v.first == 2,
                            english: v.first == 1 || v.first == 2,
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text('Asr prayer time', style: TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        SegmentedButton<bool>(
                          showSelectedIcon: false,
                          segments: const [
                            ButtonSegment(value: true, label: Text('Hanafi')),
                            ButtonSegment(value: false, label: Text('Shafi')),
                          ],
                          selected: {state.hanafi},
                          onSelectionChanged: (s) => state.setHanafi(s.first),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _askLocation,
                            icon: const Icon(Icons.my_location_rounded),
                            label: const Text('Allow location for prayer times'),
                          ),
                        ),
                        if (_locationStatus.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(_locationStatus, style: const TextStyle(fontSize: 12.5)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < _count; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: i == _page ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == _page
                                ? AppTheme.emerald
                                : (dark ? Colors.white24 : cs.outlineVariant),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.emerald,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                      ),
                      onPressed: _next,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _page == _count - 1 ? 'Get started' : 'Next',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      ),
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

  int _mode(AppState s) {
    if (s.showUrdu && s.showEnglish) return 2;
    if (s.showEnglish) return 1;
    return 0;
  }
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
          SizedBox(
            width: 190,
            height: 190,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(190, 190),
                  painter: StarPainter(color: AppTheme.gold),
                ),
                Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppTheme.headerGradient,
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.emerald.withOpacity(0.4),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Icon(icon, size: 50, color: AppTheme.goldLight),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(subtitle, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 26),
          Align(alignment: Alignment.centerLeft, child: child),
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  final String text;

  const _Check(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: AppTheme.gold, size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14.5))),
        ],
      ),
    );
  }
}
