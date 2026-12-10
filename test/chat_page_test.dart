import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/app.dart';
import 'package:guida_museale/l10n/testi.dart';
import 'package:guida_museale/llm/llm_client.dart';
import 'package:guida_museale/ui/chat_page.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

Future<void> apriChat(WidgetTester tester, Servizi servizi, {int limite = 20}) async {
  await tester.pumpWidget(
    MaterialApp(home: ChatPage(servizi: servizi, opera: operaDemo, limite: limite)),
  );
}

Future<void> chiedi(WidgetTester tester, String domanda) async {
  await tester.enterText(find.byType(TextField), domanda);
  await tester.tap(find.byKey(const Key('invia')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('mostra domanda e risposta e aggiorna le domande rimaste', (tester) async {
    final llm = FakeLlmClient(['Van Gogh.']);
    await apriChat(tester, await serviziDiProva(llm: llm));
    expect(find.text('Domande rimaste: 20'), findsOneWidget);

    await chiedi(tester, 'Chi è l\'autore?');

    expect(find.text('Chi è l\'autore?'), findsOneWidget);
    expect(find.text('Van Gogh.'), findsOneWidget);
    expect(find.text('Domande rimaste: 19'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
  });

  testWidgets('finito il limite il campo si disabilita e compare l\'avviso', (tester) async {
    final llm = FakeLlmClient(['ok']);
    await apriChat(tester, await serviziDiProva(llm: llm), limite: 1);

    await chiedi(tester, 'Domanda');

    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(find.text(t('it', Testo.limiteRaggiunto)), findsOneWidget);
  });

  testWidgets('se l\'LLM fallisce compare l\'errore e la domanda resta nel campo', (tester) async {
    final llm = FakeLlmClient()..errore = const LlmException('offline');
    await apriChat(tester, await serviziDiProva(llm: llm));

    await chiedi(tester, 'Domanda');

    expect(find.text(t('it', Testo.erroreRete)), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Domanda');
  });

  testWidgets('dopo un errore Riprova rimanda la stessa domanda', (tester) async {
    final llm = FakeLlmClient()..errore = const LlmException('offline');
    await apriChat(tester, await serviziDiProva(llm: llm));
    await chiedi(tester, 'Domanda');

    llm
      ..errore = null
      ..accoda('Risposta');
    await tester.tap(find.text(t('it', Testo.riprova)));
    await tester.pumpAndSettle();

    expect(find.text('Risposta'), findsOneWidget);
    expect(find.text(t('it', Testo.erroreRete)), findsNothing);
  });

  testWidgets('una domanda vuota non viene inviata', (tester) async {
    final llm = FakeLlmClient();
    await apriChat(tester, await serviziDiProva(llm: llm));

    await chiedi(tester, '   ');

    expect(llm.chiamate, isEmpty);
  });

  testWidgets('i testi della chat seguono la lingua scelta', (tester) async {
    await apriChat(tester, await serviziDiProva(lingua: 'es'));

    expect(find.text(t('es', Testo.chiediAllOpera)), findsOneWidget);
    expect(find.text('Preguntas restantes: 20'), findsOneWidget);
  });
}
