import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/models/opera.dart';

void main() {
  group('normalizzaCodice', () {
    test('toglie gli spazi e completa con gli zeri', () {
      expect(normalizzaCodice(' 12 '), '012');
    });

    test('lascia invariato un codice già corretto', () {
      expect(normalizzaCodice('001'), '001');
    });

    test('toglie gli spazi in mezzo', () {
      expect(normalizzaCodice('0 0 5'), '005');
    });

    test('stringa vuota resta vuota', () {
      expect(normalizzaCodice(''), '');
      expect(normalizzaCodice('   '), '');
    });

    test('non tocca i codici con lettere', () {
      expect(normalizzaCodice('A7'), 'A7');
    });

    test('non accorcia i codici numerici lunghi', () {
      expect(normalizzaCodice('1234'), '1234');
    });
  });

  group('Opera.fromMap', () {
    test('legge una riga della tabella opere', () {
      final o = Opera.fromMap({
        'id': 1,
        'codice': '001',
        'titolo': 'Notte stellata',
        'autore': 'Vincent van Gogh',
        'anno': '1889',
        'immagine_url': 'https://example.org/a.jpg',
        'testo': 'Scheda',
      });

      expect(o.id, 1);
      expect(o.codice, '001');
      expect(o.titolo, 'Notte stellata');
      expect(o.autore, 'Vincent van Gogh');
      expect(o.anno, '1889');
      expect(o.immagineUrl, 'https://example.org/a.jpg');
      expect(o.testo, 'Scheda');
    });

    test('anno e immagine possono mancare', () {
      final o = Opera.fromMap({
        'id': 2,
        'codice': '002',
        'titolo': 'T',
        'autore': 'A',
        'anno': null,
        'immagine_url': null,
        'testo': 'x',
      });

      expect(o.anno, isNull);
      expect(o.immagineUrl, isNull);
    });
  });
}
