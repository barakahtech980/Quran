// Renders the real app screens (with sample data) to PNG files for the
// Google Play listing. Run with: flutter test test/store_screenshots_test.dart
// Needs the Poppins / Amiri fonts in google_fonts/ (the CI workflow adds them).
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:quranpak/core/clock.dart';
import 'package:quranpak/core/theme.dart';
import 'package:quranpak/data/models.dart';
import 'package:quranpak/data/mp3_repository.dart';
import 'package:quranpak/data/quran_repository.dart';
import 'package:quranpak/providers/app_state.dart';
import 'package:quranpak/providers/audio_controller.dart';
import 'package:quranpak/providers/mp3_controller.dart';
import 'package:quranpak/providers/prayer_controller.dart';
import 'package:quranpak/screens/home/home_screen.dart';
import 'package:quranpak/screens/mp3/mp3_screen.dart';
import 'package:quranpak/screens/prayer/prayer_screen.dart';
import 'package:quranpak/screens/quran/mushaf_screen.dart';
import 'package:quranpak/screens/quran/surah_index_screen.dart';
import 'package:quranpak/screens/tasbeeh/tasbeeh_screen.dart';

const _assets = [
  'assets/icons/logo.webp',
  'assets/icons/juz.webp',
  'assets/icons/surah.webp',
  'assets/icons/page.webp',
  'assets/icons/bookmark.webp',
  'assets/icons/prayer.webp',
  'assets/icons/qibla.webp',
  'assets/icons/tasbeeh.webp',
  'assets/icons/mp3.webp',
  'assets/icons/settings.webp',
  'assets/icons/p_fajr.webp',
  'assets/icons/p_sunrise.webp',
  'assets/icons/p_dhuhr.webp',
  'assets/icons/p_asr.webp',
  'assets/icons/p_maghrib.webp',
  'assets/icons/p_isha.webp',
];

// ---------------------------------------------------------------- sample data
Surah _s(int n, String name, String en, String tr, int count, String rev) => Surah(
      number: n,
      name: name,
      englishName: en,
      translation: tr,
      ayahCount: count,
      revelation: rev,
    );

final _surahs = <Surah>[
  _s(1, 'سُورَةُ ٱلْفَاتِحَةِ', 'Al-Faatiha', 'The Opening', 7, 'Meccan'),
  _s(2, 'سُورَةُ ٱلْبَقَرَةِ', 'Al-Baqara', 'The Cow', 286, 'Medinan'),
  _s(3, 'سُورَةُ آلِ عِمْرَانَ', 'Aal-i-Imraan', 'The Family of Imraan', 200, 'Medinan'),
  _s(4, 'سُورَةُ ٱلنِّسَاءِ', 'An-Nisaa', 'The Women', 176, 'Medinan'),
  _s(5, 'سُورَةُ ٱلْمَائِدَةِ', 'Al-Maaida', 'The Table', 120, 'Medinan'),
  _s(6, 'سُورَةُ ٱلْأَنْعَامِ', "Al-An'aam", 'The Cattle', 165, 'Meccan'),
  _s(7, 'سُورَةُ ٱلْأَعْرَافِ', "Al-A'raaf", 'The Heights', 206, 'Meccan'),
  _s(8, 'سُورَةُ ٱلْأَنْفَالِ', 'Al-Anfaal', 'The Spoils of War', 75, 'Medinan'),
  _s(9, 'سُورَةُ ٱلتَّوْبَةِ', 'At-Tawba', 'The Repentance', 129, 'Medinan'),
  _s(10, 'سُورَةُ يُونُسَ', 'Yunus', 'Jonas', 109, 'Meccan'),
  _s(11, 'سُورَةُ هُودٍ', 'Hud', 'Hud', 123, 'Meccan'),
  _s(12, 'سُورَةُ يُوسُفَ', 'Yusuf', 'Joseph', 111, 'Meccan'),
];

Ayah _a(int n, String ar, String en) => Ayah(
      global: n,
      number: n,
      surahNumber: 1,
      surahName: 'سُورَةُ ٱلْفَاتِحَةِ',
      surahEnglish: 'Al-Faatiha',
      arabic: ar,
      urdu: '',
      english: en,
      juz: 1,
      page: 1,
    );

final _fatihah = <Ayah>[
  _a(1, 'بِسْمِ ٱللَّهِ ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ', 'In the name of Allah, the Entirely Merciful, the Especially Merciful.'),
  _a(2, 'ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَـٰلَمِينَ', '[All] praise is [due] to Allah, Lord of the worlds -'),
  _a(3, 'ٱلرَّحْمَـٰنِ ٱلرَّحِيمِ', 'The Entirely Merciful, the Especially Merciful,'),
  _a(4, 'مَـٰلِكِ يَوْمِ ٱلدِّينِ', 'Sovereign of the Day of Recompense.'),
  _a(5, 'إِيَّاكَ نَعْبُدُ وَإِيَّاكَ نَسْتَعِينُ', 'It is You we worship and You we ask for help.'),
  _a(6, 'ٱهْدِنَا ٱلصِّرَٰطَ ٱلْمُسْتَقِيمَ', 'Guide us to the straight path -'),
  _a(
    7,
    'صِرَٰطَ ٱلَّذِينَ أَنْعَمْتَ عَلَيْهِمْ غَيْرِ ٱلْمَغْضُوبِ عَلَيْهِمْ وَلَا ٱلضَّآلِّينَ',
    'The path of those upon whom You have bestowed favor, not of those who have earned [Your] anger or of those who are astray.',
  ),
];

class FakeRepo extends QuranRepository {
  @override
  Future<List<Surah>> surahs() async => _surahs;

  @override
  Future<List<Ayah>> pageAyahs(int page) async => _fatihah;

  @override
  Future<Map<int, PageTranslation>> pageTranslations(int page) async => {
        for (final a in _fatihah) a.global: PageTranslation(urdu: '', english: a.english),
      };

  @override
  void prefetch(int page) {}

  @override
  Future<DayAyah> ayahOfDay(DateTime day) async => const DayAyah(
        arabic: 'إِنَّ مَعَ ٱلْعُسْرِ يُسْرًا',
        english: 'Indeed, with hardship [will be] ease.',
        reference: 'Ash-Sharh 94:6',
        page: 596,
      );
}

class FakeMp3Repo extends Mp3Repository {
  @override
  Future<List<Reciter>> reciters() async => [
        Reciter(id: 1, name: 'Mishary Alafasy', server: 'https://example.com/', surahs: {for (var i = 1; i <= 114; i++) i}),
        Reciter(id: 2, name: 'Abdul Basit Abdul Samad', server: 'https://example.com/', surahs: {for (var i = 1; i <= 114; i++) i}),
        Reciter(id: 3, name: 'Maher Al Muaiqly', server: 'https://example.com/', surahs: {for (var i = 1; i <= 114; i++) i}),
      ];
}

class FakePrayer extends PrayerController {
  FakePrayer() {
    data = PrayerTimesData(
      timings: const {
        'Fajr': '05:28',
        'Sunrise': '06:52',
        'Dhuhr': '12:10',
        'Asr': '15:06',
        'Maghrib': '17:28',
        'Isha': '18:51',
      },
      hijri: '10 Jumada al-Akhirah 1448 AH',
      date: AppClock.now(),
    );
    locationOn = true;
  }

  @override
  Future<void> load({required bool hanafi, bool askPermission = false}) async {}

  @override
  void ensureFresh({required bool hanafi}) {}
}

// ---------------------------------------------------------------- helpers
final _key = GlobalKey();

Widget _app(Widget home, AppState state, {Mp3Controller? mp3}) {
  return RepaintBoundary(
    key: _key,
    child: MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: state),
        ChangeNotifierProvider<AudioController>(create: (_) => AudioController()),
        ChangeNotifierProvider<Mp3Controller>.value(value: mp3 ?? Mp3Controller()),
        ChangeNotifierProvider<PrayerController>.value(value: FakePrayer()),
        Provider<QuranRepository>.value(value: FakeRepo()),
        Provider<Mp3Repository>.value(value: FakeMp3Repo()),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        // The test renderer paints elevation shadows as solid black, so the
        // floating button is drawn flat here.
        theme: AppTheme.light().copyWith(
          floatingActionButtonTheme: const FloatingActionButtonThemeData(
            elevation: 0,
            focusElevation: 0,
            hoverElevation: 0,
            highlightElevation: 0,
            disabledElevation: 0,
          ),
        ),
        home: home,
      ),
    ),
  );
}

Future<AppState> _state(WidgetTester tester, Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues({'onboarded': true, ...values});
  final s = AppState();
  await tester.runAsync(() => s.load());
  return s;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => GoogleFonts.pendingFonts());
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
  await tester.pump(const Duration(milliseconds: 1200));
  await tester.runAsync(() => GoogleFonts.pendingFonts());
  await tester.pump(const Duration(milliseconds: 400));
}

var _iconsLoaded = false;

Future<void> _loadIcons(WidgetTester tester) async {
  if (_iconsLoaded) return;
  _iconsLoaded = true;
  await tester.runAsync(() async {
    final loader = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('google_fonts/MaterialIcons-Regular.otf'));
    await loader.load();
  });
}

Future<void> _show(WidgetTester tester, Widget app) async {
  await _loadIcons(tester);
  await tester.pumpWidget(app);
  final ctx = tester.element(find.byType(Scaffold).first);
  await tester.runAsync(() async {
    for (final p in _assets) {
      await precacheImage(AssetImage(p), ctx);
    }
  });
  await _settle(tester);
}

Future<void> _shoot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('build/store_shots')..createSync(recursive: true);
    File('${dir.path}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  tester.view.padding = const FakeViewPadding(top: 84);
  tester.view.viewPadding = const FakeViewPadding(top: 84);
  addTearDown(tester.view.reset);
}

Future<void> _end(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTouch;
    AppClock.override(() => DateTime(2026, 12, 20, 13, 42, 15));
  });

  testWidgets('home', (tester) async {
    _phone(tester);
    final state = await _state(tester, {
      'lastPage': 2,
      'lastSurah': 2,
      'lastSurahName': 'Al-Baqara',
      'lastSurahArabic': 'سُورَةُ ٱلْبَقَرَةِ',
      'bookmarks': jsonEncode({'1:5': 'Al-Faatiha|1', '2:255': 'Al-Baqara|42'}),
    });
    await _show(tester, _app(const HomeScreen(), state));
    await _shoot(tester, '1_home');
    await _end(tester);
  });

  testWidgets('mushaf and translation', (tester) async {
    _phone(tester);
    final state = await _state(tester, {'arabicSize': 30.0, 'showEnglish': true, 'showUrdu': false});
    await _show(tester, _app(const MushafScreen(initialPage: 1), state));
    await _shoot(tester, '2_mushaf');
    await tester.tap(find.byTooltip('Translation view'));
    await _settle(tester);
    await _shoot(tester, '3_translation');
    await _end(tester);
  });

  testWidgets('surah index', (tester) async {
    _phone(tester);
    final state = await _state(tester, {});
    await _show(tester, _app(const SurahIndexScreen(), state));
    await _shoot(tester, '4_surah_index');
    await _end(tester);
  });

  testWidgets('prayer times', (tester) async {
    _phone(tester);
    final state = await _state(tester, {});
    await _show(tester, _app(const PrayerScreen(), state));
    await _shoot(tester, '5_prayer');
    await _end(tester);
  });

  testWidgets('mp3 quran', (tester) async {
    _phone(tester);
    final state = await _state(tester, {});
    final mp3 = Mp3Controller();
    final r = Reciter(id: 1, name: 'Mishary Alafasy', server: 'https://example.com/', surahs: {for (var i = 1; i <= 114; i++) i});
    mp3.showSample(r, 2, const Duration(minutes: 12, seconds: 34), const Duration(hours: 1, minutes: 50, seconds: 12));
    await _show(tester, _app(const Mp3Screen(), state, mp3: mp3));
    await _shoot(tester, '6_mp3');
    await _end(tester);
  });

  testWidgets('tasbeeh', (tester) async {
    _phone(tester);
    final state = await _state(tester, {'tasbeehCount': 27, 'tasbeehTarget': 33});
    await _show(tester, _app(const TasbeehScreen(), state));
    await _shoot(tester, '7_tasbeeh');
    await _end(tester);
  });
}
