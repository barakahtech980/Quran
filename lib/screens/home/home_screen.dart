import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:provider/provider.dart';

import '../../core/clock.dart';
import '../../core/quran_info.dart';
import '../../core/theme.dart';
import '../../widgets/pattern_header.dart';
import '../../data/models.dart';
import '../../data/quran_repository.dart';
import '../../providers/app_state.dart';
import '../../providers/prayer_controller.dart';
import '../more/bookmarks_screen.dart';
import '../more/settings_screen.dart';
import '../mp3/mp3_screen.dart';
import '../prayer/prayer_screen.dart';
import '../qibla/qibla_screen.dart';
import '../quran/juz_index_screen.dart';
import '../quran/mushaf_screen.dart';
import '../quran/surah_index_screen.dart';
import '../tasbeeh/tasbeeh_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<DayAyah> _dayAyah;

  @override
  void initState() {
    super.initState();
    _dayAyah = context.read<QuranRepository>().ayahOfDay(DateTime.now());
    // Load prayer times (uses the location only if it was already allowed).
    final hanafi = context.read<AppState>().hanafi;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PrayerController>().load(hanafi: hanafi);
    });
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _goToPage() {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) {
        void go() {
          final n = int.tryParse(controller.text.trim());
          if (n == null || n < 1 || n > 604) return;
          Navigator.of(ctx).pop();
          _push(MushafScreen(initialPage: n));
        }

        return AlertDialog(
          title: const Text('Go to page'),
          content: TextField(
            controller: controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              hintText: 'Enter a page number (1 - 604)',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => go(),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            FilledButton(onPressed: go, child: const Text('Go')),
          ],
        );
      },
    ).then((_) => controller.dispose());
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    final tiles = <_TileData>[
      _TileData(
        'Para (Juz) Index',
        '30 Paras',
        'assets/icons/juz.webp',
        () => _push(const JuzIndexScreen()),
      ),
      _TileData(
        'Surah Index',
        '114 Surahs  |  Play audio',
        'assets/icons/surah.webp',
        () => _push(const SurahIndexScreen()),
      ),
      _TileData(
        'Go to Page',
        'Pages 1 - 604',
        'assets/icons/page.webp',
        _goToPage,
      ),
      _TileData(
        'Bookmarks',
        '${state.bookmarks.length} saved',
        'assets/icons/bookmark.webp',
        () => _push(const BookmarksScreen()),
      ),
      _TileData(
        'MP3 Quran',
        'Full Surah recitations',
        'assets/icons/mp3.webp',
        () => _push(const Mp3Screen()),
      ),
      _TileData(
        'Prayer Times',
        'Azan timings',
        'assets/icons/prayer.webp',
        () => _push(const PrayerScreen()),
      ),
      _TileData(
        'Qibla',
        'Direction of Kaaba',
        'assets/icons/qibla.webp',
        () => _push(const QiblaScreen()),
      ),
      _TileData(
        'Tasbeeh',
        'Digital counter',
        'assets/icons/tasbeeh.webp',
        () => _push(const TasbeehScreen()),
      ),
    ];

    return Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                const _Header(),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: -50,
                  child: _ResumeCard(
                    onTap: (page) => _push(MushafScreen(initialPage: page)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 66),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.12,
                children: [for (final t in tiles) _Tile(data: t)],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              child: _DayAyahCard(future: _dayAyah, onOpen: (p) => _push(MushafScreen(initialPage: p))),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final h = HijriCalendar.fromDate(AppClock.now());
    final pc = context.read<PrayerController>();
    return PatternHeaderBox(
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 12, 74),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Assalamu Alaikum',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 13,
                          ),
                        ),
                        const Text(
                          'Noor e Quran',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Image.asset('assets/icons/settings.webp', width: 46, height: 46),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                '${h.hDay} ${h.longMonthName} ${h.hYear} AH',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                pc.gregorian(),
                style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 13),
              ),
              const SizedBox(height: 14),
              const _PrayerPill(),
            ],
          ),
        ),
      ),
    );
  }
}

class PatternHeaderBox extends StatelessWidget {
  final Widget child;

  const PatternHeaderBox({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return PatternHeader(
      padding: EdgeInsets.zero,
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}

class _PrayerPill extends StatefulWidget {
  const _PrayerPill();

  @override
  State<_PrayerPill> createState() => _PrayerPillState();
}

class _PrayerPillState extends State<_PrayerPill> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      context.read<PrayerController>().ensureFresh(hanafi: context.read<AppState>().hanafi);
      setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pc = context.watch<PrayerController>();
    final hanafi = context.read<AppState>().hanafi;
    final next = pc.nextPrayer(AppClock.now());

    Widget inner;
    if (next == null) {
      inner = Row(
        children: [
          const Icon(Icons.location_on_rounded, color: AppTheme.goldLight, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              pc.loading ? 'Loading prayer times...' : 'Enable location for accurate prayer times',
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
          ),
          if (!pc.loading)
            TextButton(
              onPressed: () => pc.load(hanafi: hanafi, askPermission: true),
              child: const Text('Enable', style: TextStyle(color: AppTheme.goldLight)),
            ),
        ],
      );
    } else {
      inner = Row(
        children: [
          Image.asset(prayerIconAsset(next.name), width: 38, height: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Next: ${next.name}  ${clock12('${next.time.hour.toString().padLeft(2, '0')}:${next.time.minute.toString().padLeft(2, '0')}')}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  pc.locationOn ? 'Your location' : '${pc.place}  |  tap Enable for your city',
                  style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11),
                ),
              ],
            ),
          ),
          Text(
            countdown(next.time.difference(AppClock.now())),
            style: const TextStyle(
              color: AppTheme.goldLight,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          if (!pc.locationOn)
            IconButton(
              tooltip: 'Use my location',
              visualDensity: VisualDensity.compact,
              onPressed: () => pc.load(hanafi: hanafi, askPermission: true),
              icon: const Icon(Icons.my_location_rounded, color: Colors.white70, size: 20),
            ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: inner,
    );
  }
}

class _ResumeCard extends StatelessWidget {
  final void Function(int page) onTap;

  const _ResumeCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final has = s.lastPage > 0;
    final page = has ? s.lastPage : 1;
    final arabic = has && s.lastSurahArabic.isNotEmpty ? s.lastSurahArabic : '';

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => onTap(page),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            gradient: AppTheme.goldGradient,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppTheme.gold.withOpacity(0.45),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.25),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_stories_rounded, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      has ? 'Resume reading' : 'Start reading',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      has
                          ? '${s.lastSurahName}  |  Page $page  |  Para ${juzForPage(page)}'
                          : 'Begin with Al-Fatihah',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (arabic.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 4, left: 4),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 86),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        arabic,
                        style: AppTheme.arabic(22, color: Colors.white).copyWith(height: 1.3),
                      ),
                    ),
                  ),
                ),
              const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _TileData {
  final String title;
  final String subtitle;
  final String image;
  final VoidCallback onTap;

  _TileData(this.title, this.subtitle, this.image, this.onTap);
}

class _Tile extends StatelessWidget {
  final _TileData data;

  const _Tile({required this.data});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: data.onTap,
        child: Ink(
          decoration: AppTheme.card(context, radius: 22),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Image.asset(data.image, width: 66, height: 66, filterQuality: FilterQuality.high),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    data.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: cs.onSurface.withOpacity(0.6)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayAyahCard extends StatelessWidget {
  final Future<DayAyah> future;
  final void Function(int page) onOpen;

  const _DayAyahCard({required this.future, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DayAyah>(
      future: future,
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final a = snap.data!;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: () => onOpen(a.page),
            child: Ink(
              decoration: AppTheme.card(context, radius: 22),
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Image.asset('assets/icons/p_dhuhr.webp', width: 26, height: 26),
                      const SizedBox(width: 8),
                      Text(
                        'Ayah of the day',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      a.arabic,
                      textAlign: TextAlign.right,
                      style: AppTheme.quran(24).copyWith(height: 1.9),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(a.english, style: const TextStyle(fontSize: 13, height: 1.5)),
                  const SizedBox(height: 8),
                  Text(
                    a.reference,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
