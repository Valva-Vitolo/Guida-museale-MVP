import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guida_museale/llm/groq_client.dart';
import 'package:guida_museale/llm/llm_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _risposta(String contenuto, {int stato = 200}) => http.Response.bytes(
      utf8.encode(jsonEncode({
        'choices': [
          {
            'message': {'role': 'assistant', 'content': contenuto}
          }
        ]
      })),
      stato,
      headers: {'content-type': 'application/json'}, // senza charset, come può capitare
    );

const _messaggi = [MessaggioLlm('user', 'Ciao')];

void main() {
  test('la temperatura si manda solo se indicata, il ragionamento si può alzare', () async {
    final corpi = <Map<String, dynamic>>[];
    final http = MockClient((req) async {
      corpi.add(jsonDecode(req.body) as Map<String, dynamic>);
      return _risposta('ok');
    });

    await GroqClient(apiKey: 'k', httpClient: http).completa(_messaggi);
    await GroqClient(apiKey: 'k', httpClient: http, ragionamento: 'medium', temperatura: 0.2)
        .completa(_messaggi);

    expect(corpi.first, isNot(contains('temperature')));
    expect(corpi.last['temperature'], 0.2);
    expect(corpi.last['reasoning_effort'], 'medium');
  });

  test('manda modello, reasoning_effort, messaggi e chiave', () async {
    late http.Request inviata;
    final client = GroqClient(
      apiKey: 'k',
      httpClient: MockClient((req) async {
        inviata = req;
        return _risposta('ok');
      }),
    );

    await client.completa(_messaggi);

    expect(inviata.method, 'POST');
    expect(inviata.url.toString(), 'https://api.groq.com/openai/v1/chat/completions');
    expect(inviata.headers['Authorization'], 'Bearer k');
    final body = jsonDecode(inviata.body) as Map<String, dynamic>;
    expect(body['model'], 'openai/gpt-oss-120b');
    expect(body['reasoning_effort'], 'low');
    expect(body['messages'], [
      {'role': 'user', 'content': 'Ciao'}
    ]);
    expect(body.containsKey('response_format'), isFalse);
  });

  test('con json: true chiede una risposta JSON', () async {
    late Map<String, dynamic> body;
    final client = GroqClient(
      apiKey: 'k',
      httpClient: MockClient((req) async {
        body = jsonDecode(req.body) as Map<String, dynamic>;
        return _risposta('{}');
      }),
    );

    await client.completa(_messaggi, json: true);

    expect(body['response_format'], {'type': 'json_object'});
  });

  test('restituisce il testo della risposta, ripulito e con gli accenti corretti', () async {
    final client = GroqClient(
      apiKey: 'k',
      httpClient: MockClient((_) async => _risposta('  Ciao, è così  ')),
    );

    expect(await client.completa(_messaggi), 'Ciao, è così');
  });

  test('stato diverso da 200 → LlmException', () async {
    final client = GroqClient(
      apiKey: 'k',
      httpClient: MockClient((_) async => http.Response('rate limit', 429)),
    );

    expect(client.completa(_messaggi), throwsA(isA<LlmException>()));
  });

  test('errore di rete → LlmException', () async {
    final client = GroqClient(
      apiKey: 'k',
      httpClient: MockClient((_) async => throw const SocketException('offline')),
    );

    expect(client.completa(_messaggi), throwsA(isA<LlmException>()));
  });

  test('risposta senza contenuto → LlmException', () async {
    final client = GroqClient(
      apiKey: 'k',
      httpClient: MockClient((_) async => http.Response('{"choices":[]}', 200)),
    );

    expect(client.completa(_messaggi), throwsA(isA<LlmException>()));
  });
}
