import '../models/opera.dart';

/// Accesso ai dati del museo. In produzione è Supabase, nei test un finto in memoria.
abstract interface class OpereRepository {
  /// L'opera con questo codice, o null se non esiste.
  Future<Opera?> operaPerCodice(String codice);

  /// La traduzione salvata della scheda, o null se non c'è ancora.
  Future<({String titolo, String testo})?> traduzione(int operaId, String lingua);

  Future<void> salvaTraduzione(int operaId, String lingua, String titolo, String testo);

  Future<void> salvaDomanda(int operaId, String domanda, String risposta);
}
