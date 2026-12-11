import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:guida_museale/app.dart';
import 'package:guida_museale/data/accesso_curatore.dart';
import 'package:guida_museale/data/curatore_repository.dart';
import 'package:guida_museale/data/opere_repository.dart';
import 'package:guida_museale/llm/llm_client.dart';
import 'package:guida_museale/models/curatore.dart';
import 'package:guida_museale/models/opera.dart';
import 'package:guida_museale/servizi/generatore_schede.dart';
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
  FakeAccessoCuratore? accesso,
  FakeCuratoreRepository? curatore,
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
    accesso: accesso ?? FakeAccessoCuratore(),
    curatore: curatore ?? FakeCuratoreRepository(),
    generatore: GeneratoreSchede(l),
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

/// Accesso finto: entra solo con [email] e [password].
class FakeAccessoCuratore implements AccessoCuratore {
  FakeAccessoCuratore({bool collegato = false}) : _collegato = ValueNotifier(collegato);

  static const email = 'curatore@example.org';
  static const password = 'password-di-prova';

  final ValueNotifier<bool> _collegato;

  /// Se impostata, entra lancia questa eccezione (es. rete assente).
  Exception? errore;

  @override
  ValueListenable<bool> get collegato => _collegato;

  @override
  Future<void> entra(String email, String password) async {
    if (errore != null) throw errore!;
    if (email != FakeAccessoCuratore.email || password != FakeAccessoCuratore.password) {
      throw const CredenzialiErrateException();
    }
    _collegato.value = true;
  }

  @override
  Future<void> esci() async => _collegato.value = false;
}

/// Opere e domande in memoria per l'area curatore.
class FakeCuratoreRepository implements CuratoreRepository {
  FakeCuratoreRepository({List<Opera> opere = const [operaDemo], this.domandeSalvate = const []})
      : opere = [...opere];

  final List<Opera> opere;
  final List<DomandaVisitatore> domandeSalvate;

  /// Se impostata, tutte le operazioni lanciano questa eccezione.
  Exception? errore;

  Opera _opera(int id, DatiOpera d) => Opera(
        id: id,
        codice: d.codice,
        titolo: d.titolo,
        autore: d.autore,
        anno: d.anno,
        immagineUrl: d.immagineUrl,
        testo: d.testo,
        pubblicata: d.pubblicata,
      );

  @override
  Future<List<Opera>> elenco() async {
    if (errore != null) throw errore!;
    return [...opere]..sort((a, b) => a.codice.compareTo(b.codice));
  }

  @override
  Future<Opera> crea(DatiOpera dati) async {
    if (errore != null) throw errore!;
    if (opere.any((o) => o.codice == dati.codice)) throw const CodiceEsistenteException();
    final opera = _opera(opere.length + 1, dati);
    opere.add(opera);
    return opera;
  }

  @override
  Future<Opera> aggiorna(int operaId, DatiOpera dati) async {
    if (errore != null) throw errore!;
    final opera = _opera(operaId, dati);
    opere[opere.indexWhere((o) => o.id == operaId)] = opera;
    return opera;
  }

  @override
  Future<List<DomandaVisitatore>> domande(int operaId) async {
    if (errore != null) throw errore!;
    return domandeSalvate;
  }
}
