# Guida Museale – MVP

App mobile che fa da guida museale con un Large Language Model. Il visitatore inserisce il codice scritto accanto a un'opera (o ne scansiona il QR), legge la scheda nella sua lingua, la ascolta con la sintesi vocale e fa domande sull'opera in chat.

Questo MVP copre il **lato visitatore**. Il lato curatore (schede generate con l'LLM e revisionate) non è ancora presente.

Stack: Flutter (app Android), Supabase (database), Groq (LLM `openai/gpt-oss-120b`).

## Cosa fa

- **Apertura dell'opera:** con il codice (es. `001`, ma anche `1` o ` 01 `) o con il QR.
- **Scheda nella lingua del visitatore:** italiano, inglese, francese, tedesco, spagnolo. All'avvio l'app usa la lingua del telefono (se non è tra queste, l'inglese) e si può cambiare dal pulsante della lingua in alto a destra nella home; la scelta resta salvata. Le schede sono scritte in italiano: la prima volta che serve un'altra lingua la traduce l'LLM, e la traduzione si salva su Supabase per i visitatori successivi.
- **Ascolta:** legge titolo e scheda con la voce del telefono, nella lingua scelta.
- **Chat:** l'LLM risponde sull'opera basandosi sulla scheda, nella lingua in cui è scritta la domanda. Se non sa qualcosa lo dice, e rifiuta le domande fuori tema. Ogni visitatore ha 20 domande per opera.
- **Domande salvate:** ogni domanda con la sua risposta finisce nella tabella `domande`, che servirà alla dashboard dei curatori.
- **Errori gestiti:** senza rete compare un messaggio con "Riprova"; se la traduzione non riesce la scheda resta in italiano con un avviso; se l'immagine non si carica compare un segnaposto.

## Struttura dell'archivio

```
guida_museale/
├── lib/                       codice dell'app
│   ├── main.dart              avvio: legge la configurazione e crea i servizi
│   ├── app.dart               app e servizi condivisi tra le schermate
│   ├── config.dart            lettura delle chiavi da config.json
│   ├── lingue.dart            lingue supportate e lingua iniziale
│   ├── l10n/testi.dart        testi dell'interfaccia nelle 5 lingue
│   ├── models/opera.dart      opera, scheda, pulizia del codice
│   ├── data/                  accesso a Supabase
│   ├── llm/                   client Groq e prompt (chat e traduzione)
│   ├── servizi/               caricamento della scheda e chat
│   ├── stato/                 lingua corrente
│   └── ui/                    schermate: home, scanner QR, scheda, chat
├── test/                      test automatici (flutter test)
├── supabase/
│   ├── schema.sql             crea tabelle e permessi
│   └── seed.sql               inserisce le 6 opere del museo demo
├── tool/genera_qr.dart        genera i QR delle opere in docs/qr/
├── docs/
│   ├── qr/                    QR delle opere demo (001–006)
│   ├── screenshot/            schermate dell'app
│   ├── design-mvp-visitatore.md   design del lato visitatore
│   └── superpowers/plans/     piano di implementazione
├── config.example.json        modello del file con le chiavi
└── android/, web/             progetto Flutter per le piattaforme
```

## Come avviarla

Servono Flutter 3.50 o successivo, un progetto Supabase e una chiave API di Groq. Per Android servono anche, da Android Studio (SDK Manager → SDK Tools), l'**NDK 28.2** (lo richiede il plugin Gradle di Flutter per compilare) e, per l'emulatore, l'**Android Emulator hypervisor driver**.

1. **Database.** Nell'SQL Editor di Supabase eseguite prima `supabase/schema.sql`, poi `supabase/seed.sql`.
2. **Chiavi.** Copiate `config.example.json` in `config.json` e inserite:
   - `SUPABASE_URL`: l'indirizzo del progetto Supabase;
   - `SUPABASE_ANON_KEY`: la chiave pubblica (*publishable*), da Project Settings → API. Non usate la chiave segreta;
   - `GROQ_API_KEY`: la chiave di Groq.

   `config.json` è escluso da git e non è incluso nell'archivio.
3. **Avvio.**
   ```
   flutter pub get
   flutter run --dart-define-from-file=config.json
   ```
   Se manca una chiave, l'app mostra quale invece di avviarsi.

   L'app funziona anche nel browser, utile per provarla senza Android (niente QR né voce garantiti):
   ```
   flutter run -d edge --dart-define-from-file=config.json
   ```

## Opere del museo demo

| Codice | Opera |
|---|---|
| 001 | Notte stellata – Vincent van Gogh |
| 002 | Gioconda – Leonardo da Vinci |
| 003 | Nascita di Venere – Sandro Botticelli |
| 004 | Ragazza con l'orecchino di perla – Johannes Vermeer |
| 005 | La grande onda di Kanagawa – Katsushika Hokusai |
| 006 | Impressione, levar del sole – Claude Monet |

Le immagini vengono da Wikimedia Commons (opere di pubblico dominio). I QR sono in `docs/qr/` e contengono solo il codice; per rigenerarli: `dart run tool/genera_qr.dart`.

## Test

```
flutter test
```

I test usano un database e un LLM finti, quindi non servono chiavi né rete.

## Limiti noti

- La chiave di Groq è dentro l'app: chi ha l'APK potrebbe estrarla. Per un prodotto vero le chiamate passerebbero da una funzione sul server (es. una Edge Function di Supabase).
- Il limite di 20 domande vale per ogni apertura della chat, non per visitatore: riaprendo la chat il conteggio riparte.
- NFC e targhette tattili non sono ancora implementati; sull'emulatore il QR non si può provare, il codice sì.
- Lato curatore e dashboard delle domande non sono ancora presenti.
