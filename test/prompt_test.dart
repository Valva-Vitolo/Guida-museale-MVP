import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/llm/prompt.dart';
import 'package:guida_museale/models/opera.dart';

const _opera = Opera(
  id: 1,
  codice: '001',
  titolo: 'Notte stellata',
  autore: 'Vincent van Gogh',
  anno: '1889',
  testo: 'Van Gogh dipinse la Notte stellata a Saint-Rémy.',
);

void main() {
  test('il prompt della chat contiene i dati e la scheda dell\'opera', () {
    final p = promptSistemaChat(_opera);

    expect(p, contains('Notte stellata'));
    expect(p, contains('Vincent van Gogh'));
    expect(p, contains('1889'));
    expect(p, contains(_opera.testo));
  });

  test('il prompt chiude con la regola sulla lingua della risposta', () {
    final ultimaRiga = promptSistemaChat(_opera).trim().split('\n').last;

    expect(ultimaRiga, contains('lingua della domanda'));
    expect(ultimaRiga, contains('italiano'));
  });

  test('il prompt della chat funziona anche senza anno', () {
    const senzaAnno = Opera(id: 2, codice: '002', titolo: 'T', autore: 'A', testo: 'x');

    expect(promptSistemaChat(senzaAnno), isNot(contains('null')));
  });

  test('la traduzione indica la lingua di arrivo e contiene titolo e testo', () {
    final m = messaggiTraduzione(_opera, 'de');

    expect(m.first.ruolo, 'system');
    expect(m.first.contenuto, contains('Deutsch'));
    expect(m.last.ruolo, 'user');
    expect(m.last.contenuto, contains('Notte stellata'));
    expect(m.last.contenuto, contains(_opera.testo));
  });

  group('leggiTraduzione', () {
    test('legge titolo e testo', () {
      final r = leggiTraduzione('{"titolo":"Starry Night","testo":"Oil on canvas"}');

      expect(r.titolo, 'Starry Night');
      expect(r.testo, 'Oil on canvas');
    });

    test('campo mancante → FormatException', () {
      expect(() => leggiTraduzione('{"titolo":"x"}'), throwsFormatException);
    });

    test('campo vuoto → FormatException', () {
      expect(() => leggiTraduzione('{"titolo":"x","testo":"  "}'), throwsFormatException);
    });

    test('testo che non è JSON → FormatException', () {
      expect(() => leggiTraduzione('non json'), throwsFormatException);
    });

    test('JSON che non è un oggetto → FormatException', () {
      expect(() => leggiTraduzione('["a"]'), throwsFormatException);
    });
  });
}
