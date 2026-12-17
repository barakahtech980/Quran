import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';
import 'models.dart';

/// Loads Quran data from alquran.cloud and caches every response on the
/// device, so a page works offline after it was opened once.
class QuranRepository {
  static const _editions = 'quran-uthmani,ur.jalandhry,en.sahih';
  static const _prefix = 'quran_cache_';

  Future<List<Surah>> surahs() async {
    final json = await _getJson('surahs.json', '${AppConstants.apiBase}/surah');
    return (json['data'] as List)
        .map((e) => Surah.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// All verses on one Mushaf page (1..604) with both translations.
  Future<List<Ayah>> pageAyahs(int page) async {
    final json = await _getJson(
      'page_$page.json',
      '${AppConstants.apiBase}/page/$page/editions/$_editions',
    );
    final eds = json['data'] as List;
    final ar = eds[0]['ayahs'] as List;
    final ur = eds[1]['ayahs'] as List;
    final en = eds[2]['ayahs'] as List;
    return List.generate(ar.length, (i) {
      final a = ar[i] as Map<String, dynamic>;
      final s = a['surah'] as Map<String, dynamic>;
      final surahNumber = s['number'] as int;
      final number = a['numberInSurah'] as int;
      var arabic = a['text'] as String;
      if (number == 1 && surahNumber != 1 && surahNumber != 9) {
        arabic = _stripBismillah(arabic);
      }
      return Ayah(
        global: a['number'] as int,
        number: number,
        surahNumber: surahNumber,
        surahName: s['name'] as String,
        surahEnglish: s['englishName'] as String,
        arabic: arabic,
        urdu: (ur[i] as Map<String, dynamic>)['text'] as String,
        english: (en[i] as Map<String, dynamic>)['text'] as String,
        juz: (a['juz'] as int?) ?? 0,
        page: (a['page'] as int?) ?? page,
      );
    });
  }

  Future<DayAyah> ayahOfDay(DateTime day) async {
    final dayOfYear = day.difference(DateTime(day.year, 1, 1)).inDays;
    final n = (dayOfYear * 53 + day.year) % 6236 + 1;
    final json = await _getJson(
      'day_$n.json',
      '${AppConstants.apiBase}/ayah/$n/editions/quran-uthmani,en.sahih',
    );
    final eds = json['data'] as List;
    final a = eds[0] as Map<String, dynamic>;
    final s = a['surah'] as Map<String, dynamic>;
    final surahNumber = s['number'] as int;
    final number = a['numberInSurah'] as int;
    var arabic = a['text'] as String;
    if (number == 1 && surahNumber != 1 && surahNumber != 9) {
      arabic = _stripBismillah(arabic);
    }
    return DayAyah(
      arabic: arabic,
      english: (eds[1] as Map<String, dynamic>)['text'] as String,
      reference: '${s['englishName']} $surahNumber:$number',
      page: (a['page'] as int?) ?? 1,
    );
  }

  Future<void> clearCache() async {
    try {
      final dir = await getApplicationSupportDirectory();
      for (final e in dir.listSync()) {
        if (e is File && e.uri.pathSegments.last.startsWith(_prefix)) {
          e.deleteSync();
        }
      }
    } catch (_) {}
  }

  // ---------------------------------------------------------------------

  String _stripBismillah(String text) {
    final words = text.trim().split(' ');
    if (words.length <= 4) return text;
    final first = words.first.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '');
    // 'bism' without diacritics
    if (first != '\u0628\u0633\u0645') return text;
    return words.sublist(4).join(' ');
  }

  Future<File> _file(String name) async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/$_prefix$name');
  }

  Future<dynamic> _getJson(String cacheName, String url) async {
    try {
      final f = await _file(cacheName);
      if (await f.exists()) {
        return jsonDecode(await f.readAsString());
      }
    } catch (_) {
      // Ignore a broken cache and fetch again.
    }

    final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 25));
    if (res.statusCode != 200) {
      throw Exception('Server error ${res.statusCode}');
    }
    final body = utf8.decode(res.bodyBytes);
    final json = jsonDecode(body);
    if (json is! Map || json['code'] != 200) {
      throw Exception('Unexpected response');
    }
    try {
      final f = await _file(cacheName);
      await f.writeAsString(body);
    } catch (_) {}
    return json;
  }
}
