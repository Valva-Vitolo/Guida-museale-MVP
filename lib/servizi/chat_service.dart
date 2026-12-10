import 'dart:async';

import '../data/opere_repository.dart';
import '../llm/llm_client.dart';
import '../llm/prompt.dart';
import '../models/opera.dart';

class LimiteRaggiuntoException implements Exception {
  const LimiteRaggiuntoException();
}

/// La conversazione di un visitatore con l'LLM su un'opera.
///
/// La cronologia resta in memoria finché la chat è aperta. Ogni risposta riuscita
/// consuma una delle [limite] domande e viene salvata nel database per i curatori.
class ChatService {
  ChatService({
    required this._opera,
    required this._llm,
    required this._repo,
    this._limite = 20,
  });

  final Opera _opera;
  final LlmClient _llm;
  final OpereRepository _repo;
  final int _limite;
  final List<MessaggioLlm> _cronologia = [];
  int _risposte = 0;

  /// Domande e risposte, senza il messaggio di sistema. Non modificabile.
  List<MessaggioLlm> get cronologia => List.unmodifiable(_cronologia);

  int get domandeRimaste => _limite - _risposte;

  /// Manda la domanda all'LLM e restituisce la risposta.
  ///
  /// Lancia [ArgumentError] se la domanda è vuota, [LimiteRaggiuntoException] se le
  /// domande sono finite, [LlmException] se l'LLM non risponde: in quel caso la
  /// domanda non viene conteggiata e si può riprovare.
  Future<String> chiedi(String domanda) async {
    final testo = domanda.trim();
    if (testo.isEmpty) throw ArgumentError.value(domanda, 'domanda', 'vuota');
    if (domandeRimaste <= 0) throw const LimiteRaggiuntoException();

    final risposta = _senzaMarkdown(await _llm.completa([
      MessaggioLlm('system', promptSistemaChat(_opera)),
      ..._cronologia,
      MessaggioLlm('user', '$testo\n\n$promemoriaLingua'),
    ]));

    _cronologia
      ..add(MessaggioLlm('user', testo))
      ..add(MessaggioLlm('assistant', risposta));
    _risposte++;

    // Il salvataggio non deve rallentare né bloccare la risposta al visitatore.
    unawaited(
      _repo.salvaDomanda(_opera.id, testo, risposta).catchError((Object _) {}),
    );

    return risposta;
  }
}

// Il prompt chiede testo semplice, ma l'LLM a volte usa lo stesso grassetto e corsivo
// Markdown, che nella chat comparirebbe come asterischi.
final _grassetto = RegExp(r'(\*\*|__)(.+?)\1');
final _corsivo = RegExp(r'(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])');
final _codice = RegExp(r'`([^`]+)`');

String _senzaMarkdown(String testo) => testo
    .replaceAllMapped(_grassetto, (m) => m[2]!)
    .replaceAllMapped(_corsivo, (m) => m[1]!)
    .replaceAllMapped(_codice, (m) => m[1]!);
