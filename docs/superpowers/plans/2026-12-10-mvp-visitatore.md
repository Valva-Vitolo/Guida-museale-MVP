# MVP lato visitatore – piano di implementazione

> **Per agenti:** SUB-SKILL RICHIESTA: superpowers:subagent-driven-development (consigliata) oppure superpowers:executing-plans, task per task. I passi usano le checkbox (`- [ ]`).

**Obiettivo:** app Flutter in cui il visitatore apre la scheda di un'opera con codice o QR, la legge e la ascolta nella sua lingua e fa domande in chat a un LLM.

**Architettura:** l'app legge e scrive su Supabase (`supabase_flutter`, chiave pubblica, senza login) e chiama Groq direttamente via HTTP. La logica sta in servizi Dart puri (`SchedaService`, `ChatService`) che dipendono da due interfacce (`OpereRepository`, `LlmClient`), così i test usano dei finti. Le chiavi arrivano da `config.json` con `--dart-define-from-file`.

**Stack:** Flutter 3.50 / Dart 3.14, `material_ui`, `supabase_flutter`, `http`, `shared_preferences`, `flutter_tts`, `mobile_scanner`; dev: `qr`, `image` (generazione PNG dei QR).

**Spec:** `docs/design-mvp-visitatore.md`

## Vincoli globali

- **Nessun commit, push o branch**: i commit li fa il gruppo. Ogni task finisce con i test verdi, non con un commit.
- Import dell'interfaccia: `package:material_ui/material_ui.dart` (come il template del progetto), non `package:flutter/material.dart`.
- Lingue: `it`, `en`, `fr`, `de`, `es`. Lingua del telefono non supportata → `en`. Le schede nel database sono in italiano.
- Limite morbido: 20 domande per opera per sessione di chat.
- Modello Groq: `openai/gpt-oss-120b`, con `"reasoning_effort": "low"`; endpoint `https://api.groq.com/openai/v1/chat/completions`. Verificato il 10/12/2026 sull'account del gruppo.
- Chiavi in `config.json`: `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `GROQ_API_KEY`. `config.json` è già in `.gitignore`; `config.example.json` esiste già.
- Comando di avvio: `flutter run --dart-define-from-file=config.json`.
- Nomi di classi, file e testi in italiano, come nello spec.

## Punti critici per la revisione

1. App avviata senza `config.json` o con una chiave vuota → schermata che elenca le chiavi mancanti, nessun crash (test nel Task 1).
2. Codice inserito con spazi o senza zeri iniziali (`" 12 "`) → normalizzato in `"012"` e trovato (test nel Task 3).
3. Groq irraggiungibile, risposta d'errore o JSON non valido durante la traduzione → scheda mostrata in italiano con un avviso (test nel Task 5).
4. Errore di Groq in chat → messaggio d'errore in chat, domanda non conteggiata nel limite, si può riprovare (test nel Task 6).
5. Immagine dell'opera che non si carica (Wikimedia irraggiungibile o 403) → segnaposto, la scheda resta leggibile (test nel Task 7).

---

### Task 1: Fondamenta (dipendenze, configurazione, database)

**File:**
- Modifica: `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml`, `lib/main.dart`
- Crea: `lib/config.dart`, `supabase/schema.sql`, `supabase/seed.sql`
- Test: `test/config_test.dart`

**Interfacce:**
- Produce: `class AppConfig { final String supabaseUrl, supabaseAnonKey, groqApiKey; const AppConfig({...}); factory AppConfig.fromEnvironment(); List<String> get chiaviMancanti; }` — `chiaviMancanti` restituisce i nomi (`'SUPABASE_URL'`, …) delle chiavi vuote.

- [ ] **Passo 1:** `flutter pub add supabase_flutter http shared_preferences flutter_tts mobile_scanner` e `flutter pub add --dev qr image`. Atteso: `flutter pub get` senza errori.
- [ ] **Passo 2:** aggiungere `<uses-permission android:name="android.permission.INTERNET"/>` al manifest principale (Flutter lo mette solo in debug).
- [ ] **Passo 3: test che fallisce**

```dart
test('chiaviMancanti elenca le chiavi vuote', () {
  const c = AppConfig(supabaseUrl: 'https://x.supabase.co', supabaseAnonKey: '', groqApiKey: '');
  expect(c.chiaviMancanti, ['SUPABASE_ANON_KEY', 'GROQ_API_KEY']);
});
test('nessuna chiave mancante se tutte presenti', () {
  const c = AppConfig(supabaseUrl: 'u', supabaseAnonKey: 'a', groqApiKey: 'g');
  expect(c.chiaviMancanti, isEmpty);
});
```

- [ ] **Passo 4:** `flutter test test/config_test.dart` → FAIL (AppConfig non esiste).
- [ ] **Passo 5:** implementare `AppConfig` in `lib/config.dart`; `fromEnvironment` usa `String.fromEnvironment` con i nomi delle chiavi.
- [ ] **Passo 6:** `flutter test test/config_test.dart` → PASS.
- [ ] **Passo 7:** in `main.dart`, se `chiaviMancanti` non è vuota, `runApp` di una schermata semplice che le elenca ("Configurazione mancante: …"); altrimenti `Supabase.initialize` e avvio dell'app (per ora una schermata vuota, collegata nel Task 7).
- [ ] **Passo 8:** scrivere `supabase/schema.sql`:
  - `opere(id bigint generated always as identity primary key, codice text unique not null, titolo text not null, autore text not null, anno text, immagine_url text, testo text not null)`
  - `traduzioni_schede(id … primary key, opera_id bigint not null references opere(id) on delete cascade, lingua text not null check (lingua in ('en','fr','de','es')), titolo text not null, testo text not null, creato_il timestamptz not null default now(), unique (opera_id, lingua))`
  - `domande(id … primary key, opera_id bigint not null references opere(id) on delete cascade, domanda text not null, risposta text not null, creato_il timestamptz not null default now())`
  - RLS attivo su tutte e tre; policy per `anon`: `select` su `opere` e `traduzioni_schede`, `insert` su `traduzioni_schede` e `domande`; `grant` espliciti corrispondenti a `anon`.
- [ ] **Passo 9:** scrivere `supabase/seed.sql` con 6 opere di pubblico dominio, codici `001`–`006`: *Notte stellata* (Van Gogh, 1889), *Gioconda* (Leonardo, 1503–1519), *Nascita di Venere* (Botticelli, 1485 ca.), *Ragazza con l'orecchino di perla* (Vermeer, 1665 ca.), *La grande onda di Kanagawa* (Hokusai, 1831 ca.), *Impressione, levar del sole* (Monet, 1872). Testo scheda originale in italiano, 120–180 parole ciascuna. `immagine_url` nella forma `https://commons.wikimedia.org/wiki/Special:FilePath/<file>?width=800`; verificare ogni URL con `curl -sIL -A "GuidaMusealeMVP/1.0" <url>` → ultimo stato `200`.
- [ ] **Passo 10 (a cura del gruppo):** eseguire `schema.sql` poi `seed.sql` nell'SQL Editor di Supabase e mettere la chiave pubblica (anon/publishable) in `config.json`. Verifica: `curl "<SUPABASE_URL>/rest/v1/opere?select=codice" -H "apikey: <chiave>"` restituisce 6 codici.

### Task 2: Lingue e testi dell'interfaccia

**File:**
- Crea: `lib/lingue.dart`, `lib/l10n/testi.dart`, `lib/stato/lingua_controller.dart`
- Test: `test/lingue_test.dart`, `test/testi_test.dart`, `test/lingua_controller_test.dart`

**Interfacce:**
- Produce:
  - `const List<String> lingueSupportate = ['it','en','fr','de','es'];`
  - `const Map<String,String> nomiLingue` (`'it':'Italiano'`, `'en':'English'`, `'fr':'Français'`, `'de':'Deutsch'`, `'es':'Español'`)
  - `const Map<String,String> localiTts` (`it-IT`, `en-US`, `fr-FR`, `de-DE`, `es-ES`)
  - `String linguaIniziale(List<Locale> localiSistema)` — prima lingua supportata nell'ordine del sistema, altrimenti `'en'`
  - `enum Testo { titoloApp, codiceOpera, apri, scansionaQr, inquadraQr, scegliLingua, ascolta, ferma, faiUnaDomanda, chiediAllOpera, scriviDomanda, invia, inserisciCodice, operaNonTrovata, erroreRete, riprova, traduzioneNonDisponibile, limiteRaggiunto, domandeRimaste }`
  - `String t(String lingua, Testo testo)`; `domandeRimaste` contiene il segnaposto `{n}`
  - `class LinguaController extends ValueNotifier<String> { static Future<LinguaController> carica(SharedPreferences prefs, List<Locale> localiSistema); Future<void> imposta(String lingua); }` — chiave di salvataggio `'lingua'`

- [ ] **Passo 1: test che falliscono**

```dart
expect(linguaIniziale([Locale('de','DE')]), 'de');
expect(linguaIniziale([Locale('ja'), Locale('fr')]), 'fr');
expect(linguaIniziale([Locale('ja')]), 'en');
expect(linguaIniziale([]), 'en');

// testi_test: ogni Testo ha un valore non vuoto in ogni lingua
for (final l in lingueSupportate) { for (final x in Testo.values) { expect(t(l, x), isNotEmpty); } }
expect(t('en', Testo.apri), 'Open');
expect(t('it', Testo.apri), 'Apri');

// lingua_controller_test (SharedPreferences.setMockInitialValues)
// senza valore salvato → lingua di sistema; con 'lingua':'es' salvato → 'es'; imposta('fr') → value 'fr' e prefs 'fr'
```

- [ ] **Passo 2:** `flutter test test/lingue_test.dart test/testi_test.dart test/lingua_controller_test.dart` → FAIL.
- [ ] **Passo 3:** implementare i tre file. `imposta` ignora lingue non in `lingueSupportate`.
- [ ] **Passo 4:** stessi test → PASS.

### Task 3: Modelli e codice dell'opera

**File:**
- Crea: `lib/models/opera.dart`
- Test: `test/opera_test.dart`

**Interfacce:**
- Produce:
  - `class Opera { final int id; final String codice, titolo, autore, testo; final String? anno, immagineUrl; factory Opera.fromMap(Map<String,dynamic> m); }` — colonne `id, codice, titolo, autore, anno, immagine_url, testo`
  - `class Scheda { final Opera opera; final String lingua, titolo, testo; final bool traduzioneFallita; }`
  - `String normalizzaCodice(String input)` — toglie spazi; se sono solo cifre e meno di 3, completa con zeri a sinistra

- [ ] **Passo 1: test che falliscono**

```dart
expect(normalizzaCodice(' 12 '), '012');
expect(normalizzaCodice('001'), '001');
expect(normalizzaCodice('0 0 5'), '005');
expect(normalizzaCodice(''), '');
expect(normalizzaCodice('A7'), 'A7');
final o = Opera.fromMap({'id': 1, 'codice': '001', 'titolo': 'Notte stellata', 'autore': 'Vincent van Gogh', 'anno': '1889', 'immagine_url': null, 'testo': 'x'});
expect(o.immagineUrl, isNull); expect(o.anno, '1889');
```

- [ ] **Passo 2:** `flutter test test/opera_test.dart` → FAIL.
- [ ] **Passo 3:** implementare.
- [ ] **Passo 4:** `flutter test test/opera_test.dart` → PASS.

### Task 4: Client Groq e prompt

**File:**
- Crea: `lib/llm/llm_client.dart`, `lib/llm/groq_client.dart`, `lib/llm/prompt.dart`
- Test: `test/groq_client_test.dart`, `test/prompt_test.dart`

**Interfacce:**
- Consuma: `Opera`, `nomiLingue`.
- Produce:
  - `class MessaggioLlm { final String ruolo; final String contenuto; const MessaggioLlm(this.ruolo, this.contenuto); Map<String,String> toJson(); }` — ruoli `'system'`, `'user'`, `'assistant'`
  - `abstract interface class LlmClient { Future<String> completa(List<MessaggioLlm> messaggi, {bool json = false}); }`
  - `class LlmException implements Exception { final String messaggio; }`
  - `class GroqClient implements LlmClient { GroqClient({required String apiKey, http.Client? httpClient, String modello = 'openai/gpt-oss-120b'}); }`
  - `String promptSistemaChat(Opera opera)`
  - `List<MessaggioLlm> messaggiTraduzione(Opera opera, String lingua)`
  - `({String titolo, String testo}) leggiTraduzione(String json)` — `FormatException` se manca un campo o è vuoto

- [ ] **Passo 1: test che falliscono** (con `MockClient` di `package:http/testing.dart`)

```dart
// la richiesta contiene modello, reasoning_effort 'low', header Authorization 'Bearer k'
// con json: true il body ha response_format {'type': 'json_object'}; con json: false non ce l'ha
// risposta 200 con choices[0].message.content '  Ciao è  ' → completa restituisce 'Ciao è' (decodifica UTF-8 da bodyBytes)
// risposta 429 → throwsA(isA<LlmException>())
// MockClient che lancia SocketException → throwsA(isA<LlmException>())

// prompt_test
expect(promptSistemaChat(opera), allOf(contains(opera.titolo), contains(opera.autore), contains(opera.testo)));
expect(messaggiTraduzione(opera, 'de').first.contenuto, contains('Deutsch'));
expect(leggiTraduzione('{"titolo":"Starry Night","testo":"Oil"}').titolo, 'Starry Night');
expect(() => leggiTraduzione('{"titolo":"x"}'), throwsFormatException);
expect(() => leggiTraduzione('non json'), throwsFormatException);
```

- [ ] **Passo 2:** `flutter test test/groq_client_test.dart test/prompt_test.dart` → FAIL.
- [ ] **Passo 3:** implementare. `GroqClient`: timeout 30 s; qualsiasi errore di rete, timeout o stato diverso da 200 → `LlmException`. Il prompt della chat dice all'LLM di: rispondere solo sull'opera indicata, basandosi sulla scheda; rispondere in breve (massimo 120 parole) nella stessa lingua della domanda del visitatore; dire che non lo sa se la scheda non basta, senza inventare; rifiutare con gentilezza le domande fuori tema. Il prompt di traduzione chiede solo JSON `{"titolo": …, "testo": …}` tradotto nella lingua indicata, mantenendo nomi propri e date.
- [ ] **Passo 4:** stessi test → PASS.

### Task 5: Repository Supabase e caricamento della scheda

**File:**
- Crea: `lib/data/opere_repository.dart`, `lib/data/supabase_opere_repository.dart`, `lib/servizi/scheda_service.dart`
- Test: `test/scheda_service_test.dart` (con un `FakeOpereRepository` e un `FakeLlmClient` in `test/fakes.dart`)

**Interfacce:**
- Consuma: `Opera`, `Scheda`, `normalizzaCodice`, `LlmClient`, `LlmException`, `messaggiTraduzione`, `leggiTraduzione`.
- Produce:
  - `abstract interface class OpereRepository { Future<Opera?> operaPerCodice(String codice); Future<({String titolo, String testo})?> traduzione(int operaId, String lingua); Future<void> salvaTraduzione(int operaId, String lingua, String titolo, String testo); Future<void> salvaDomanda(int operaId, String domanda, String risposta); }`
  - `class SupabaseOpereRepository implements OpereRepository { SupabaseOpereRepository(SupabaseClient client); }` — `salvaTraduzione` con `upsert(..., onConflict: 'opera_id,lingua', ignoreDuplicates: true)`
  - `class OperaNonTrovataException implements Exception {}`
  - `class SchedaService { SchedaService(OpereRepository repo, LlmClient llm); Future<Scheda> carica(String codice, String lingua); }`
  - `test/fakes.dart`: `FakeOpereRepository` (mappa codice→Opera, traduzioni in memoria, lista delle domande salvate, flag per far fallire i salvataggi) e `FakeLlmClient` (risposte in coda, oppure eccezione da lanciare; registra i messaggi ricevuti)

- [ ] **Passo 1: test che falliscono**

```dart
// lingua 'it' → testo originale, nessuna chiamata all'LLM
// codice ' 1 ' → cerca '001' (normalizzazione)
// codice inesistente → throwsA(isA<OperaNonTrovataException>())
// 'en' con traduzione già salvata → la usa, nessuna chiamata all'LLM
// 'en' senza traduzione → chiama l'LLM con json: true, mostra la traduzione e la salva nel repo
// 'en' con LLM che lancia LlmException → scheda in italiano, traduzioneFallita == true
// 'en' con LLM che restituisce JSON non valido → scheda in italiano, traduzioneFallita == true
// salvataggio della traduzione che fallisce → la scheda tradotta viene comunque restituita
```

- [ ] **Passo 2:** `flutter test test/scheda_service_test.dart` → FAIL.
- [ ] **Passo 3:** implementare i tre file. Gli errori di lettura dal repository (rete) non vengono catturati da `SchedaService`: li gestisce la UI.
- [ ] **Passo 4:** `flutter test test/scheda_service_test.dart` → PASS.

### Task 6: Servizio della chat

**File:**
- Crea: `lib/servizi/chat_service.dart`
- Test: `test/chat_service_test.dart`

**Interfacce:**
- Consuma: `Opera`, `LlmClient`, `LlmException`, `MessaggioLlm`, `promptSistemaChat`, `OpereRepository`, fakes del Task 5.
- Produce:
  - `class LimiteRaggiuntoException implements Exception {}`
  - `class ChatService { ChatService({required Opera opera, required LlmClient llm, required OpereRepository repo, int limite = 20}); List<MessaggioLlm> get cronologia; int get domandeRimaste; Future<String> chiedi(String domanda); }` — `cronologia` è non modificabile ed esclude il messaggio di sistema

- [ ] **Passo 1: test che falliscono**

```dart
// chiedi('Chi è l'autore?') → manda all'LLM [system con promptSistemaChat, user]; restituisce la risposta; cronologia ha 2 messaggi
// seconda domanda → l'LLM riceve anche la coppia precedente
// domandeRimaste parte da 20 e scende di 1 per risposta riuscita
// con limite: 1, dopo una domanda → chiedi lancia LimiteRaggiuntoException, l'LLM non viene chiamato
// LLM che lancia LlmException → l'eccezione si propaga, cronologia invariata, domandeRimaste invariato
// domanda vuota o solo spazi → throwsArgumentError
// ogni risposta riuscita viene salvata con repo.salvaDomanda; se il salvataggio fallisce, chiedi restituisce comunque la risposta
```

- [ ] **Passo 2:** `flutter test test/chat_service_test.dart` → FAIL.
- [ ] **Passo 3:** implementare. Il salvataggio della domanda non blocca la risposta (`unawaited` con errore ignorato, o `try/catch`).
- [ ] **Passo 4:** `flutter test test/chat_service_test.dart` → PASS.

### Task 7: Schermate e collegamento dell'app

**File:**
- Crea: `lib/app.dart`, `lib/ui/home_page.dart`, `lib/ui/selettore_lingua.dart`, `lib/ui/scanner_page.dart`, `lib/ui/scheda_page.dart`, `lib/ui/chat_page.dart`, `lib/ui/lettore.dart`
- Modifica: `lib/main.dart`
- Test: `test/home_page_test.dart`, `test/scheda_page_test.dart`, `test/chat_page_test.dart`

**Interfacce:**
- Consuma: tutto quanto sopra.
- Produce:
  - `abstract interface class Lettore { Future<void> leggi(String testo, String lingua); Future<void> ferma(); }` e `class FlutterTtsLettore implements Lettore` (usa `localiTts`)
  - `class Servizi { final LinguaController lingua; final SchedaService schede; final LlmClient llm; final OpereRepository repo; final Lettore lettore; }`
  - `class GuidaMusealeApp extends StatelessWidget { const GuidaMusealeApp({required Servizi servizi}); }` — i testi vengono tutti da `t()`, quindi niente `flutter_localizations`: le schermate si ricostruiscono ascoltando `servizi.lingua` (`ValueListenableBuilder`)
  - `HomePage({required Servizi servizi})`, `SchedaPage({required Servizi servizi, required String codice})`, `ChatPage({required Servizi servizi, required Opera opera, int limite = 20})`, `ScannerPage()` (restituisce il testo del QR con `Navigator.pop`)

Schermate come nello schizzo dello spec: home con campo codice, Apri, Scansiona QR e pulsante lingua (`🌐 IT ▾`) che apre la lista `nomiLingue` con la spunta sulla lingua attiva; scheda con immagine (`errorBuilder` → segnaposto con icona, header `User-Agent: GuidaMusealeMVP/1.0`), titolo, autore e anno, testo, avviso `traduzioneNonDisponibile` se `traduzioneFallita`, Ascolta/Ferma, Fai una domanda; chat con elenco messaggi, campo di testo, Invia, contatore `domandeRimaste`, messaggio d'errore con Riprova. Tutti i testi passano da `t(lingua, …)`.

- [ ] **Passo 1: test che falliscono** (widget test con i fakes e un `FakeLettore`)

```dart
// home: tap su Apri con campo vuoto → compare t('it', Testo.inserisciCodice)
// home: scelta 'English' dal selettore → il pulsante mostra 'Open'
// scheda: codice '999' non presente → compare t('it', Testo.operaNonTrovata)
// scheda: repository che lancia un'eccezione → compare t('it', Testo.erroreRete) e il pulsante Riprova
// scheda: opera '001' → titolo visibile; immagine non caricabile nei test → icona segnaposto visibile
// scheda: traduzioneFallita → compare t('en', Testo.traduzioneNonDisponibile)
// scheda: tap su Ascolta → FakeLettore riceve (testo della scheda, lingua corrente)
// chat: con limite 1, dopo una risposta il campo è disabilitato e compare t('it', Testo.limiteRaggiunto)
// chat: LLM che fallisce → compare t('it', Testo.erroreRete), il testo della domanda resta nel campo
```

- [ ] **Passo 2:** `flutter test test/home_page_test.dart test/scheda_page_test.dart test/chat_page_test.dart` → FAIL.
- [ ] **Passo 3:** implementare le schermate e `app.dart`; in `main.dart` creare `Servizi` (`SupabaseOpereRepository(Supabase.instance.client)`, `GroqClient(apiKey: config.groqApiKey)`, `LinguaController.carica(await SharedPreferences.getInstance(), PlatformDispatcher.instance.locales)`, `FlutterTtsLettore()`).
- [ ] **Passo 4:** stessi test → PASS; poi `flutter test` (tutti) → PASS e `flutter analyze` → nessun problema.
- [ ] **Passo 5:** prova sull'emulatore: `flutter emulators --launch Medium_Phone_API_37.0`, poi `flutter run --dart-define-from-file=config.json`. Verificare a mano: codice `001` apre la scheda; cambio lingua in English traduce la scheda (seconda apertura istantanea); una domanda in spagnolo riceve risposta in spagnolo; Ascolta legge la scheda.

### Task 8: QR, screenshot e README

**File:**
- Crea: `tool/genera_qr.dart`, `docs/qr/001.png` … `006.png`, `docs/screenshot/` (immagini), `README.md` (sostituisce quello del template)

- [ ] **Passo 1:** `tool/genera_qr.dart` scrive un PNG per ogni codice `001`–`006` in `docs/qr/` (contenuto del QR = solo il codice), con i pacchetti `qr` e `image`. Verifica: `dart run tool/genera_qr.dart` crea 6 file; decodificarne uno (es. con l'app su telefono vero) restituisce `001`.
- [ ] **Passo 2:** screenshot dall'emulatore (`adb exec-out screencap -p > docs/screenshot/<nome>.png`, `adb` in `%LOCALAPPDATA%\Android\Sdk\platform-tools`): home, selettore lingua, scheda in italiano, scheda in inglese, chat con una risposta.
- [ ] **Passo 3:** `README.md` in italiano: cos'è l'app, struttura dell'archivio (cartelle `lib/`, `supabase/`, `test/`, `tool/`, `docs/`), come configurare (`config.example.json` → `config.json`), come creare il database (`schema.sql` poi `seed.sql`), come avviare, codici delle opere demo, limiti noti (chiave Groq nell'app, lato curatore non ancora presente). Usare la skill humanizer per il testo.
- [ ] **Passo 4:** `flutter test` e `flutter analyze` di nuovo → verdi.
