import '../llm/llm_client.dart';
import '../llm/prompt.dart';
import '../llm/testo_semplice.dart';
import '../models/curatore.dart';

/// Scrive con l'LLM una prima versione della scheda, che il curatore poi revisiona.
class GeneratoreSchede {
  const GeneratoreSchede(this._llm);

  /// Circa tre pagine: oltre, la richiesta rischia di superare i limiti gratuiti di Groq.
  static const maxAppunti = 8000;

  final LlmClient _llm;

  /// Lancia [LlmException] se l'LLM non risponde o se la risposta non è utilizzabile.
  Future<SchedaGenerata> genera({
    required String titolo,
    required String autore,
    String? anno,
    required String appunti,
  }) async {
    final risposta = await _llm.completa(
      messaggiScheda(titolo: titolo, autore: autore, anno: anno, appunti: appunti),
      json: true,
    );
    try {
      final scheda = leggiScheda(risposta);
      return SchedaGenerata(
        testo: senzaMarkdown(scheda.testo),
        daVerificare: [for (final punto in scheda.daVerificare) senzaMarkdown(punto)],
      );
    } on FormatException catch (e) {
      throw LlmException('Scheda generata non valida: ${e.message}');
    }
  }
}
