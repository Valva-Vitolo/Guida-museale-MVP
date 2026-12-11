import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/app.dart';
import 'package:guida_museale/llm/llm_client.dart';
import 'package:guida_museale/models/curatore.dart';
import 'package:guida_museale/models/opera.dart';
import 'package:guida_museale/servizi/generatore_schede.dart';
import 'package:guida_museale/ui/curatore/area_curatore.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

const _bozza = Opera(
  id: 2,
  codice: '002',
  titolo: 'Madonna del Latte',
  autore: 'Bottega irpina',
  testo: 'Statua in legno.',
  pubblicata: false,
);

String _scheda(String testo, [List<String> daVerificare = const []]) =>
    jsonEncode({'fatti': <String>[], 'testo': testo, 'da_verificare': daVerificare});

Future<void> _apriArea(WidgetTester tester, Servizi servizi) async {
  await tester.pumpWidget(MaterialApp(home: AreaCuratore(servizi: servizi)));
  await tester.pumpAndSettle();
}

/// Apre l'area già collegato e da lì la scheda con questo titolo, o una nuova opera.
Future<void> _apriOpera(WidgetTester tester, Servizi servizi, {String titolo = 'Nuova opera'}) async {
  await _apriArea(tester, servizi);
  await tester.tap(find.text(titolo));
  await tester.pumpAndSettle();
}

Finder _campo(String chiave) => find.byKey(Key('campo-$chiave'));

Future<void> _scrivi(WidgetTester tester, String chiave, String testo) async {
  await tester.ensureVisible(_campo(chiave));
  await tester.enterText(_campo(chiave), testo);
}

Future<void> _premi(WidgetTester tester, String etichetta) async {
  await tester.ensureVisible(find.text(etichetta));
  await tester.pumpAndSettle();
  await tester.tap(find.text(etichetta));
  await tester.pumpAndSettle();
}

/// Preme un pulsante della finestra di conferma.
Future<void> _rispondi(WidgetTester tester, String etichetta) async {
  await tester.tap(
    find.descendant(of: find.byType(AlertDialog), matching: find.text(etichetta)),
  );
  await tester.pumpAndSettle();
}

String _valore(WidgetTester tester, String chiave) =>
    tester.widget<TextFormField>(_campo(chiave)).controller!.text;

void main() {
  late FakeCuratoreRepository repo;
  late FakeLlmClient llm;
  late Servizi servizi;

  setUp(() async {
    repo = FakeCuratoreRepository(opere: [operaDemo, _bozza]);
    llm = FakeLlmClient();
    servizi = await serviziDiProva(
      llm: llm,
      curatore: repo,
      accesso: FakeAccessoCuratore(collegato: true),
    );
  });

  group('accesso', () {
    testWidgets('dalla home, senza accesso, si arriva al login', (tester) async {
      await tester.pumpWidget(GuidaMusealeApp(servizi: await serviziDiProva()));
      await tester.tap(find.byKey(const Key('area-curatore')));
      await tester.pumpAndSettle();

      expect(find.text('Accedi'), findsOneWidget);
      expect(find.text('Opere del museo'), findsNothing);
    });

    testWidgets('con le credenziali giuste mostra le opere, Esci riporta al login', (tester) async {
      await _apriArea(tester, await serviziDiProva());
      await _scrivi(tester, 'email', ' ${FakeAccessoCuratore.email} ');
      await _scrivi(tester, 'password', FakeAccessoCuratore.password);
      await _premi(tester, 'Accedi');

      expect(find.text('Opere del museo'), findsOneWidget);

      await tester.tap(find.byTooltip('Esci'));
      await tester.pumpAndSettle();

      expect(find.text('Accedi'), findsOneWidget);
    });

    testWidgets('credenziali sbagliate e rete assente danno messaggi diversi', (tester) async {
      final accesso = FakeAccessoCuratore();
      await _apriArea(tester, await serviziDiProva(accesso: accesso));
      await _premi(tester, 'Accedi');
      expect(find.text('Inserisci email e password.'), findsOneWidget);

      await _scrivi(tester, 'email', FakeAccessoCuratore.email);
      await _scrivi(tester, 'password', 'sbagliata');
      await _premi(tester, 'Accedi');
      expect(find.text('Email o password non corrette.'), findsOneWidget);

      accesso.errore = Exception('rete assente');
      await _premi(tester, 'Accedi');
      expect(find.textContaining('Controlla la connessione'), findsOneWidget);
    });
  });

  group('elenco', () {
    testWidgets('mostra le opere con il loro stato', (tester) async {
      await _apriArea(tester, servizi);

      expect(find.text('Notte stellata'), findsOneWidget);
      expect(find.text('Pubblicata'), findsOneWidget);
      expect(find.text('Madonna del Latte'), findsOneWidget);
      expect(find.text('Bozza'), findsOneWidget);
    });

    testWidgets('errore di rete → Riprova ricarica', (tester) async {
      repo.errore = Exception('rete assente');
      await _apriArea(tester, servizi);
      expect(find.text('Notte stellata'), findsNothing);

      repo.errore = null;
      await _premi(tester, 'Riprova');

      expect(find.text('Notte stellata'), findsOneWidget);
    });
  });

  group('nuova opera', () {
    testWidgets('dagli appunti alla pubblicazione, con conferma', (tester) async {
      llm.accoda(_scheda('Vaso in terracotta.', ['Misure mancanti']));
      await _apriOpera(tester, servizi);
      expect(_valore(tester, 'codice'), '003');

      await _scrivi(tester, 'titolo', 'Vaso');
      await _scrivi(tester, 'autore', 'Ignoto');
      await _scrivi(tester, 'appunti', 'terracotta, dal pozzo');
      await _premi(tester, 'Genera scheda');

      expect(llm.chiamate.single.messaggi.last.contenuto, contains('terracotta, dal pozzo'));
      expect(_valore(tester, 'testo'), 'Vaso in terracotta.');
      expect(find.text('• Misure mancanti'), findsOneWidget);
      expect(repo.opere, hasLength(2), reason: 'generare non deve salvare');

      await _scrivi(tester, 'testo', 'Vaso in terracotta, trovato in un pozzo.');
      await _premi(tester, 'Pubblica');
      expect(find.textContaining('1 punto da verificare'), findsOneWidget);
      expect(repo.opere, hasLength(2), reason: 'prima serve la conferma');

      await _rispondi(tester, 'Pubblica');

      final opera = repo.opere.last;
      expect(opera.codice, '003');
      expect(opera.testo, 'Vaso in terracotta, trovato in un pozzo.');
      expect(opera.anno, isNull);
      expect(opera.pubblicata, isTrue);
      expect(find.text('Salva modifiche'), findsOneWidget);
    });

    testWidgets('la bozza si salva anche senza testo, la pubblicazione no', (tester) async {
      await _apriOpera(tester, servizi);
      await _scrivi(tester, 'titolo', 'Vaso');
      await _scrivi(tester, 'autore', 'Ignoto');

      await _premi(tester, 'Pubblica');
      expect(find.text('Per pubblicare serve il testo della scheda'), findsOneWidget);
      expect(repo.opere, hasLength(2));

      await _premi(tester, 'Salva bozza');
      expect(repo.opere.last.pubblicata, isFalse);
    });

    testWidgets('codice già usato → errore sul campo, poi si può correggere', (tester) async {
      await _apriOpera(tester, servizi);
      await _scrivi(tester, 'codice', '1');
      await _scrivi(tester, 'titolo', 'Vaso');
      await _scrivi(tester, 'autore', 'Ignoto');
      await _premi(tester, 'Salva bozza');

      expect(find.text('Codice già usato'), findsOneWidget);
      expect(repo.opere, hasLength(2));

      await _scrivi(tester, 'codice', '9');
      await _premi(tester, 'Salva bozza');

      expect(repo.opere.last.codice, '009');
    });

    testWidgets('link dell\'immagine non valido → errore', (tester) async {
      await _apriOpera(tester, servizi);
      await _scrivi(tester, 'titolo', 'Vaso');
      await _scrivi(tester, 'autore', 'Ignoto');
      await _scrivi(tester, 'immagine', 'www.example.org/vaso.jpg');
      await _premi(tester, 'Salva bozza');

      expect(find.textContaining('inizia con https://'), findsOneWidget);
      expect(repo.opere, hasLength(2));
    });
  });

  group('generazione', () {
    testWidgets('senza appunti non chiama l\'LLM', (tester) async {
      await _apriOpera(tester, servizi, titolo: 'Madonna del Latte');
      await _premi(tester, 'Genera scheda');

      expect(find.textContaining('Incolla gli appunti'), findsOneWidget);
      expect(llm.chiamate, isEmpty);
    });

    testWidgets('appunti troppo lunghi: lo dice e non li taglia', (tester) async {
      final lunghi = 'a' * (GeneratoreSchede.maxAppunti + 1);
      await _apriOpera(tester, servizi, titolo: 'Madonna del Latte');
      await _scrivi(tester, 'appunti', lunghi);
      await _premi(tester, 'Genera scheda');

      expect(find.textContaining('Testo troppo lungo'), findsOneWidget);
      expect(_valore(tester, 'appunti'), lunghi);
      expect(llm.chiamate, isEmpty);
    });

    testWidgets('chiede conferma prima di sostituire un testo già scritto', (tester) async {
      llm.accoda(_scheda('Testo nuovo.'));
      await _apriOpera(tester, servizi, titolo: 'Madonna del Latte');
      await _scrivi(tester, 'appunti', 'legno');

      await _premi(tester, 'Genera scheda');
      await _rispondi(tester, 'Annulla');
      expect(_valore(tester, 'testo'), 'Statua in legno.');
      expect(llm.chiamate, isEmpty);

      await _premi(tester, 'Genera scheda');
      await _rispondi(tester, 'Sostituisci');
      expect(_valore(tester, 'testo'), 'Testo nuovo.');
      expect(find.textContaining('confronta comunque il testo'), findsOneWidget);
    });

    testWidgets('se l\'LLM non risponde il testo resta quello di prima', (tester) async {
      llm.errore = const LlmException('Groq ha risposto 429');
      await _apriOpera(tester, servizi, titolo: 'Madonna del Latte');
      await _scrivi(tester, 'appunti', 'legno');
      await _premi(tester, 'Genera scheda');
      await _rispondi(tester, 'Sostituisci');

      expect(find.textContaining('Generazione non riuscita'), findsOneWidget);
      expect(_valore(tester, 'testo'), 'Statua in legno.');
      expect(_valore(tester, 'appunti'), 'legno');
    });
  });

  group('opera esistente', () {
    testWidgets('le modifiche a una scheda pubblicata si salvano senza conferma', (tester) async {
      await _apriOpera(tester, servizi, titolo: 'Notte stellata');
      await _scrivi(tester, 'testo', 'Testo corretto.');
      await _premi(tester, 'Salva modifiche');

      expect(find.byType(AlertDialog), findsNothing);
      expect(repo.opere.first.testo, 'Testo corretto.');
      expect(repo.opere.first.pubblicata, isTrue);
    });

    testWidgets('si può riportare in bozza', (tester) async {
      await _apriOpera(tester, servizi, titolo: 'Notte stellata');
      await _premi(tester, 'Riporta in bozza');

      expect(repo.opere.first.pubblicata, isFalse);
      expect(find.text('Pubblica'), findsOneWidget);
    });

    testWidgets('il codice non si può cambiare', (tester) async {
      await _apriOpera(tester, servizi, titolo: 'Notte stellata');

      final campo = find.descendant(of: _campo('codice'), matching: find.byType(TextField));
      expect(tester.widget<TextField>(campo).readOnly, isTrue);
    });

    testWidgets('salvataggio fallito → messaggio, e il testo scritto resta', (tester) async {
      await _apriOpera(tester, servizi, titolo: 'Notte stellata');
      await _scrivi(tester, 'testo', 'Testo corretto.');
      repo.errore = Exception('rete assente');
      await _premi(tester, 'Salva modifiche');

      expect(find.textContaining('Salvataggio non riuscito'), findsOneWidget);
      expect(_valore(tester, 'testo'), 'Testo corretto.');
    });

    testWidgets('uscendo con modifiche chiede conferma, senza modifiche no', (tester) async {
      await _apriOpera(tester, servizi, titolo: 'Notte stellata');
      await _scrivi(tester, 'titolo', 'Altro titolo');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Uscire senza salvare?'), findsOneWidget);

      await _rispondi(tester, 'Annulla');
      await _scrivi(tester, 'titolo', 'Notte stellata');
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Opere del museo'), findsOneWidget);
      expect(repo.opere.first.titolo, 'Notte stellata');
    });
  });

  group('domande dei visitatori', () {
    testWidgets('mostra domande, risposte e data', (tester) async {
      final conDomande = await serviziDiProva(
        accesso: FakeAccessoCuratore(collegato: true),
        curatore: FakeCuratoreRepository(
          domandeSalvate: [
            DomandaVisitatore(
              domanda: '¿Quién la pintó?',
              risposta: 'Vincent van Gogh.',
              creataIl: DateTime(2026, 12, 11, 9, 5),
            ),
          ],
        ),
      );
      await _apriOpera(tester, conDomande, titolo: 'Notte stellata');
      await _premi(tester, 'Domande dei visitatori');

      expect(find.text('¿Quién la pintó?'), findsOneWidget);
      expect(find.text('Vincent van Gogh.'), findsOneWidget);
      expect(find.text('11/12/2026 09:05'), findsOneWidget);
    });

    testWidgets('senza domande lo dice', (tester) async {
      await _apriOpera(tester, servizi, titolo: 'Notte stellata');
      await _premi(tester, 'Domande dei visitatori');

      expect(find.textContaining('Nessun visitatore'), findsOneWidget);
    });
  });

  testWidgets('su un telefono stretto nessuna schermata esce dai bordi', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Un elemento che esce dai bordi fa fallire il test da solo.
    await _apriOpera(tester, servizi, titolo: 'Notte stellata');
    await _premi(tester, 'Domande dei visitatori');
  });
}
