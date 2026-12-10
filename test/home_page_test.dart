import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/app.dart';
import 'package:guida_museale/l10n/testi.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

void main() {
  testWidgets('Apri con il campo vuoto chiede di inserire il codice', (tester) async {
    final servizi = await serviziDiProva();
    await tester.pumpWidget(GuidaMusealeApp(servizi: servizi));

    await tester.tap(find.text(t('it', Testo.apri)));
    await tester.pumpAndSettle();

    expect(find.text(t('it', Testo.inserisciCodice)), findsOneWidget);
  });

  testWidgets('scegliendo English dal selettore i testi passano in inglese', (tester) async {
    final servizi = await serviziDiProva();
    await tester.pumpWidget(GuidaMusealeApp(servizi: servizi));
    expect(find.text('Apri'), findsOneWidget);

    await tester.tap(find.byKey(const Key('pulsante-lingua')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(find.text('Open'), findsOneWidget);
    expect(servizi.lingua.value, 'en');
  });

  testWidgets('il pulsante lingua mostra la lingua corrente', (tester) async {
    final servizi = await serviziDiProva(lingua: 'de');
    await tester.pumpWidget(GuidaMusealeApp(servizi: servizi));

    expect(find.textContaining('DE'), findsOneWidget);
  });

  testWidgets('con un codice valido apre la scheda dell\'opera', (tester) async {
    final servizi = await serviziDiProva();
    await tester.pumpWidget(GuidaMusealeApp(servizi: servizi));

    await tester.enterText(find.byType(TextField), '1');
    await tester.tap(find.text(t('it', Testo.apri)));
    await tester.pumpAndSettle();

    expect(find.text('Notte stellata'), findsOneWidget);
  });
}
