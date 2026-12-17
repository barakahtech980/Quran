import 'dart:math' as math;

/// Page (1..604, Madani Mushaf) on which each Surah starts.
const List<int> surahStartPages = [
  1, 2, 50, 77, 106, 128, 151, 177, 187, 208, //
  221, 235, 249, 255, 262, 267, 282, 293, 305, 312,
  322, 332, 342, 350, 359, 367, 377, 385, 396, 404,
  411, 415, 418, 428, 434, 440, 446, 453, 458, 467,
  477, 483, 489, 496, 499, 502, 507, 511, 515, 518,
  520, 523, 526, 528, 531, 534, 537, 542, 545, 549,
  551, 553, 554, 556, 558, 560, 562, 564, 566, 568,
  570, 572, 574, 575, 577, 578, 580, 582, 583, 585,
  586, 587, 587, 589, 590, 591, 591, 592, 593, 594,
  595, 595, 596, 596, 597, 597, 598, 598, 599, 599,
  600, 600, 601, 601, 601, 602, 602, 602, 603, 603,
  603, 604, 604, 604,
];

int juzStartPage(int juz) => juz == 1 ? 1 : 2 + (juz - 1) * 20;

int juzForPage(int page) => page < 22 ? 1 : math.min(30, ((page - 2) ~/ 20) + 1);

/// The Surah that starts on or before this page (used as a quick label).
int surahForPage(int page) {
  var s = 1;
  for (var i = 0; i < surahStartPages.length; i++) {
    if (surahStartPages[i] <= page) s = i + 1;
  }
  return s;
}

String arabicDigits(int n) {
  return n
      .toString()
      .split('')
      .map((c) => String.fromCharCode(0x0660 + int.parse(c)))
      .join();
}

/// [transliteration, Arabic] names of the 30 Paras.
const List<List<String>> juzNames = [
  ['Alif Lam Meem', 'آلم'],
  ['Sayaqool', 'سَيَقُولُ'],
  ['Tilkal Rusul', 'تِلْكَ الرُّسُلُ'],
  ['Lan Tana Loo', 'لَن تَنَالُوا'],
  ['Wal Mohsanat', 'وَالْمُحْصَنَاتُ'],
  ['La Yuhibbullah', 'لَا يُحِبُّ اللَّهُ'],
  ['Wa Iza Samiu', 'وَإِذَا سَمِعُوا'],
  ['Wa Lau Annana', 'وَلَوْ أَنَّنَا'],
  ['Qalal Malao', 'قَالَ الْمَلَأُ'],
  ['Wa A\'lamu', 'وَاعْلَمُوا'],
  ['Yatazeroon', 'يَعْتَذِرُونَ'],
  ['Wa Mamin Dabbah', 'وَمَا مِن دَابَّةٍ'],
  ['Wa Ma Ubrioo', 'وَمَا أُبَرِّئُ'],
  ['Rubama', 'رُبَمَا'],
  ['Subhanallazi', 'سُبْحَانَ الَّذِي'],
  ['Qal Alam', 'قَالَ أَلَمْ'],
  ['Iqtarabo', 'اقْتَرَبَ'],
  ['Qad Aflaha', 'قَدْ أَفْلَحَ'],
  ['Wa Qalallazina', 'وَقَالَ الَّذِينَ'],
  ['A\'man Khalaqa', 'أَمَّنْ خَلَقَ'],
  ['Utlu Ma Oohi', 'اتْلُ مَا أُوحِيَ'],
  ['Wa Manyaqnut', 'وَمَن يَقْنُتْ'],
  ['Wa Mali', 'وَمَا لِيَ'],
  ['Faman Azlam', 'فَمَنْ أَظْلَمُ'],
  ['Elahe Yuraddo', 'إِلَيْهِ يُرَدُّ'],
  ['Ha Meem', 'حم'],
  ['Qala Fama Khatbukum', 'قَالَ فَمَا خَطْبُكُمْ'],
  ['Qad Sami Allah', 'قَدْ سَمِعَ اللَّهُ'],
  ['Tabarakallazi', 'تَبَارَكَ الَّذِي'],
  ['Amma', 'عَمَّ'],
];
