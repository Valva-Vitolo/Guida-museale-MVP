# MVP Guida Museale – lato visitatore (design)

Data: 10/12/2026. Consegna del compito: giovedì 17/12/2026.

## Perché

La traccia chiede un MVP che realizzi la soluzione presentata nel pitch. Il lato visitatore è la parte che mostra la proposta di valore del canvas ("ogni opera risponde alle domande dei visitatori, in ogni lingua"), quindi si fa per primo. Il lato curatore (scheda generata con l'LLM, revisione, pubblicazione) viene dopo, con un design a parte.

## Obiettivi

- Il visitatore apre la scheda di un'opera inserendo il codice o scansionando il QR.
- Legge la scheda nella sua lingua, la ascolta con la sintesi vocale e fa domande in chat.
- Tutto gira sull'emulatore Android per la demo e gli screenshot; QR su telefono vero.

## Fuori dallo scopo

- Lato curatore (fase successiva).
- Assistente del museo, dashboard delle domande (problema 3), NFC e targhette tattili: restano nelle slide.
- Account e login dei visitatori.
- Uso offline.

## Da evitare

- Una configurazione complicata: l'MVP deve partire con pochi passi descritti nel README.
- Chiavi API finite nel repository.

## Vincoli

- Flutter 3.50 con `material_ui`, Supabase come database, Groq come LLM (fissati dalla traccia).
- Lo zip di consegna deve contenere sorgente, script SQL per creare e popolare il database, screenshot e README. Le chiavi possono mancare.
- Nessun commit da parte di Claude: i commit li fa il gruppo.

## Approcci considerati

- **A. L'app chiama Groq direttamente (scelto).** La chiave sta in un file di configurazione escluso da git. È la strada più semplice: tutto in Dart, niente da pubblicare su Supabase. Il limite è che la chiave si può estrarre dall'APK, cosa accettabile per un MVP universitario.
- **B. Funzioni su Supabase che chiamano Groq.** Chiave al sicuro e logica in un punto solo, ma serve scrivere e pubblicare codice TypeScript. Scartato dal gruppo perché più complesso del necessario.

## Come funziona

### Schermate

1. **Home:** campo "Codice opera", pulsante Apri, pulsante Scansiona QR, pulsante lingua in alto a destra.
2. **Scheda:** immagine, titolo, autore e anno, testo della scheda, pulsante Ascolta, pulsante Fai una domanda.
3. **Chat:** conversazione con l'LLM sull'opera.

### Lingua

- All'avvio l'app usa la lingua del telefono. Lingue disponibili: italiano, inglese, francese, tedesco, spagnolo. Se il telefono è in un'altra lingua, l'app parte in inglese.
- Il pulsante lingua in home apre la lista; la scelta cambia testi dell'interfaccia, scheda e voce di Ascolta, e resta salvata sul telefono.
- In chat l'LLM risponde nella lingua della domanda, qualunque sia la lingua scelta.

### Dati (Supabase)

- `opere`: codice (univoco, es. "001"), titolo, autore, anno, URL dell'immagine, testo della scheda in italiano.
- `traduzioni_schede`: opera, lingua, titolo e testo tradotti (una riga per opera e lingua).
- `domande`: opera, domanda, risposta, data. Non serve al visitatore, ma raccoglie i dati che userà la dashboard dei curatori.

Le regole di accesso permettono all'app di leggere opere e traduzioni e di inserire traduzioni e domande, senza login.

Lo script SQL popola un "museo demo" con 5–6 opere famose di pubblico dominio, con immagini da Wikimedia Commons.

### LLM

- **Traduzione:** se il visitatore apre una scheda in una lingua diversa dall'italiano, l'app cerca la traduzione su Supabase. Se non c'è, la chiede a Groq, la salva e la mostra.
- **Chat:** il prompt di sistema contiene la scheda dell'opera e chiede all'LLM di rispondere solo su quell'opera, in breve, nella lingua della domanda, e di dire che non lo sa quando la scheda non basta. La cronologia della chat resta in memoria finché il visitatore è sulla schermata.
- **Limite morbido:** un numero massimo di domande per opera in una sessione (es. 20), come previsto nel canvas.

### Configurazione

URL e chiave pubblica di Supabase e chiave Groq stanno in `config.json`, escluso da git e passato all'app con `--dart-define-from-file`. Nel repository c'è `config.example.json` con i campi vuoti.

### Altro

- Sintesi vocale con il pacchetto `flutter_tts`, scansione QR con `mobile_scanner`.
- Le immagini dei QR delle opere demo si generano e si salvano nel progetto, per la demo e gli screenshot.

## Lasciato a chi sviluppa

Versioni dei pacchetti, modello Groq preciso, grafica e colori, struttura delle cartelle del codice.

## Prima di iniziare

Servono un progetto Supabase e una chiave API Groq, da creare a cura del gruppo.
