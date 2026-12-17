import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../core/constants.dart';
import 'models.dart';

/// Loads Quran data from alquran.cloud and caches every response on the
/// device, so a Surah or Para works offline after it was opened once.
class QuranRepository {
  static const _editions = 'quran-uthmani,ur.jalandhry,en.sahih';
  static const _prefix = 'quran_cache_';

  Future<List<Surah>> surahs() async {
    final json = await _getJson('surahs.json', '${AppConstants.apiBase}/surah');
    return (json['data'] as List)
        .map((e) => Surah.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Ayah>> surahAyahs(int n) async {
    final json = await _getJson(
      'surah_$n.json',
      '${AppConstants.apiBase}/surah/$n/editions/$_editions',
    );
    final eds = json['data'] as List;
    final head = eds[0] as Map<String, dynamic>;
    return _build(
      eds[0]['ayahs'] as List,
      eds[1]['ayahs'] as List,
      eds[2]['ayahs'] as List,
      fixedSurah: head['number'] as int,
      fixedName: head['name'] as String,
      fixedEnglish: head['englishName'] as String,
    );
  }

  Future<List<Ayah>> juzAyahs(int n) async {
    final r = await Future.wait([
      _getJson('juz_${n}_ar.json', '${AppConstants.apiBase}/juz/$n/quran-uthmani'),
      _getJson('juz_${n}_ur.json', '${AppConstants.apiBase}/juz/$n/ur.jalandhry'),
      _getJson('juz_${n}_en.json', '${AppConstants.apiBase}/juz/$n/en.sahih'),
    ]);
    return _build(
      r[0]['data']['ayahs'] as List,
      r[1]['data']['ayahs'] as List,
      r[2]['data']['ayahs'] as List,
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

  List<Ayah> _build(
    List ar,
    List ur,
    List en, {
    int? fixedSurah,
    String? fixedName,
    String? fixedEnglish,
  }) {
    return List.generate(ar.length, (i) {
      final a = ar[i] as Map<String, dynamic>;
      final s = a['surah'] as Map<String, dynamic>?;
      final surahNumber = (s?['number'] as int?) ?? fixedSurah ?? 0;
      final number = a['numberInSurah'] as int;
      var arabic = a['text'] as String;
      // The first verse of most Surahs starts with the Bismillah. We show it
      // separately in the Surah header, so remove it from the verse text.
      if (number == 1 && surahNumber != 1 && surahNumber != 9) {
        arabic = _stripBismillah(arabic);
      }
      return Ayah(
        global: a['number'] as int,
        number: number,
        surahNumber: surahNumber,
        surahName: (s?['name'] as String?) ?? fixedName ?? '',
        surahEnglish: (s?['englishName'] as String?) ?? fixedEnglish ?? '',
        arabic: arabic,
        urdu: (ur[i] as Map<String, dynamic>)['text'] as String,
        english: (en[i] as Map<String, dynamic>)['text'] as String,
        juz: (a['juz'] as int?) ?? 0,
      );
    });
  }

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
