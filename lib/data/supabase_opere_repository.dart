import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/opera.dart';
import 'opere_repository.dart';

/// Legge e scrive le tabelle create da `supabase/schema.sql`.
class SupabaseOpereRepository implements OpereRepository {
  SupabaseOpereRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Opera?> operaPerCodice(String codice) async {
    final riga = await _client.from('opere').select().eq('codice', codice).maybeSingle();
    return riga == null ? null : Opera.fromMap(riga);
  }

  @override
  Future<({String titolo, String testo})?> traduzione(int operaId, String lingua) async {
    final riga = await _client
        .from('traduzioni_schede')
        .select('titolo, testo')
        .eq('opera_id', operaId)
        .eq('lingua', lingua)
        .maybeSingle();
    if (riga == null) return null;
    return (titolo: riga['titolo'] as String, testo: riga['testo'] as String);
  }

  @override
  Future<void> salvaTraduzione(int operaId, String lingua, String titolo, String testo) async {
    // Se un altro visitatore l'ha già salvata nel frattempo, si tiene quella esistente.
    await _client.from('traduzioni_schede').upsert(
      {'opera_id': operaId, 'lingua': lingua, 'titolo': titolo, 'testo': testo},
      onConflict: 'opera_id,lingua',
      ignoreDuplicates: true,
    );
  }

  @override
  Future<void> salvaDomanda(int operaId, String domanda, String risposta) async {
    await _client
        .from('domande')
        .insert({'opera_id': operaId, 'domanda': domanda, 'risposta': risposta});
  }
}
