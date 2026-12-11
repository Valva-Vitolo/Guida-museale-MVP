import '../models/curatore.dart';
import '../models/opera.dart';

/// Esiste già un'opera con il codice scelto.
class CodiceEsistenteException implements Exception {
  const CodiceEsistenteException();
}

/// Dati dell'area curatore. Le scritture riescono solo dopo l'accesso: lo controlla il database.
abstract interface class CuratoreRepository {
  /// Tutte le opere, bozze comprese, in ordine di codice.
  Future<List<Opera>> elenco();

  /// Lancia [CodiceEsistenteException] se il codice è già usato.
  Future<Opera> crea(DatiOpera dati);

  Future<Opera> aggiorna(int operaId, DatiOpera dati);

  /// Le domande più recenti dei visitatori sull'opera, dalla più nuova.
  Future<List<DomandaVisitatore>> domande(int operaId);
}
