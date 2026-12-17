import 'package:flutter_test/flutter_test.dart';
import 'package:noor_e_quran/data/models.dart';

void main() {
  test('Surah.fromJson reads alquran.cloud format', () {
    final s = Surah.fromJson({
      'number': 1,
      'name': 'x',
      'englishName': 'Al-Faatiha',
      'englishNameTranslation': 'The Opening',
      'numberOfAyahs': 7,
      'revelationType': 'Meccan',
    });
    expect(s.number, 1);
    expect(s.ayahCount, 7);
    expect(s.englishName, 'Al-Faatiha');
  });
}
