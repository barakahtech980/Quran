import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class Reciter {
  final int id;
  final String name;

  /// Folder URL, for example https://server8.mp3quran.net/afs/
  final String server;
  final Set<int> surahs;

  const Reciter({
    required this.id,
    required this.name,
    required this.server,
    required this.surahs,
  });

  String urlFor(int surah) => '$server${surah.toString().padLeft(3, '0')}.mp3';
}

/// Full-Surah MP3 recitations from mp3quran.net.
class Mp3Repository {
  static const _base = 'https://www.mp3quran.net/api/v3/reciters';
  static const _cacheName = 'quran_cache_mp3_reciters.json';

  Future<List<Reciter>> reciters() async {
    final file = await _file();
    String? body;
    try {
      if (await file.exists()) body = await file.readAsString();
    } catch (_) {}

    if (body == null) {
      body = await _fetch('$_base?language=eng');
      body ??= await _fetch(_base);
      if (body == null) throw Exception('Could not reach the recitation server');
      try {
        await file.writeAsString(body);
      } catch (_) {}
    }
    final list = _parse(body);
    if (list.isEmpty) throw Exception('No reciters found');
    return list;
  }

  Future<String?> _fetch(String url) async {
    try {
      final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 25));
      if (res.statusCode == 200) return utf8.decode(res.bodyBytes);
    } catch (_) {}
    return null;
  }

  List<Reciter> _parse(String body) {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final out = <Reciter>[];
    for (final r in (json['reciters'] as List? ?? const [])) {
      final moshafs = (r['moshaf'] as List? ?? const []);
      Map<String, dynamic>? best;
      var bestTotal = -1;
      for (final m in moshafs) {
        final total = int.tryParse('${m['surah_total']}') ?? 0;
        if (total > bestTotal) {
          bestTotal = total;
          best = m as Map<String, dynamic>;
        }
      }
      if (best == null || bestTotal < 1) continue;
      var server = '${best['server']}'.replaceFirst('http://', 'https://');
      if (!server.endsWith('/')) server = '$server/';
      final surahs = '${best['surah_list']}'
          .split(',')
          .map((e) => int.tryParse(e.trim()))
          .whereType<int>()
          .toSet();
      if (surahs.isEmpty) continue;
      out.add(
        Reciter(
          id: int.tryParse('${r['id']}') ?? out.length,
          name: '${r['name']}'.trim(),
          server: server,
          surahs: surahs,
        ),
      );
    }
    out.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return out;
  }

  Future<File> _file() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/$_cacheName');
  }
}
