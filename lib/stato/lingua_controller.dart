import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lingue.dart';

/// Lingua corrente dell'app. All'inizio è quella salvata, altrimenti quella del telefono.
class LinguaController extends ValueNotifier<String> {
  LinguaController._(this._prefs, String lingua) : super(lingua);

  static const _chiave = 'lingua';

  final SharedPreferences _prefs;

  static Future<LinguaController> carica(
    SharedPreferences prefs,
    List<Locale> localiSistema,
  ) async {
    final salvata = prefs.getString(_chiave);
    final lingua = salvata != null && lingueSupportate.contains(salvata)
        ? salvata
        : linguaIniziale(localiSistema);
    return LinguaController._(prefs, lingua);
  }

  /// Cambia lingua e la ricorda per le aperture successive. Ignora lingue non supportate.
  Future<void> imposta(String lingua) async {
    if (!lingueSupportate.contains(lingua)) return;
    value = lingua;
    await _prefs.setString(_chiave, lingua);
  }
}
