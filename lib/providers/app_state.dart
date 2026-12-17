import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide settings and small pieces of user data, saved on the device.
class AppState extends ChangeNotifier {
  late final SharedPreferences _p;

  // Lives only for the current app run.
  bool splashDone = false;

  // Saved.
  bool onboarded = false;
  ThemeMode themeMode = ThemeMode.system;
  double arabicSize = 28;
  bool showUrdu = true;
  bool showEnglish = false;
  bool hanafi = true;

  /// 'surah:ayah' -> English surah name.
  Map<String, String> bookmarks = {};

  int lastSurah = 0;
  int lastAyah = 0;
  String lastSurahName = '';

  int tasbeehCount = 0;
  int tasbeehTarget = 33;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    onboarded = _p.getBool('onboarded') ?? false;
    themeMode = ThemeMode.values[(_p.getInt('theme') ?? 0).clamp(0, 2).toInt()];
    arabicSize = _p.getDouble('arabicSize') ?? 28;
    showUrdu = _p.getBool('showUrdu') ?? true;
    showEnglish = _p.getBool('showEnglish') ?? false;
    hanafi = _p.getBool('hanafi') ?? true;
    lastSurah = _p.getInt('lastSurah') ?? 0;
    lastAyah = _p.getInt('lastAyah') ?? 0;
    lastSurahName = _p.getString('lastSurahName') ?? '';
    tasbeehCount = _p.getInt('tasbeehCount') ?? 0;
    tasbeehTarget = _p.getInt('tasbeehTarget') ?? 33;
    final raw = _p.getString('bookmarks');
    if (raw != null) {
      try {
        bookmarks = Map<String, String>.from(jsonDecode(raw) as Map);
      } catch (_) {
        bookmarks = {};
      }
    }
  }

  void finishSplash() {
    splashDone = true;
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    onboarded = true;
    await _p.setBool('onboarded', true);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode m) async {
    themeMode = m;
    await _p.setInt('theme', m.index);
    notifyListeners();
  }

  Future<void> setArabicSize(double v) async {
    arabicSize = v;
    await _p.setDouble('arabicSize', v);
    notifyListeners();
  }

  Future<void> setTranslations({required bool urdu, required bool english}) async {
    showUrdu = urdu;
    showEnglish = english;
    await _p.setBool('showUrdu', urdu);
    await _p.setBool('showEnglish', english);
    notifyListeners();
  }

  Future<void> setHanafi(bool v) async {
    hanafi = v;
    await _p.setBool('hanafi', v);
    notifyListeners();
  }

  // Bookmarks ---------------------------------------------------------------

  bool isBookmarked(int surah, int ayah) => bookmarks.containsKey('$surah:$ayah');

  Future<void> toggleBookmark(int surah, int ayah, String surahEnglish) async {
    final key = '$surah:$ayah';
    if (bookmarks.containsKey(key)) {
      bookmarks.remove(key);
    } else {
      bookmarks[key] = surahEnglish;
    }
    await _p.setString('bookmarks', jsonEncode(bookmarks));
    notifyListeners();
  }

  // Last read ---------------------------------------------------------------

  void setLastRead(int surah, int ayah, String surahName) {
    if (surah == lastSurah && ayah == lastAyah) return;
    lastSurah = surah;
    lastAyah = ayah;
    lastSurahName = surahName;
    _p.setInt('lastSurah', surah);
    _p.setInt('lastAyah', ayah);
    _p.setString('lastSurahName', surahName);
    // Safe to call while a screen is closing.
    scheduleMicrotask(notifyListeners);
  }

  // Tasbeeh -----------------------------------------------------------------

  void setTasbeehCount(int v) {
    tasbeehCount = v;
    _p.setInt('tasbeehCount', v);
    notifyListeners();
  }

  void setTasbeehTarget(int v) {
    tasbeehTarget = v;
    _p.setInt('tasbeehTarget', v);
    notifyListeners();
  }
}
