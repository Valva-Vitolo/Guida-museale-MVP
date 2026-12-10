import 'dart:ui';

/// Lingue in cui l'app mostra interfaccia e schede. Le schede nel database sono in italiano.
const List<String> lingueSupportate = ['it', 'en', 'fr', 'de', 'es'];

/// Lingua usata quando quella del telefono non è tra le supportate.
const String linguaRiserva = 'en';

/// Nome di ogni lingua scritto nella lingua stessa, per il selettore.
const Map<String, String> nomiLingue = {
  'it': 'Italiano',
  'en': 'English',
  'fr': 'Français',
  'de': 'Deutsch',
  'es': 'Español',
};

/// Locale per la sintesi vocale (flutter_tts).
const Map<String, String> localiTts = {
  'it': 'it-IT',
  'en': 'en-US',
  'fr': 'fr-FR',
  'de': 'de-DE',
  'es': 'es-ES',
};

/// Prima lingua supportata tra quelle del telefono, nell'ordine di preferenza; altrimenti inglese.
String linguaIniziale(List<Locale> localiSistema) {
  for (final locale in localiSistema) {
    if (lingueSupportate.contains(locale.languageCode)) return locale.languageCode;
  }
  return linguaRiserva;
}
