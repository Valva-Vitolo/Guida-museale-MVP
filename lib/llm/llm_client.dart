/// Un messaggio della conversazione con l'LLM. Ruoli: 'system', 'user', 'assistant'.
class MessaggioLlm {
  final String ruolo;
  final String contenuto;

  const MessaggioLlm(this.ruolo, this.contenuto);

  Map<String, String> toJson() => {'role': ruolo, 'content': contenuto};
}

/// Qualsiasi servizio LLM usato dall'app. Nei test si sostituisce con un finto.
abstract interface class LlmClient {
  /// Restituisce il testo della risposta. Con [json] chiede una risposta in formato JSON.
  /// Lancia [LlmException] se il servizio non risponde o risponde con un errore.
  Future<String> completa(List<MessaggioLlm> messaggi, {bool json = false});
}

class LlmException implements Exception {
  final String messaggio;

  const LlmException(this.messaggio);

  @override
  String toString() => 'LlmException: $messaggio';
}
