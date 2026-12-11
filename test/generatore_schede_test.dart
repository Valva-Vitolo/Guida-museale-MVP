import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/llm/llm_client.dart';
import 'package:guida_museale/llm/prompt.dart';
import 'package:guida_museale/models/curatore.dart';
import 'package:guida_museale/models/opera.dart';
import 'package:guida_museale/servizi/generatore_schede.dart';

import 'fakes.dart';

String _risposta({Object? testo = 'Statua in legno.', Object? daVerificare = const <String>[]}) =>
    jsonEncode({'fatti': <String>[], 'testo': testo, 'da_verificare': daVerificare});

void main() {
  group('messaggiScheda', () {
    test('manda all\'LLM i dati e gli appunti del curatore', () {
      final m = messaggiScheda(titolo: 'T', autore: 'A', anno: '1700', appunti: 'legno, 112 cm');

      expect(m.first.ruolo, 'system');
      expect(m.last.ruolo, 'user');
      expect(
        jsonDecode(m.last.contenuto),
        {'titolo': 'T', 'autore': 'A', 'anno': '1700', 'appunti': 'legno, 112 cm'},
      );
    });

    test('senza anno il campo non viene mandato', () {
      final m = messaggiScheda(titolo: 'T', autore: 'A', appunti: 'legno');

      expect(jsonDecode(m.last.contenuto), isNot(contains('anno')));
    });
  });

  group('GeneratoreSchede', () {
    Future<SchedaGenerata> genera(FakeLlmClient llm) =>
        GeneratoreSchede(llm).genera(titolo: 'T', autore: 'A', appunti: 'legno');

    test('restituisce testo e punti da verificare, chiedendo JSON', () async {
      final llm = FakeLlmClient([
        _risposta(testo: ' Statua in legno. ', daVerificare: ['Altezza: 112 o 121 cm', ' ']),
      ]);

      final scheda = await genera(llm);

      expect(scheda.testo, 'Statua in legno.');
      expect(scheda.daVerificare, ['Altezza: 112 o 121 cm']);
      expect(llm.chiamate.single.json, isTrue);
    });

    test('toglie il Markdown e trasforma i "\\n" letterali in a capo', () async {
      final llm = FakeLlmClient([_risposta(testo: r'Una **statua**.\n\nIn *legno*.')]);

      expect((await genera(llm)).testo, 'Una statua.\n\nIn legno.');
    });

    for (final (caso, risposta) in [
      ('testo vuoto', _risposta(testo: '  ')),
      ('testo mancante', _risposta(testo: null)),
      ('punti da verificare mancanti', _risposta(daVerificare: null)),
      ('risposta non JSON', 'ecco la scheda'),
      ('JSON che non è un oggetto', '["a"]'),
    ]) {
      test('$caso → LlmException', () {
        expect(genera(FakeLlmClient([risposta])), throwsA(isA<LlmException>()));
      });
    }

    test('LLM non raggiungibile → LlmException', () {
      final llm = FakeLlmClient()..errore = const LlmException('rete assente');

      expect(genera(llm), throwsA(isA<LlmException>()));
    });
  });

  group('primoCodiceLibero', () {
    Opera opera(String codice) =>
        Opera(id: 1, codice: codice, titolo: 'T', autore: 'A', testo: 'x');

    test('senza opere è 001', () => expect(primoCodiceLibero([]), '001'));

    test('riempie il primo buco', () {
      expect(primoCodiceLibero([opera('001'), opera('002'), opera('004')]), '003');
    });

    test('ignora i codici non numerici', () {
      expect(primoCodiceLibero([opera('001'), opera('A-2')]), '002');
    });
  });

  group('stato della scheda', () {
    Map<String, dynamic> riga([Map<String, dynamic> extra = const {}]) =>
        {'id': 1, 'codice': '001', 'titolo': 'T', 'autore': 'A', 'testo': 'x', ...extra};

    test('letto dal database', () {
      expect(Opera.fromMap(riga({'stato': 'bozza'})).pubblicata, isFalse);
      expect(Opera.fromMap(riga({'stato': 'pubblicata'})).pubblicata, isTrue);
    });

    test('senza la colonna (curatore.sql non eseguito) l\'opera è pubblicata', () {
      expect(Opera.fromMap(riga()).pubblicata, isTrue);
    });

    test('i dati del curatore usano i nomi delle colonne', () {
      const dati = DatiOpera(
        codice: '007',
        titolo: 'T',
        autore: 'A',
        immagineUrl: 'https://example.org/a.jpg',
        testo: 'x',
        pubblicata: false,
      );

      expect(dati.toMap(), {
        'codice': '007',
        'titolo': 'T',
        'autore': 'A',
        'anno': null,
        'immagine_url': 'https://example.org/a.jpg',
        'testo': 'x',
        'stato': 'bozza',
      });
    });
  });
}
