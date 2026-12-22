class Surah {
  final int number;
  final String name;
  final String englishName;
  final String translation;
  final int ayahCount;
  final String revelation;

  const Surah({
    required this.number,
    required this.name,
    required this.englishName,
    required this.translation,
    required this.ayahCount,
    required this.revelation,
  });

  factory Surah.fromJson(Map<String, dynamic> j) => Surah(
        number: j['number'] as int,
        name: j['name'] as String,
        englishName: j['englishName'] as String,
        translation: j['englishNameTranslation'] as String,
        ayahCount: j['numberOfAyahs'] as int,
        revelation: j['revelationType'] as String,
      );
}

class Ayah {
  /// Number in the whole Quran (1..6236). Used for audio files.
  final int global;

  /// Number inside its Surah.
  final int number;
  final int surahNumber;
  final String surahName;
  final String surahEnglish;
  final String arabic;
  final String urdu;
  final String english;
  final int juz;
  final int page;

  const Ayah({
    required this.global,
    required this.number,
    required this.surahNumber,
    required this.surahName,
    required this.surahEnglish,
    required this.arabic,
    required this.urdu,
    required this.english,
    required this.juz,
    required this.page,
  });

  Ayah withTranslation(PageTranslation? t) {
    if (t == null) return this;
    return Ayah(
      global: global,
      number: number,
      surahNumber: surahNumber,
      surahName: surahName,
      surahEnglish: surahEnglish,
      arabic: arabic,
      urdu: t.urdu,
      english: t.english,
      juz: juz,
      page: page,
    );
  }
}

/// Urdu and English text of one verse.
class PageTranslation {
  final String urdu;
  final String english;

  const PageTranslation({required this.urdu, required this.english});
}

/// The "Ayah of the day" shown on the home screen.
class DayAyah {
  final String arabic;
  final String english;
  final String reference;
  final int page;

  const DayAyah({
    required this.arabic,
    required this.english,
    required this.reference,
    required this.page,
  });
}
