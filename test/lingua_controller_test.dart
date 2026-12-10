import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/stato/lingua_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('senza scelta salvata usa la lingua del telefono', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final c = await LinguaController.carica(prefs, [const Locale('de')]);

    expect(c.value, 'de');
  });

  test('la scelta salvata vince sulla lingua del telefono', () async {
    SharedPreferences.setMockInitialValues({'lingua': 'es'});
    final prefs = await SharedPreferences.getInstance();

    final c = await LinguaController.carica(prefs, [const Locale('de')]);

    expect(c.value, 'es');
  });

  test('una scelta salvata non più supportata viene ignorata', () async {
    SharedPreferences.setMockInitialValues({'lingua': 'ja'});
    final prefs = await SharedPreferences.getInstance();

    final c = await LinguaController.carica(prefs, [const Locale('fr')]);

    expect(c.value, 'fr');
  });

  test('imposta cambia la lingua e la salva', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = await LinguaController.carica(prefs, [const Locale('it')]);

    await c.imposta('fr');

    expect(c.value, 'fr');
    expect(prefs.getString('lingua'), 'fr');
  });

  test('imposta ignora una lingua non supportata', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = await LinguaController.carica(prefs, [const Locale('it')]);

    await c.imposta('ja');

    expect(c.value, 'it');
    expect(prefs.getString('lingua'), isNull);
  });
}
