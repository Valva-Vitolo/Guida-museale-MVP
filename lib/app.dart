import 'package:material_ui/material_ui.dart';

import 'data/accesso_curatore.dart';
import 'data/curatore_repository.dart';
import 'data/opere_repository.dart';
import 'l10n/testi.dart';
import 'llm/llm_client.dart';
import 'servizi/generatore_schede.dart';
import 'servizi/scheda_service.dart';
import 'stato/lingua_controller.dart';
import 'ui/home_page.dart';
import 'ui/lettore.dart';

/// Tutto ciò che le schermate usano, creato una volta in `main.dart` (o con i finti nei test).
class Servizi {
  final LinguaController lingua;
  final SchedaService schede;
  final LlmClient llm;
  final OpereRepository repo;
  final Lettore lettore;

  // Area curatore.
  final AccessoCuratore accesso;
  final CuratoreRepository curatore;
  final GeneratoreSchede generatore;

  const Servizi({
    required this.lingua,
    required this.schede,
    required this.llm,
    required this.repo,
    required this.lettore,
    required this.accesso,
    required this.curatore,
    required this.generatore,
  });
}

/// Colore principale, lo stesso verde del Lean Canvas.
const coloreGuida = Color(0xFF1F6F5F);

class GuidaMusealeApp extends StatelessWidget {
  const GuidaMusealeApp({super.key, required this.servizi});

  final Servizi servizi;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: servizi.lingua,
      builder: (context, lingua, _) => MaterialApp(
        title: t(lingua, Testo.titoloApp),
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: coloreGuida)),
        home: HomePage(servizi: servizi),
      ),
    );
  }
}
