import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/core/services/ayah_reveal_sequence.dart';

void main() {
  test('words reveal in order without changing whitespace or Arabic marks', () {
    const ayah = 'ٱلْحَمْدُ   لِلَّهِ\nالرَّحْمَٰنِ الرَّحِيمِ';
    expect(AyahRevealSequence.words(ayah), [
      'ٱلْحَمْدُ',
      'لِلَّهِ',
      'الرَّحْمَٰنِ',
      'الرَّحِيمِ',
    ]);

    expect(AyahRevealSequence.visibleText(ayah, 0), '');
    expect(AyahRevealSequence.visibleText(ayah, 1), 'ٱلْحَمْدُ');
    expect(AyahRevealSequence.visibleText(ayah, 2), 'ٱلْحَمْدُ   لِلَّهِ');
    expect(
      AyahRevealSequence.visibleText(ayah, 3),
      'ٱلْحَمْدُ   لِلَّهِ\nالرَّحْمَٰنِ',
    );
    expect(AyahRevealSequence.visibleText(ayah, 4), ayah);
    expect(AyahRevealSequence.visibleText(ayah, 99), ayah);
    expect(AyahRevealSequence.words(ayah).join(' '), contains('لِلَّهِ'));
  });

  test('ending covers odd and single-word ayahs', () {
    const oneWordAyah = 'قُلْ';
    const oddWordAyah = 'هُوَ اللَّهُ أَحَدٌ';

    expect(AyahRevealSequence.wordCount(oneWordAyah), 1);
    expect(AyahRevealSequence.visibleText(oneWordAyah, 1), oneWordAyah);
    expect(AyahRevealSequence.visibleText(oneWordAyah, 2), oneWordAyah);

    expect(AyahRevealSequence.wordCount(oddWordAyah), 3);
    expect(AyahRevealSequence.visibleText(oddWordAyah, 2), 'هُوَ اللَّهُ');
    expect(AyahRevealSequence.visibleText(oddWordAyah, 3), oddWordAyah);
    expect(AyahRevealSequence.clampVisibleWords(oddWordAyah, 99), 3);
    expect(AyahRevealSequence.clampVisibleWords(oddWordAyah, -4), 0);
  });
}
