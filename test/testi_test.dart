import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/l10n/testi.dart';
import 'package:guida_museale/lingue.dart';

void main() {
  test('ogni testo esiste e non è vuoto in ogni lingua', () {
    for (final lingua in lingueSupportate) {
      for (final testo in Testo.values) {
        expect(t(lingua, testo), isNotEmpty, reason: '$lingua / ${testo.name}');
      }
    }
  });

  test('i testi cambiano con la lingua', () {
    expect(t('it', Testo.apri), 'Apri');
    expect(t('en', Testo.apri), 'Open');
  });

  test('domandeRimaste ha il segnaposto {n} in ogni lingua', () {
    for (final lingua in lingueSupportate) {
      expect(t(lingua, Testo.domandeRimaste), contains('{n}'), reason: lingua);
    }
  });

  test('lingua sconosciuta → testi in inglese', () {
    expect(t('ja', Testo.apri), 'Open');
  });
}
