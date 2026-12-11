import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:guida_museale/app.dart';
import 'package:guida_museale/l10n/testi.dart';
import 'package:guida_museale/llm/llm_client.dart';
import 'package:guida_museale/models/opera.dart';
import 'package:guida_museale/ui/chat_page.dart';
import 'package:guida_museale/ui/scheda_page.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

Future<void> apriScheda(WidgetTester tester, Servizi servizi, String codice) async {
  await tester.pumpWidget(MaterialApp(home: SchedaPage(servizi: servizi, codice: codice)));
  await tester.pumpAndSettle();
}

const _operaSenzaImmagine = Opera(
  id: 2,
  codice: '002',
  titolo: 'Gioconda',
  autore: 'Leonardo da Vinci',
  testo: 'Ritratto di Lisa Gherardini.',
);

void main() {
  testWidgets('codice inesistente → opera non trovata', (tester) async {
    await apriScheda(tester, await serviziDiProva(), '999');

    expect(find.text(t('it', Testo.operaNonTrovata)), findsOneWidget);
  });

  testWidgets('errore di rete → messaggio e Riprova, che ricarica la scheda', (tester) async {
    final repo = FakeOpereRepository()..erroreLettura = Exception('rete assente');
    await apriScheda(tester, await serviziDiProva(repo: repo), '001');

    expect(find.text(t('it', Testo.erroreRete)), findsOneWidget);

    repo.erroreLettura = null;
    await tester.tap(find.text(t('it', Testo.riprova)));
    await tester.pumpAndSettle();

    expect(find.text('Notte stellata'), findsOneWidget);
  });

  testWidgets('mostra titolo, autore, anno e testo della scheda', (tester) async {
    await apriScheda(tester, await serviziDiProva(), '001');

    expect(find.text('Notte stellata'), findsOneWidget);
    expect(find.textContaining('Vincent van Gogh'), findsOneWidget);
    expect(find.textContaining('1889'), findsOneWidget);
    expect(find.text(operaDemo.testo), findsOneWidget);
  });

  testWidgets('opera senza immagine → segnaposto', (tester) async {
    final repo = FakeOpereRepository(opere: [_operaSenzaImmagine]);
    await apriScheda(tester, await serviziDiProva(repo: repo), '002');

    expect(find.byKey(const Key('immagine-segnaposto')), findsOneWidget);
  });

  testWidgets('immagine che non si carica → segnaposto', (tester) async {
    // Nei widget test ogni richiesta HTTP fallisce: è il caso "Wikimedia irraggiungibile".
    await apriScheda(tester, await serviziDiProva(), '001');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('immagine-segnaposto')), findsOneWidget);
  });

  testWidgets('traduzione fallita → avviso nella lingua scelta', (tester) async {
    final llm = FakeLlmClient()..errore = const LlmException('offline');
    await apriScheda(tester, await serviziDiProva(llm: llm, lingua: 'en'), '001');

    expect(find.text(t('en', Testo.traduzioneNonDisponibile)), findsOneWidget);
    expect(find.text(operaDemo.testo), findsOneWidget);
  });

  testWidgets('Ascolta legge la scheda nella lingua corrente, Ferma la interrompe', (tester) async {
    final lettore = FakeLettore();
    await apriScheda(tester, await serviziDiProva(lettore: lettore), '001');

    await tester.tap(find.text(t('it', Testo.ascolta)));
    await tester.pump();

    expect(lettore.letture.single.lingua, 'it');
    expect(lettore.letture.single.testo, contains(operaDemo.testo));
    expect(find.text(t('it', Testo.ferma)), findsOneWidget);

    await tester.tap(find.text(t('it', Testo.ferma)));
    await tester.pumpAndSettle();

    expect(lettore.fermate, 1);
    expect(find.text(t('it', Testo.ascolta)), findsOneWidget);
  });

  testWidgets('su un telefono stretto le etichette dei pulsanti stanno su una riga', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    for (final lingua in ['it', 'en', 'fr', 'de', 'es']) {
      final repo = FakeOpereRepository();
      repo.traduzioni['1/$lingua'] = (titolo: 'Titolo', testo: 'Testo');
      await apriScheda(tester, await serviziDiProva(repo: repo, lingua: lingua), '001');

      for (final testo in [Testo.ascolta, Testo.faiUnaDomanda]) {
        final p = tester.renderObject<RenderParagraph>(find.text(t(lingua, testo)));
        expect(p.size.height, lessThan(p.text.style!.fontSize! * 1.9),
            reason: '"${t(lingua, testo)}" ($lingua) va a capo');
      }
    }
  });

  testWidgets('un titolo lungo si legge per intero, senza essere tagliato', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const titolo = 'Ragazza con l\'orecchino di perla';
    final repo = FakeOpereRepository(opere: const [
      Opera(id: 4, codice: '004', titolo: titolo, autore: 'Johannes Vermeer', testo: 'Testo.'),
    ]);
    await apriScheda(tester, await serviziDiProva(repo: repo), '004');

    final p = tester.renderObject<RenderParagraph>(find.text(titolo));
    final suUnaRiga = p.size.height < p.text.style!.fontSize! * 1.9;
    final tagliato = suUnaRiga && p.size.width < p.getMaxIntrinsicWidth(double.infinity);
    expect(tagliato, isFalse);
  });

  testWidgets('la chat mostra il titolo tradotto dell\'opera', (tester) async {
    final repo = FakeOpereRepository();
    repo.traduzioni['1/en'] = (titolo: 'The Starry Night', testo: 'Saved text');
    await apriScheda(tester, await serviziDiProva(repo: repo, lingua: 'en'), '001');

    await tester.tap(find.text(t('en', Testo.faiUnaDomanda)));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: find.byType(ChatPage), matching: find.text('The Starry Night')),
      findsOneWidget,
    );
  });

  testWidgets('Fai una domanda apre la chat dell\'opera', (tester) async {
    await apriScheda(tester, await serviziDiProva(), '001');

    await tester.tap(find.text(t('it', Testo.faiUnaDomanda)));
    await tester.pumpAndSettle();

    expect(find.byType(ChatPage), findsOneWidget);
  });
}
