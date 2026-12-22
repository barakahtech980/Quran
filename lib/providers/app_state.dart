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
  int fontStyle = 0; // 0 = Amiri Quran, 1 = Scheherazade New
  bool showUrdu = true;
  bool showEnglish = false;
  bool hanafi = true;
  bool vibrate = true;

  /// 'surah:ayah' -> 'English surah name|page'.
  Map<String, String> bookmarks = {};
  int bookmarkRev = 0;

  int lastPage = 0;
  int lastSurah = 0;
  String lastSurahName = '';
  String lastSurahArabic = '';

  int tasbeehCount = 0;
  int tasbeehTarget = 33;
  int mp3Reciter = 0;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    onboarded = _p.getBool('onboarded') ?? false;
    themeMode = ThemeMode.values[(_p.getInt('theme') ?? 0).clamp(0, 2).toInt()];
    arabicSize = _p.getDouble('arabicSize') ?? 28;
    fontStyle = _p.getInt('fontStyle') ?? 0;
    showUrdu = _p.getBool('showUrdu') ?? true;
    showEnglish = _p.getBool('showEnglish') ?? false;
    hanafi = _p.getBool('hanafi') ?? true;
    vibrate = _p.getBool('vibrate') ?? true;
    lastPage = _p.getInt('lastPage') ?? 0;
    lastSurah = _p.getInt('lastSurah') ?? 0;
    lastSurahName = _p.getString('lastSurahName') ?? '';
    lastSurahArabic = _p.getString('lastSurahArabic') ?? '';
    tasbeehCount = _p.getInt('tasbeehCount') ?? 0;
    tasbeehTarget = _p.getInt('tasbeehTarget') ?? 33;
    mp3Reciter = _p.getInt('mp3Reciter') ?? 0;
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

  Future<void> setFontStyle(int v) async {
    fontStyle = v;
    await _p.setInt('fontStyle', v);
    notifyListeners();
  }

  Future<void> setVibrate(bool v) async {
    vibrate = v;
    await _p.setBool('vibrate', v);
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

  Future<void> toggleBookmark(int surah, int ayah, String surahEnglish, int page) async {
    final key = '$surah:$ayah';
    if (bookmarks.containsKey(key)) {
      bookmarks.remove(key);
    } else {
      bookmarks[key] = '$surahEnglish|$page';
    }
    bookmarkRev++;
    await _p.setString('bookmarks', jsonEncode(bookmarks));
    notifyListeners();
  }

  // Last read ---------------------------------------------------------------

  void setLastRead(int page, int surah, String english, String arabic) {
    if (page == lastPage && surah == lastSurah && arabic == lastSurahArabic) return;
    lastPage = page;
    lastSurah = surah;
    lastSurahName = english;
    lastSurahArabic = arabic;
    _p.setInt('lastPage', page);
    _p.setInt('lastSurah', surah);
    _p.setString('lastSurahName', english);
    _p.setString('lastSurahArabic', arabic);
    // Safe to call while a screen is closing.
    scheduleMicrotask(notifyListeners);
  }

  Future<void> setMp3Reciter(int id) async {
    mp3Reciter = id;
    await _p.setInt('mp3Reciter', id);
    notifyListeners();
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
