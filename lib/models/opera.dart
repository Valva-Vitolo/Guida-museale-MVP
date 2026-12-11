/// Un'opera del museo, come salvata nella tabella `opere` (scheda in italiano).
class Opera {
  final int id;
  final String codice;
  final String titolo;
  final String autore;
  final String? anno;
  final String? immagineUrl;
  final String testo;

  /// Falso se la scheda è in bozza: la vede solo il curatore.
  final bool pubblicata;

  const Opera({
    required this.id,
    required this.codice,
    required this.titolo,
    required this.autore,
    this.anno,
    this.immagineUrl,
    required this.testo,
    this.pubblicata = true,
  });

  factory Opera.fromMap(Map<String, dynamic> m) => Opera(
        id: (m['id'] as num).toInt(),
        codice: m['codice'] as String,
        titolo: m['titolo'] as String,
        autore: m['autore'] as String,
        anno: m['anno'] as String?,
        immagineUrl: m['immagine_url'] as String?,
        testo: m['testo'] as String,
        // Senza `curatore.sql` la colonna non c'è: le opere sono tutte pubblicate.
        pubblicata: m['stato'] != 'bozza',
      );
}

/// La scheda mostrata al visitatore: l'opera, più titolo e testo nella lingua richiesta.
class Scheda {
  final Opera opera;
  final String lingua;
  final String titolo;
  final String testo;

  /// Vero se la traduzione non è riuscita e la scheda è rimasta in italiano.
  final bool traduzioneFallita;

  const Scheda({
    required this.opera,
    required this.lingua,
    required this.titolo,
    required this.testo,
    this.traduzioneFallita = false,
  });
}

final _soloCifre = RegExp(r'^\d+$');

/// Pulisce il codice inserito dal visitatore: toglie gli spazi e, se è numerico
/// e più corto di 3 cifre, aggiunge gli zeri iniziali (" 12 " → "012").
String normalizzaCodice(String input) {
  final codice = input.replaceAll(RegExp(r'\s'), '');
  if (_soloCifre.hasMatch(codice) && codice.length < 3) {
    return codice.padLeft(3, '0');
  }
  return codice;
}
