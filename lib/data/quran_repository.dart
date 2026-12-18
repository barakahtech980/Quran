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

  /// All verses on one Mushaf page (1..604). The Arabic text is required;
  /// the translations are loaded too, but the page still opens without them.
  Future<List<Ayah>> pageAyahs(int page) async {
    final arJson = await _getJson(
      'page_${page}_ar.json',
      '${AppConstants.apiBase}/page/$page/quran-uthmani',
    );
    final ar = _ayahList(arJson);
    final surahInfo = _surahsOnPage(arJson);

    List? ur;
    List? en;
    try {
      final j = await _getJson(
        'page_${page}_ur.json',
        '${AppConstants.apiBase}/page/$page/ur.jalandhry',
      );
      ur = _ayahList(j);
    } catch (_) {}
    try {
      final j = await _getJson(
        'page_${page}_en.json',
        '${AppConstants.apiBase}/page/$page/en.sahih',
      );
      en = _ayahList(j);
    } catch (_) {}

    var surahIdx = 0;
    return List.generate(ar.length, (i) {
      final a = ar[i] as Map<String, dynamic>;
      // Normally every verse carries its Surah. If not, walk the Surahs of
      // the page in order and move on whenever a new Surah starts (verse 1).
      if (i > 0 && (a['numberInSurah'] as int) == 1 && surahIdx < surahInfo.length - 1) {
        surahIdx++;
      }
      final s = (a['surah'] as Map<String, dynamic>?) ??
          (surahInfo.isNotEmpty ? surahInfo[surahIdx] : const <String, dynamic>{});
      final surahNumber = (s['number'] as int?) ?? 0;
      final number = a['numberInSurah'] as int;
      var arabic = a['text'] as String;
      if (number == 1 && surahNumber != 1 && surahNumber != 9) {
        arabic = _stripBismillah(arabic);
      }
      String text(List? list) {
        if (list == null || i >= list.length) return '';
        return ((list[i] as Map<String, dynamic>)['text'] as String?) ?? '';
      }

      return Ayah(
        global: a['number'] as int,
        number: number,
        surahNumber: surahNumber,
        surahName: (s['name'] as String?) ?? '',
        surahEnglish: (s['englishName'] as String?) ?? '',
        arabic: arabic,
        urdu: text(ur),
        english: text(en),
        juz: (a['juz'] as int?) ?? 0,
        page: (a['page'] as int?) ?? page,
      );
    });
  }

  List<Map<String, dynamic>> _surahsOnPage(dynamic json) {
    try {
      final data = json['data'];
      final map = (data is Map ? data : (data as List).first)['surahs'];
      if (map is Map) {
        final keys = map.keys.toList()
          ..sort((a, b) => int.parse('$a').compareTo(int.parse('$b')));
        return [for (final k in keys) Map<String, dynamic>.from(map[k] as Map)];
      }
    } catch (_) {}
    return const [];
  }

  List _ayahList(dynamic json) {
    final data = json['data'];
    if (data is Map) return data['ayahs'] as List;
    // Some responses wrap the edition in a list.
    return (data as List).first['ayahs'] as List;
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
