import 'dart:convert';

import 'package:http/http.dart' as http;

import 'llm_client.dart';

/// Chiama Groq direttamente dall'app (API compatibile con OpenAI).
class GroqClient implements LlmClient {
  GroqClient({
    required this._apiKey,
    http.Client? httpClient,
    this.modello = 'openai/gpt-oss-120b',
    this.ragionamento = 'low',
    this.temperatura,
  }) : _http = httpClient ?? http.Client();

  static final _endpoint = Uri.parse('https://api.groq.com/openai/v1/chat/completions');
  static const _timeout = Duration(seconds: 30);

  final String _apiKey;
  final http.Client _http;
  final String modello;

  /// Quanto ragiona il modello prima di rispondere: 'low', 'medium' o 'high'.
  final String ragionamento;

  /// Più è bassa, più il modello resta aderente alle istruzioni. Null: quella predefinita.
  final double? temperatura;

  @override
  Future<String> completa(List<MessaggioLlm> messaggi, {bool json = false}) async {
    final http.Response risposta;
    try {
      risposta = await _http
          .post(
            _endpoint,
            headers: {
              'Authorization': 'Bearer $_apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'model': modello,
              'reasoning_effort': ragionamento,
              'temperature': ?temperatura,
              'messages': [for (final m in messaggi) m.toJson()],
              if (json) 'response_format': {'type': 'json_object'},
            }),
          )
          .timeout(_timeout);
    } catch (e) {
      throw LlmException('Groq non raggiungibile: $e');
    }

    if (risposta.statusCode != 200) {
      throw LlmException('Groq ha risposto ${risposta.statusCode}');
    }

    try {
      // bodyBytes + utf8: senza charset nell'header, response.body userebbe latin1 e rovinerebbe gli accenti.
      final dati = jsonDecode(utf8.decode(risposta.bodyBytes)) as Map<String, dynamic>;
      final contenuto = (dati['choices'] as List).first['message']['content'] as String;
      return contenuto.trim();
    } catch (e) {
      throw LlmException('Risposta di Groq non valida: $e');
    }
  }
}
