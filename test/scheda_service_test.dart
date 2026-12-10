import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/llm/llm_client.dart';
import 'package:guida_museale/servizi/scheda_service.dart';

import 'fakes.dart';

void main() {
  late FakeOpereRepository repo;
  late FakeLlmClient llm;
  late SchedaService servizio;

  setUp(() {
    repo = FakeOpereRepository();
    llm = FakeLlmClient();
    servizio = SchedaService(repo, llm);
  });

  test('in italiano mostra la scheda originale senza chiamare l\'LLM', () async {
    final s = await servizio.carica('001', 'it');

    expect(s.titolo, 'Notte stellata');
    expect(s.testo, operaDemo.testo);
    expect(s.lingua, 'it');
    expect(s.traduzioneFallita, isFalse);
    expect(llm.chiamate, isEmpty);
  });

  test('normalizza il codice prima di cercarlo', () async {
    await servizio.carica(' 1 ', 'it');

    expect(repo.codiciCercati, ['001']);
  });

  test('codice inesistente → OperaNonTrovataException', () async {
    expect(servizio.carica('999', 'it'), throwsA(isA<OperaNonTrovataException>()));
  });

  test('codice vuoto → OperaNonTrovataException senza interrogare il database', () async {
    await expectLater(servizio.carica('  ', 'it'), throwsA(isA<OperaNonTrovataException>()));
    expect(repo.codiciCercati, isEmpty);
  });

  test('usa la traduzione già salvata senza chiamare l\'LLM', () async {
    repo.traduzioni['1/en'] = (titolo: 'The Starry Night', testo: 'Saved text');

    final s = await servizio.carica('001', 'en');

    expect(s.titolo, 'The Starry Night');
    expect(s.testo, 'Saved text');
    expect(s.lingua, 'en');
    expect(llm.chiamate, isEmpty);
  });

  test('senza traduzione la chiede all\'LLM in JSON, la mostra e la salva', () async {
    llm.accoda('{"titolo":"The Starry Night","testo":"Van Gogh painted it."}');

    final s = await servizio.carica('001', 'en');

    expect(s.titolo, 'The Starry Night');
    expect(s.testo, 'Van Gogh painted it.');
    expect(s.traduzioneFallita, isFalse);
    expect(llm.chiamate.single.json, isTrue);
    expect(repo.traduzioni['1/en']?.titolo, 'The Starry Night');
  });

  test('LLM in errore → scheda in italiano con traduzioneFallita', () async {
    llm.errore = const LlmException('offline');

    final s = await servizio.carica('001', 'en');

    expect(s.titolo, 'Notte stellata');
    expect(s.testo, operaDemo.testo);
    expect(s.lingua, 'en');
    expect(s.traduzioneFallita, isTrue);
    expect(repo.traduzioni, isEmpty);
  });

  test('JSON non valido dall\'LLM → scheda in italiano con traduzioneFallita', () async {
    llm.accoda('non è json');

    final s = await servizio.carica('001', 'en');

    expect(s.testo, operaDemo.testo);
    expect(s.traduzioneFallita, isTrue);
    expect(repo.traduzioni, isEmpty);
  });

  test('se il salvataggio fallisce la traduzione viene mostrata lo stesso', () async {
    repo.salvataggiFalliscono = true;
    llm.accoda('{"titolo":"The Starry Night","testo":"Van Gogh painted it."}');

    final s = await servizio.carica('001', 'en');

    expect(s.titolo, 'The Starry Night');
    expect(s.traduzioneFallita, isFalse);
  });

  test('gli errori di lettura dal database arrivano a chi chiama', () async {
    repo.erroreLettura = Exception('rete assente');

    expect(
      servizio.carica('001', 'it'),
      throwsA(predicate((e) => e is Exception && e is! OperaNonTrovataException)),
    );
  });
}
