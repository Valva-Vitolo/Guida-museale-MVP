import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../data/curatore_repository.dart';
import '../../llm/llm_client.dart';
import '../../models/curatore.dart';
import '../../models/opera.dart';
import '../../servizi/generatore_schede.dart';
import '../scheda_page.dart' show ImmagineOpera;
import 'area_curatore.dart';
import 'domande_page.dart';
import 'elenco_opere_page.dart' show EtichettaStato;

/// Cosa sta facendo il curatore: ogni azione richiede campi diversi.
enum _Azione { genera, salvaBozza, pubblica }

/// Crea o modifica un'opera: dati, scheda generata dagli appunti, revisione, pubblicazione.
class ModificaOperaPage extends StatefulWidget {
  const ModificaOperaPage({
    super.key,
    required this.servizi,
    this.opera,
    required this.codiceProposto,
  });

  final Servizi servizi;

  /// L'opera da modificare, o null per crearne una nuova.
  final Opera? opera;
  final String codiceProposto;

  @override
  State<ModificaOperaPage> createState() => _ModificaOperaPageState();
}

class _ModificaOperaPageState extends State<ModificaOperaPage> {
  final _form = GlobalKey<FormState>();

  /// L'opera come risulta nel database; null finché non è stata salvata.
  late Opera? _salvata = widget.opera;

  late final _codice = TextEditingController(text: widget.codiceProposto);
  late final _titolo = TextEditingController(text: widget.opera?.titolo);
  late final _autore = TextEditingController(text: widget.opera?.autore);
  late final _anno = TextEditingController(text: widget.opera?.anno);
  late final _immagine = TextEditingController(text: widget.opera?.immagineUrl);
  late final _testo = TextEditingController(text: widget.opera?.testo);
  final _appunti = TextEditingController();

  final _fuocoImmagine = FocusNode();
  late String? _anteprima = widget.opera?.immagineUrl;

  _Azione _azione = _Azione.salvaBozza;
  _Azione? _inCorso;
  String? _codiceEsistente;
  String? _erroreGenerazione;

  /// Appunti già usati per generare, o presenti all'ultimo salvataggio.
  String _appuntiUsati = '';

  /// I punti da verificare dell'ultima scheda generata; null se non ne è stata generata una.
  List<String>? _daVerificare;

  bool get _pubblicata => _salvata?.pubblicata ?? false;
  bool get _occupato => _inCorso != null;

  @override
  void initState() {
    super.initState();
    _fuocoImmagine.addListener(_aggiornaAnteprima);
  }

  @override
  void dispose() {
    for (final c in [_codice, _titolo, _autore, _anno, _immagine, _testo, _appunti]) {
      c.dispose();
    }
    _fuocoImmagine.dispose();
    super.dispose();
  }

  /// L'anteprima cambia quando si esce dal campo, non a ogni lettera scritta.
  void _aggiornaAnteprima() {
    if (_fuocoImmagine.hasFocus) return;
    final url = _immagine.text.trim();
    setState(() => _anteprima = _urlValido(url) ? url : null);
  }

  static bool _urlValido(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }

  static String? _oNull(TextEditingController c) {
    final testo = c.text.trim();
    return testo.isEmpty ? null : testo;
  }

  DatiOpera _dati({required bool pubblicata}) => DatiOpera(
        codice: normalizzaCodice(_codice.text),
        titolo: _titolo.text.trim(),
        autore: _autore.text.trim(),
        anno: _oNull(_anno),
        immagineUrl: _oNull(_immagine),
        testo: _testo.text.trim(),
        pubblicata: pubblicata,
      );

  bool get _modificato {
    if (_appunti.text.trim() != _appuntiUsati) return true;
    final dati = _dati(pubblicata: _pubblicata);
    final salvata = _salvata;
    if (salvata == null) {
      return [dati.titolo, dati.autore, dati.anno, dati.immagineUrl, dati.testo]
          .any((campo) => campo != null && campo.isNotEmpty);
    }
    return dati.titolo != salvata.titolo ||
        dati.autore != salvata.autore ||
        dati.anno != salvata.anno ||
        dati.immagineUrl != salvata.immagineUrl ||
        dati.testo != salvata.testo.trim();
  }

  /// Controlla i campi necessari per [azione] e porta in vista il primo sbagliato.
  bool _valida(_Azione azione) {
    _azione = azione;
    final sbagliati = _form.currentState!.validateGranularly();
    if (sbagliati.isEmpty) return true;
    Scrollable.ensureVisible(
      sbagliati.first.context,
      alignment: 0.2,
      duration: const Duration(milliseconds: 250),
    );
    return false;
  }

  Future<void> _genera() async {
    if (!_valida(_Azione.genera)) return;
    if (_testo.text.trim().isNotEmpty &&
        !await _conferma(
          titolo: 'Sostituire il testo della scheda?',
          testo: 'La nuova scheda prenderà il posto del testo attuale, comprese le tue correzioni.',
          conferma: 'Sostituisci',
        )) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _inCorso = _Azione.genera;
      _erroreGenerazione = null;
    });
    final appunti = _appunti.text.trim();
    try {
      final scheda = await widget.servizi.generatore.genera(
        titolo: _titolo.text.trim(),
        autore: _autore.text.trim(),
        anno: _oNull(_anno),
        appunti: appunti,
      );
      if (!mounted) return;
      _testo.text = scheda.testo;
      _daVerificare = scheda.daVerificare;
      _appuntiUsati = appunti;
    } on LlmException {
      _erroreGenerazione =
          'Generazione non riuscita. Controlla la connessione e riprova tra un minuto.';
    } finally {
      if (mounted) setState(() => _inCorso = null);
    }
  }

  Future<void> _salva({required bool pubblicata}) async {
    final azione = pubblicata ? _Azione.pubblica : _Azione.salvaBozza;
    if (!_valida(azione)) return;
    final eraPubblicata = _pubblicata;
    if (pubblicata && !eraPubblicata && !await _confermaPubblicazione()) return;
    if (!mounted) return;

    setState(() => _inCorso = azione);
    final dati = _dati(pubblicata: pubblicata);
    final appunti = _appunti.text.trim();
    var codiceDoppio = false;
    String messaggio;
    try {
      final id = _salvata?.id;
      final repo = widget.servizi.curatore;
      _salvata = id == null ? await repo.crea(dati) : await repo.aggiorna(id, dati);
      _appuntiUsati = appunti;
      messaggio = switch ((eraPubblicata, pubblicata)) {
        (false, true) =>
          'Scheda pubblicata: i visitatori possono aprirla con il codice ${dati.codice}.',
        (true, true) => 'Modifiche salvate e già visibili ai visitatori.',
        (true, false) => 'Scheda riportata in bozza: i visitatori non la vedono più.',
        (false, false) => 'Bozza salvata.',
      };
    } on CodiceEsistenteException {
      codiceDoppio = true;
      _codiceEsistente = dati.codice;
      messaggio = 'Il codice ${dati.codice} è già usato da un\'altra opera.';
    } catch (_) {
      messaggio = 'Salvataggio non riuscito. Controlla la connessione e riprova.';
    }
    if (!mounted) return;
    setState(() => _inCorso = null);
    if (codiceDoppio) _valida(azione); // segna il campo e lo porta in vista
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(messaggio)));
  }

  Future<bool> _confermaPubblicazione() {
    final punti = _daVerificare?.length ?? 0;
    final promemoria = switch (punti) {
      0 => '',
      1 => ' C\'è 1 punto da verificare segnalato dall\'LLM.',
      _ => ' Ci sono $punti punti da verificare segnalati dall\'LLM.',
    };
    return _conferma(
      titolo: 'Pubblicare la scheda?',
      testo: 'Sarà subito visibile ai visitatori: pubblicala solo se l\'hai riletta.$promemoria',
      conferma: 'Pubblica',
    );
  }

  Future<bool> _conferma({
    required String titolo,
    required String testo,
    required String conferma,
  }) async {
    final risposta = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(titolo),
        content: Text(testo),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annulla')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(conferma)),
        ],
      ),
    );
    return risposta ?? false;
  }

  Future<void> _indietro() async {
    if (_modificato &&
        !await _conferma(
          titolo: 'Uscire senza salvare?',
          testo: 'Le modifiche non salvate andranno perse. Gli appunti non vengono mai salvati.',
          conferma: 'Esci',
        )) {
      return;
    }
    if (mounted) Navigator.pop(context);
  }

  // ---- Controlli dei campi ----

  String? _controllaCodice(String? valore) {
    if (_azione == _Azione.genera) return null;
    final codice = normalizzaCodice(valore ?? '');
    if (codice.isEmpty) return 'Inserisci il codice';
    if (_salvata == null && codice == _codiceEsistente) return 'Codice già usato';
    return null;
  }

  String? _obbligatorio(String? valore, String messaggio) =>
      (valore ?? '').trim().isEmpty ? messaggio : null;

  String? _controllaImmagine(String? valore) {
    final url = (valore ?? '').trim();
    if (_azione == _Azione.genera || url.isEmpty || _urlValido(url)) return null;
    return 'Usa un indirizzo completo che inizia con https://';
  }

  String? _controllaAppunti(String? valore) {
    if (_azione != _Azione.genera) return null;
    final appunti = (valore ?? '').trim();
    if (appunti.isEmpty) return 'Incolla gli appunti: l\'LLM usa solo quelli';
    if (appunti.length > GeneratoreSchede.maxAppunti) {
      return 'Testo troppo lungo: tieni solo le parti utili per la scheda';
    }
    return null;
  }

  String? _controllaTesto(String? valore) => _azione == _Azione.pubblica
      ? _obbligatorio(valore, 'Per pubblicare serve il testo della scheda')
      : null;

  // ---- Schermata ----

  @override
  Widget build(BuildContext context) {
    final salvata = _salvata;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (uscito, _) {
        if (!uscito && !_occupato) _indietro();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(salvata?.titolo ?? 'Nuova opera'),
          actions: [
            if (salvata != null)
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: EtichettaStato(pubblicata: salvata.pubblicata),
              ),
          ],
        ),
        bottomNavigationBar: _barraAzioni(),
        body: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ColonnaCuratore(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (salvata != null) ...[
                    OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => DomandePage(servizi: widget.servizi, opera: salvata),
                        ),
                      ),
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: const Text('Domande dei visitatori'),
                    ),
                    const SizedBox(height: 24),
                  ],
                  const _TitoloSezione('1. Dati dell\'opera'),
                  ..._campiDati(),
                  const SizedBox(height: 32),
                  const _TitoloSezione('2. Genera la scheda dagli appunti'),
                  ..._campiGenerazione(context),
                  const SizedBox(height: 32),
                  const _TitoloSezione('3. Rivedi il testo'),
                  if (_daVerificare != null) ...[
                    _PuntiDaVerificare(_daVerificare!),
                    const SizedBox(height: 20),
                  ],
                  _campo(
                    _testo,
                    'Testo della scheda (in italiano)',
                    chiave: 'testo',
                    righe: 10,
                    controlla: _controllaTesto,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _campiDati() {
    return [
      _campo(
        _codice,
        'Codice',
        chiave: 'codice',
        // Il codice è stampato accanto all'opera e nel QR: dopo il salvataggio non si cambia.
        solaLettura: _salvata != null,
        aiuto: _salvata == null
            ? 'È il numero che il visitatore scrive nell\'app. Dopo il salvataggio non si cambia.'
            : null,
        soloCifre: true,
        controlla: _controllaCodice,
      ),
      const SizedBox(height: 16),
      _campo(
        _titolo,
        'Titolo',
        chiave: 'titolo',
        controlla: (v) => _obbligatorio(v, 'Inserisci il titolo'),
      ),
      const SizedBox(height: 16),
      _campo(
        _autore,
        'Autore',
        chiave: 'autore',
        aiuto: 'Se non è noto, scrivi ad esempio "Ignoto" o "Bottega veneta".',
        controlla: (v) => _obbligatorio(v, 'Inserisci l\'autore'),
      ),
      const SizedBox(height: 16),
      _campo(_anno, 'Anno o periodo (facoltativo)', chiave: 'anno'),
      const SizedBox(height: 16),
      _campo(
        _immagine,
        'Link dell\'immagine (facoltativo)',
        chiave: 'immagine',
        fuoco: _fuocoImmagine,
        tastiera: TextInputType.url,
        controlla: _controllaImmagine,
      ),
      if (_anteprima != null) ...[
        const SizedBox(height: 16),
        ImmagineOpera(url: _anteprima),
      ],
    ];
  }

  List<Widget> _campiGenerazione(BuildContext context) {
    final inCorso = _inCorso == _Azione.genera;
    return [
      _campo(
        _appunti,
        'Appunti sull\'opera',
        chiave: 'appunti',
        righe: 6,
        righeMassime: 12, // gli appunti incollati possono essere lunghi
        massimo: GeneratoreSchede.maxAppunti,
        aiuto: 'Incolla quello che hai: scheda di catalogo, inventario, note. L\'LLM usa solo '
            'queste informazioni. Gli appunti non vengono salvati.',
        controlla: _controllaAppunti,
      ),
      const SizedBox(height: 16),
      FilledButton.tonalIcon(
        onPressed: _occupato ? null : _genera,
        icon: inCorso
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.auto_awesome),
        label: Text(switch ((inCorso, _daVerificare)) {
          (true, _) => 'Generazione in corso…',
          (_, null) => 'Genera scheda',
          _ => 'Rigenera scheda',
        }),
      ),
      if (_erroreGenerazione != null) ...[
        const SizedBox(height: 12),
        Text(
          _erroreGenerazione!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ],
    ];
  }

  Widget _barraAzioni() {
    final salvaInCorso = _inCorso == _Azione.salvaBozza || _inCorso == _Azione.pubblica;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 4, child: salvaInCorso ? const LinearProgressIndicator() : null),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: _occupato ? null : () => _salva(pubblicata: false),
                  child: Text(_pubblicata ? 'Riporta in bozza' : 'Salva bozza'),
                ),
                FilledButton(
                  onPressed: _occupato ? null : () => _salva(pubblicata: true),
                  child: Text(_pubblicata ? 'Salva modifiche' : 'Pubblica'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _campo(
    TextEditingController controller,
    String etichetta, {
    required String chiave,
    String? aiuto,
    int righe = 1,
    int? righeMassime,
    int? massimo,
    bool solaLettura = false,
    bool soloCifre = false,
    TextInputType? tastiera,
    FocusNode? fuoco,
    String? Function(String?)? controlla,
  }) {
    return TextFormField(
      key: Key('campo-$chiave'),
      controller: controller,
      focusNode: fuoco,
      readOnly: solaLettura || _occupato,
      minLines: righe,
      maxLines: righe == 1 ? 1 : righeMassime,
      maxLength: massimo,
      // Un testo troppo lungo si segnala, non si taglia di nascosto mentre lo si incolla.
      maxLengthEnforcement: MaxLengthEnforcement.none,
      keyboardType: soloCifre ? TextInputType.number : tastiera,
      inputFormatters: [if (soloCifre) FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(
        labelText: etichetta,
        alignLabelWithHint: righe > 1,
        helperText: aiuto,
        helperMaxLines: 6,
        errorMaxLines: 3,
        border: const OutlineInputBorder(),
      ),
      validator: controlla,
    );
  }
}

class _TitoloSezione extends StatelessWidget {
  const _TitoloSezione(this.testo);

  final String testo;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Text(testo, style: Theme.of(context).textTheme.titleLarge),
      );
}

class _PuntiDaVerificare extends StatelessWidget {
  const _PuntiDaVerificare(this.punti);

  final List<String> punti;

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: colori.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: colori.onTertiaryContainer),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Da verificare', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              for (final punto in punti)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $punto'),
                ),
              if (punti.isNotEmpty) const SizedBox(height: 4),
              // L'elenco dell'LLM può essere incompleto: non deve sembrare un via libera.
              Text(
                punti.isEmpty
                    ? 'L\'LLM non ha segnalato dubbi, ma confronta comunque il testo con gli appunti.'
                    : 'L\'elenco può essere incompleto: confronta il testo con gli appunti.',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
