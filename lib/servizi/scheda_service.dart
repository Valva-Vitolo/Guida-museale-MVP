import '../data/opere_repository.dart';
import '../llm/llm_client.dart';
import '../llm/prompt.dart';
import '../models/opera.dart';

class OperaNonTrovataException implements Exception {
  const OperaNonTrovataException();
}

/// Carica la scheda di un'opera nella lingua del visitatore.
///
/// In italiano usa il testo originale. Nelle altre lingue usa la traduzione salvata;
/// se non c'è la chiede all'LLM e la salva. Se la traduzione non riesce, mostra
/// l'italiano con `traduzioneFallita`. Gli errori di lettura dal database non
/// vengono gestiti qui: arrivano alla schermata.
class SchedaService {
  SchedaService(this._repo, this._llm);

  final OpereRepository _repo;
  final LlmClient _llm;

  Future<Scheda> carica(String codice, String lingua) async {
    final codicePulito = normalizzaCodice(codice);
    if (codicePulito.isEmpty) throw const OperaNonTrovataException();

    final opera = await _repo.operaPerCodice(codicePulito);
    if (opera == null) throw const OperaNonTrovataException();

    if (lingua == 'it') {
      return Scheda(opera: opera, lingua: lingua, titolo: opera.titolo, testo: opera.testo);
    }

    final salvata = await _repo.traduzione(opera.id, lingua);
    if (salvata != null) {
      return Scheda(opera: opera, lingua: lingua, titolo: salvata.titolo, testo: salvata.testo);
    }

    final ({String titolo, String testo}) tradotta;
    try {
      tradotta = leggiTraduzione(
        await _llm.completa(messaggiTraduzione(opera, lingua), json: true),
      );
    } on LlmException {
      return _italiano(opera, lingua);
    } on FormatException {
      return _italiano(opera, lingua);
    }

    try {
      await _repo.salvaTraduzione(opera.id, lingua, tradotta.titolo, tradotta.testo);
    } catch (_) {
      // Non salvata: la si richiederà al prossimo visitatore, ma questa la mostriamo.
    }

    return Scheda(opera: opera, lingua: lingua, titolo: tradotta.titolo, testo: tradotta.testo);
  }

  Scheda _italiano(Opera opera, String lingua) => Scheda(
        opera: opera,
        lingua: lingua,
        titolo: opera.titolo,
        testo: opera.testo,
        traduzioneFallita: true,
      );
}
