import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/curatore.dart';
import '../models/opera.dart';
import 'curatore_repository.dart';

/// Legge e scrive le opere come curatore. Richiede `supabase/curatore.sql`.
class SupabaseCuratoreRepository implements CuratoreRepository {
  SupabaseCuratoreRepository(this._client);

  static const _valoreDuplicato = '23505'; // codice di Postgres per un vincolo unique violato
  static const _maxDomande = 100;

  final SupabaseClient _client;

  @override
  Future<List<Opera>> elenco() async {
    final righe = await _client.from('opere').select().order('codice', ascending: true);
    return [for (final riga in righe) Opera.fromMap(riga)];
  }

  @override
  Future<Opera> crea(DatiOpera dati) async {
    try {
      return Opera.fromMap(await _client.from('opere').insert(dati.toMap()).select().single());
    } on PostgrestException catch (e) {
      if (e.code == _valoreDuplicato) throw const CodiceEsistenteException();
      rethrow;
    }
  }

  @override
  Future<Opera> aggiorna(int operaId, DatiOpera dati) async {
    // single() fallisce se non è stata modificata nessuna riga, es. con la sessione scaduta.
    return Opera.fromMap(
      await _client.from('opere').update(dati.toMap()).eq('id', operaId).select().single(),
    );
  }

  @override
  Future<List<DomandaVisitatore>> domande(int operaId) async {
    final righe = await _client
        .from('domande')
        .select('domanda, risposta, creato_il')
        .eq('opera_id', operaId)
        .order('creato_il', ascending: false)
        .limit(_maxDomande);
    return [for (final riga in righe) DomandaVisitatore.fromMap(riga)];
  }
}
