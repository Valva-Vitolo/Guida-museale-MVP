import 'dart:async';
import 'dart:ui';

import 'package:guida_museale/app.dart';
import 'package:guida_museale/data/opere_repository.dart';
import 'package:guida_museale/llm/llm_client.dart';
import 'package:guida_museale/models/opera.dart';
import 'package:guida_museale/servizi/scheda_service.dart';
import 'package:guida_museale/stato/lingua_controller.dart';
import 'package:guida_museale/ui/lettore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Lettore finto: registra cosa gli si chiede di leggere; la lettura finisce con [finisci].
class FakeLettore implements Lettore {
  final List<({String testo, String lingua})> letture = [];
  int fermate = 0;
  Completer<void>? _inCorso;

  @override
  Future<void> leggi(String testo, String lingua) {
    letture.add((testo: testo, lingua: lingua));
    _inCorso = Completer<void>();
    return _inCorso!.future;
  }

  @override
  Future<void> ferma() async {
    fermate++;
    finisci();
  }

  void finisci() {
    if (_inCorso != null && !_inCorso!.isCompleted) _inCorso!.complete();
  }
}

/// Servizi dell'app costruiti con i finti, nella lingua indicata.
Future<Servizi> serviziDiProva({
  FakeOpereRepository? repo,
  FakeLlmClient? llm,
  FakeLettore? lettore,
  String lingua = 'it',
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final r = repo ?? FakeOpereRepository();
  final l = llm ?? FakeLlmClient();
  return Servizi(
    lingua: await LinguaController.carica(prefs, [Locale(lingua)]),
    schede: SchedaService(r, l),
    llm: l,
    repo: r,
    lettore: lettore ?? FakeLettore(),
  );
}

const operaDemo = Opera(
  id: 1,
  codice: '001',
  titolo: 'Notte stellata',
  autore: 'Vincent van Gogh',
  anno: '1889',
  immagineUrl: 'https://example.org/notte.jpg',
  testo: 'Van Gogh dipinse la Notte stellata a Saint-Rémy.',
);

/// Repository in memoria per i test.
class FakeOpereRepository implements OpereRepository {
  FakeOpereRepository({List<Opera> opere = const [operaDemo]})
      : _opere = {for (final o in opere) o.codice: o};

  final Map<String, Opera> _opere;
  final Map<String, ({String titolo, String testo})> traduzioni = {};
  final List<({int operaId, String domanda, String risposta})> domandeSalvate = [];
  final List<String> codiciCercati = [];

  /// Se impostata, le letture lanciano questa eccezione (es. rete assente).
  Exception? erroreLettura;

  /// Se vero, salvaTraduzione e salvaDomanda lanciano un'eccezione.
  bool salvataggiFalliscono = false;

  @override
  Future<Opera?> operaPerCodice(String codice) async {
    codiciCercati.add(codice);
    if (erroreLettura != null) throw erroreLettura!;
    return _opere[codice];
  }

  @override
  Future<({String titolo, String testo})?> traduzione(int operaId, String lingua) async {
    if (erroreLettura != null) throw erroreLettura!;
    return traduzioni['$operaId/$lingua'];
  }

  @override
  Future<void> salvaTraduzione(int operaId, String lingua, String titolo, String testo) async {
    if (salvataggiFalliscono) throw Exception('salvataggio fallito');
    traduzioni['$operaId/$lingua'] = (titolo: titolo, testo: testo);
  }

  @override
  Future<void> salvaDomanda(int operaId, String domanda, String risposta) async {
    if (salvataggiFalliscono) throw Exception('salvataggio fallito');
    domandeSalvate.add((operaId: operaId, domanda: domanda, risposta: risposta));
  }
}

/// LLM finto: restituisce le risposte in coda, oppure lancia [errore].
class FakeLlmClient implements LlmClient {
  FakeLlmClient([List<String> risposte = const []]) : _risposte = [...risposte];

  final List<String> _risposte;
  final List<({List<MessaggioLlm> messaggi, bool json})> chiamate = [];
  Exception? errore;

  void accoda(String risposta) => _risposte.add(risposta);

  @override
  Future<String> completa(List<MessaggioLlm> messaggi, {bool json = false}) async {
    chiamate.add((messaggi: List.of(messaggi), json: json));
    if (errore != null) throw errore!;
    if (_risposte.isEmpty) throw StateError('FakeLlmClient: nessuna risposta in coda');
    return _risposte.removeAt(0);
  }
}
