import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/mp3_repository.dart';
import 'data/quran_repository.dart';
import 'providers/app_state.dart';
import 'providers/audio_controller.dart';
import 'providers/mp3_controller.dart';
import 'providers/prayer_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // All fonts are bundled in google_fonts/, so nothing is downloaded at run time.
  GoogleFonts.config.allowRuntimeFetching = false;
  final state = AppState();
  await state.load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: state),
        ChangeNotifierProvider<AudioController>(create: (_) => AudioController()),
        ChangeNotifierProvider<PrayerController>(create: (_) => PrayerController()),
        ChangeNotifierProvider<Mp3Controller>(create: (_) => Mp3Controller()),
        Provider<QuranRepository>(create: (_) => QuranRepository()),
        Provider<Mp3Repository>(create: (_) => Mp3Repository()),
      ],
      child: const NoorApp(),
    ),
  );
}
