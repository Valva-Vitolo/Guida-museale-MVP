import 'opera.dart';

/// I dati di un'opera come li compila il curatore, prima del salvataggio.
class DatiOpera {
  final String codice;
  final String titolo;
  final String autore;
  final String? anno;
  final String? immagineUrl;
  final String testo;
  final bool pubblicata;

  const DatiOpera({
    required this.codice,
    required this.titolo,
    required this.autore,
    this.anno,
    this.immagineUrl,
    required this.testo,
    required this.pubblicata,
  });

  Map<String, Object?> toMap() => {
        'codice': codice,
        'titolo': titolo,
        'autore': autore,
        'anno': anno,
        'immagine_url': immagineUrl,
        'testo': testo,
        'stato': pubblicata ? 'pubblicata' : 'bozza',
      };
}

/// Scheda scritta dall'LLM a partire dagli appunti, ancora da revisionare.
class SchedaGenerata {
  final String testo;

  /// Dati mancanti, ambigui o contraddittori negli appunti, da controllare a mano.
  final List<String> daVerificare;

  const SchedaGenerata({required this.testo, required this.daVerificare});
}

/// Una domanda fatta da un visitatore in chat, con la risposta ricevuta.
class DomandaVisitatore {
  final String domanda;
  final String risposta;
  final DateTime creataIl;

  const DomandaVisitatore({
    required this.domanda,
    required this.risposta,
    required this.creataIl,
  });

  factory DomandaVisitatore.fromMap(Map<String, dynamic> m) => DomandaVisitatore(
        domanda: m['domanda'] as String,
        risposta: m['risposta'] as String,
        creataIl: DateTime.parse(m['creato_il'] as String),
      );
}

/// Il primo codice numerico non ancora usato, a tre cifre: con 001, 002 e 004 è "003".
String primoCodiceLibero(Iterable<Opera> opere) {
  final usati = {for (final o in opere) int.tryParse(o.codice)};
  var n = 1;
  while (usati.contains(n)) {
    n++;
  }
  return normalizzaCodice('$n');
}
