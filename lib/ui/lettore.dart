import 'package:flutter_tts/flutter_tts.dart';

import '../lingue.dart';

/// Lettura ad alta voce della scheda (l'"audioguida").
abstract interface class Lettore {
  /// Legge [testo] nella [lingua]; il Future finisce quando la lettura è terminata o fermata.
  Future<void> leggi(String testo, String lingua);

  Future<void> ferma();
}

/// Usa la sintesi vocale del telefono.
class FlutterTtsLettore implements Lettore {
  final FlutterTts _tts = FlutterTts();

  @override
  Future<void> leggi(String testo, String lingua) async {
    await _tts.setLanguage(localiTts[lingua] ?? localiTts['en']!);
    await _tts.awaitSpeakCompletion(true);
    await _tts.speak(testo);
  }

  @override
  Future<void> ferma() async {
    await _tts.stop();
  }
}
