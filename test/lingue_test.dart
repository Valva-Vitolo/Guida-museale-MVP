import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/lingue.dart';

void main() {
  group('linguaIniziale', () {
    test('usa la lingua del telefono se supportata', () {
      expect(linguaIniziale([const Locale('de', 'DE')]), 'de');
    });

    test('prende la prima lingua supportata nell\'ordine del sistema', () {
      expect(linguaIniziale([const Locale('ja'), const Locale('fr')]), 'fr');
    });

    test('lingua non supportata → inglese', () {
      expect(linguaIniziale([const Locale('ja')]), 'en');
    });

    test('nessuna lingua di sistema → inglese', () {
      expect(linguaIniziale([]), 'en');
    });
  });

  test('ogni lingua supportata ha nome e locale per la sintesi vocale', () {
    expect(lingueSupportate, ['it', 'en', 'fr', 'de', 'es']);
    for (final l in lingueSupportate) {
      expect(nomiLingue[l], isNotEmpty);
      expect(localiTts[l], isNotEmpty);
    }
    expect(nomiLingue['fr'], 'Français');
    expect(localiTts['it'], 'it-IT');
  });
}
