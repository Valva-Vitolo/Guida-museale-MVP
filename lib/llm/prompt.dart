import 'dart:convert';

import '../lingue.dart';
import '../models/opera.dart';
import 'llm_client.dart';

/// Istruzioni per la chat: l'LLM risponde solo sull'opera, basandosi sulla scheda.
String promptSistemaChat(Opera opera) {
  final anno = opera.anno == null ? '' : ', ${opera.anno}';
  return '''
Sei la guida di un museo e rispondi alle domande dei visitatori su una sola opera:
"${opera.titolo}" di ${opera.autore}$anno.

Questa è la scheda dell'opera scritta dal museo:
"""
${opera.testo}
"""

Regole:
- Rispondi in modo chiaro e breve: al massimo 120 parole.
- Basati sulla scheda. Puoi aggiungere informazioni generali sull'opera e sull'autore solo se sei sicuro che siano corrette.
- Se la risposta non è nella scheda e non ne sei sicuro, dillo con sincerità invece di inventare.
- Se la domanda non riguarda quest'opera, il suo autore o l'arte, rifiuta con gentilezza e invita a fare una domanda sull'opera.
- Non usare formattazione Markdown: solo testo semplice.
- LINGUA: la scheda è in italiano solo perché è la tua fonte. Scrivi tutta la risposta nella lingua della domanda (domanda in spagnolo → risposta tutta in spagnolo, domanda in tedesco → tutta in tedesco), senza parole italiane tranne nomi propri e titoli di opere.''';
}

/// Aggiunto in coda all'ultima domanda inviata all'LLM. È in inglese apposta: con la
/// scheda in italiano il modello tendeva a infilare parole italiane nelle risposte
/// in altre lingue (prova del 10/12/2026: 1 risposta su 3 in spagnolo → 0 su 6).
const promemoriaLingua = '[Reply entirely in the language of the question above.]';

/// Messaggi per tradurre titolo e testo della scheda nella [lingua] indicata.
List<MessaggioLlm> messaggiTraduzione(Opera opera, String lingua) {
  final nome = nomiLingue[lingua] ?? lingua;
  return [
    MessaggioLlm(
      'system',
      'Sei un traduttore per un museo. Traduci dall\'italiano in $nome '
          '(codice lingua "$lingua") il titolo e il testo della scheda che ricevi in JSON. '
          'Usa il titolo con cui l\'opera è conosciuta in quella lingua, se esiste. '
          'Mantieni nomi propri, date, misure e divisione in paragrafi. '
          'Rispondi solo con un oggetto JSON con le chiavi "titolo" e "testo".',
    ),
    MessaggioLlm('user', jsonEncode({'titolo': opera.titolo, 'testo': opera.testo})),
  ];
}

/// Legge la risposta JSON della traduzione. [FormatException] se non è valida.
({String titolo, String testo}) leggiTraduzione(String json) {
  final dati = jsonDecode(json); // lancia già FormatException se non è JSON
  if (dati is! Map<String, dynamic>) {
    throw const FormatException('La traduzione non è un oggetto JSON');
  }
  final titolo = dati['titolo'];
  final testo = dati['testo'];
  if (titolo is! String || titolo.trim().isEmpty || testo is! String || testo.trim().isEmpty) {
    throw const FormatException('Nella traduzione mancano titolo o testo');
  }
  return (titolo: titolo.trim(), testo: testo.trim());
}
