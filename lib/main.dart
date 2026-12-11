import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'config.dart';
import 'data/accesso_curatore.dart';
import 'data/supabase_curatore_repository.dart';
import 'data/supabase_opere_repository.dart';
import 'llm/groq_client.dart';
import 'servizi/generatore_schede.dart';
import 'servizi/scheda_service.dart';
import 'stato/lingua_controller.dart';
import 'ui/lettore.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.fromEnvironment();
  if (config.chiaviMancanti.isNotEmpty) {
    runApp(ConfigMancanteApp(chiavi: config.chiaviMancanti));
    return;
  }

  await Supabase.initialize(
    url: config.supabaseUrl,
    publishableKey: config.supabaseAnonKey,
  );

  final supabase = Supabase.instance.client;
  final repo = SupabaseOpereRepository(supabase);
  final llm = GroqClient(apiKey: config.groqApiKey);
  final servizi = Servizi(
    lingua: await LinguaController.carica(
      await SharedPreferences.getInstance(),
      PlatformDispatcher.instance.locales,
    ),
    schede: SchedaService(repo, llm),
    llm: llm,
    repo: repo,
    lettore: FlutterTtsLettore(),
    accesso: SupabaseAccessoCuratore(supabase.auth),
    curatore: SupabaseCuratoreRepository(supabase),
    // Con le impostazioni della chat, quando gli appunti sono pochi il modello inventava
    // dettagli (colori, secolo): più ragionamento e temperatura bassa lo evitano.
    generatore: GeneratoreSchede(
      GroqClient(apiKey: config.groqApiKey, ragionamento: 'medium', temperatura: 0.2),
    ),
  );

  runApp(GuidaMusealeApp(servizi: servizi));
}

/// Mostrata al posto dell'app quando `config.json` manca o ha chiavi vuote.
class ConfigMancanteApp extends StatelessWidget {
  const ConfigMancanteApp({super.key, required this.chiavi});

  final List<String> chiavi;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Configurazione mancante',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                const Text('Queste chiavi sono vuote in config.json:'),
                const SizedBox(height: 8),
                for (final chiave in chiavi) Text('• $chiave'),
                const SizedBox(height: 16),
                const Text(
                  'Copia config.example.json in config.json, compila le chiavi '
                  'e avvia con: flutter run --dart-define-from-file=config.json',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
