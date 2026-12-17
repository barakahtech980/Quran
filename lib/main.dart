import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'data/quran_repository.dart';
import 'providers/app_state.dart';
import 'providers/audio_controller.dart';
import 'providers/prayer_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  await state.load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: state),
        ChangeNotifierProvider<AudioController>(create: (_) => AudioController()),
        ChangeNotifierProvider<PrayerController>(create: (_) => PrayerController()),
        Provider<QuranRepository>(create: (_) => QuranRepository()),
      ],
      child: const NoorApp(),
    ),
  );
}
