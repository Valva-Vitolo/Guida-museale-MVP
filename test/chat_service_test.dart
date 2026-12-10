import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/llm/llm_client.dart';
import 'package:guida_museale/llm/prompt.dart';
import 'package:guida_museale/servizi/chat_service.dart';

import 'fakes.dart';

void main() {
  late FakeOpereRepository repo;
  late FakeLlmClient llm;

  ChatService crea({int limite = 20}) =>
      ChatService(opera: operaDemo, llm: llm, repo: repo, limite: limite);

  setUp(() {
    repo = FakeOpereRepository();
    llm = FakeLlmClient();
  });

  test('manda all\'LLM il prompt dell\'opera e la domanda, e restituisce la risposta', () async {
    llm.accoda('Van Gogh.');
    final chat = crea();

    final r = await chat.chiedi('Chi è l\'autore?');

    expect(r, 'Van Gogh.');
    final inviati = llm.chiamate.single.messaggi;
    expect(inviati.map((m) => m.ruolo), ['system', 'user']);
    expect(inviati.first.contenuto, promptSistemaChat(operaDemo));
    expect(inviati.last.contenuto, startsWith('Chi è l\'autore?'));
    expect(inviati.last.contenuto, contains(promemoriaLingua));
    expect(llm.chiamate.single.json, isFalse);
  });

  test('la cronologia contiene domande e risposte, senza il messaggio di sistema', () async {
    llm
      ..accoda('Van Gogh.')
      ..accoda('Nel 1889.');
    final chat = crea();

    await chat.chiedi('Chi è l\'autore?');
    await chat.chiedi('Quando?');

    expect(chat.cronologia.map((m) => (m.ruolo, m.contenuto)), [
      ('user', 'Chi è l\'autore?'),
      ('assistant', 'Van Gogh.'),
      ('user', 'Quando?'),
      ('assistant', 'Nel 1889.'),
    ]);
    expect(() => chat.cronologia.add(const MessaggioLlm('user', 'x')), throwsUnsupportedError);
  });

  test('solo l\'ultima domanda inviata porta il promemoria sulla lingua', () async {
    llm
      ..accoda('Van Gogh.')
      ..accoda('Nel 1889.');
    final chat = crea();

    await chat.chiedi('Chi è l\'autore?');
    await chat.chiedi('Quando?');

    final inviati = llm.chiamate.last.messaggi;
    expect(inviati[1].contenuto, 'Chi è l\'autore?');
    expect(inviati.last.contenuto, 'Quando?\n\n$promemoriaLingua');
  });

  test('la seconda domanda porta con sé la conversazione precedente', () async {
    llm
      ..accoda('Van Gogh.')
      ..accoda('Nel 1889.');
    final chat = crea();

    await chat.chiedi('Chi è l\'autore?');
    await chat.chiedi('Quando?');

    expect(llm.chiamate.last.messaggi.map((m) => m.ruolo),
        ['system', 'user', 'assistant', 'user']);
  });

  test('le domande rimaste partono da 20 e scendono a ogni risposta', () async {
    llm.accoda('ok');
    final chat = crea();
    expect(chat.domandeRimaste, 20);

    await chat.chiedi('Domanda');

    expect(chat.domandeRimaste, 19);
  });

  test('raggiunto il limite lancia LimiteRaggiuntoException senza chiamare l\'LLM', () async {
    llm.accoda('ok');
    final chat = crea(limite: 1);
    await chat.chiedi('Prima');

    await expectLater(chat.chiedi('Seconda'), throwsA(isA<LimiteRaggiuntoException>()));
    expect(llm.chiamate, hasLength(1));
    expect(chat.domandeRimaste, 0);
  });

  test('se l\'LLM fallisce l\'errore arriva a chi chiama e la domanda non conta', () async {
    llm.errore = const LlmException('offline');
    final chat = crea();

    await expectLater(chat.chiedi('Domanda'), throwsA(isA<LlmException>()));

    expect(chat.cronologia, isEmpty);
    expect(chat.domandeRimaste, 20);
  });

  test('dopo un errore si può riprovare la stessa domanda', () async {
    llm.errore = const LlmException('offline');
    final chat = crea();
    await expectLater(chat.chiedi('Domanda'), throwsA(isA<LlmException>()));

    llm
      ..errore = null
      ..accoda('Risposta');
    final r = await chat.chiedi('Domanda');

    expect(r, 'Risposta');
    expect(llm.chiamate.last.messaggi.map((m) => m.ruolo), ['system', 'user']);
  });

  test('domanda vuota o di soli spazi → ArgumentError', () async {
    final chat = crea();

    expect(() => chat.chiedi(''), throwsArgumentError);
    expect(() => chat.chiedi('   '), throwsArgumentError);
    expect(llm.chiamate, isEmpty);
  });

  test('la domanda viene ripulita dagli spazi', () async {
    llm.accoda('ok');
    final chat = crea();

    await chat.chiedi('  Chi è?  ');

    expect(llm.chiamate.single.messaggi.last.contenuto, 'Chi è?\n\n$promemoriaLingua');
    expect(chat.cronologia.first.contenuto, 'Chi è?');
  });

  test('toglie dalla risposta la formattazione Markdown che la chat non sa mostrare', () async {
    llm.accoda('La tecnica è lo **sfumato**, cioè __passaggi morbidi__ e *luce* diffusa. Vedi `nota`.');
    final chat = crea();

    final r = await chat.chiedi('Perché sorride?');

    expect(r, 'La tecnica è lo sfumato, cioè passaggi morbidi e luce diffusa. Vedi nota.');
    expect(chat.cronologia.last.contenuto, r);
  });

  test('non tocca gli asterischi isolati', () async {
    llm.accoda('Misura 77 * 53 cm.');
    final chat = crea();

    expect(await chat.chiedi('Misure?'), 'Misura 77 * 53 cm.');
  });

  test('ogni risposta viene salvata nel database', () async {
    llm.accoda('Van Gogh.');
    final chat = crea();

    await chat.chiedi('Chi è l\'autore?');
    await pumpEventQueue();

    expect(repo.domandeSalvate.single,
        (operaId: 1, domanda: 'Chi è l\'autore?', risposta: 'Van Gogh.'));
  });

  test('se il salvataggio fallisce la risposta arriva lo stesso', () async {
    repo.salvataggiFalliscono = true;
    llm.accoda('Van Gogh.');
    final chat = crea();

    expect(await chat.chiedi('Chi è l\'autore?'), 'Van Gogh.');
    await pumpEventQueue();
  });
}
