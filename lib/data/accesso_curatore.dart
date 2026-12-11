import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CredenzialiErrateException implements Exception {
  const CredenzialiErrateException();
}

/// Accesso del curatore. In produzione è Supabase Auth, nei test un finto.
abstract interface class AccessoCuratore {
  /// Vero finché il curatore è collegato; torna falso anche se la sessione scade.
  ValueListenable<bool> get collegato;

  /// Lancia [CredenzialiErrateException] se email o password non sono giuste.
  Future<void> entra(String email, String password);

  Future<void> esci();
}

class SupabaseAccessoCuratore implements AccessoCuratore {
  SupabaseAccessoCuratore(this._auth) : _collegato = ValueNotifier(_auth.currentSession != null) {
    _auth.onAuthStateChange.listen(
      (stato) => _collegato.value = stato.session != null,
      // Un rinnovo della sessione non riuscito per la rete non è un'uscita.
      onError: (Object _) {},
    );
  }

  final GoTrueClient _auth;
  final ValueNotifier<bool> _collegato;

  @override
  ValueListenable<bool> get collegato => _collegato;

  @override
  Future<void> entra(String email, String password) async {
    try {
      await _auth.signInWithPassword(email: email, password: password);
    } on AuthApiException catch (e) {
      if (e.code == 'invalid_credentials') throw const CredenzialiErrateException();
      rethrow;
    }
  }

  // Solo su questo dispositivo: un collega collegato altrove resta collegato.
  @override
  Future<void> esci() => _auth.signOut(scope: SignOutScope.local);
}
