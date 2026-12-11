import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/testi.dart';
import '../models/opera.dart';
import '../servizi/scheda_service.dart';
import 'chat_page.dart';

/// Scheda dell'opera nella lingua del visitatore, con Ascolta e Fai una domanda.
class SchedaPage extends StatefulWidget {
  const SchedaPage({super.key, required this.servizi, required this.codice});

  final Servizi servizi;
  final String codice;

  @override
  State<SchedaPage> createState() => _SchedaPageState();
}

class _SchedaPageState extends State<SchedaPage> {
  late Future<Scheda> _scheda;
  bool _inLettura = false;

  String get _lingua => widget.servizi.lingua.value;

  @override
  void initState() {
    super.initState();
    _carica();
  }

  @override
  void dispose() {
    if (_inLettura) widget.servizi.lettore.ferma();
    super.dispose();
  }

  void _carica() {
    _scheda = widget.servizi.schede.carica(widget.codice, _lingua);
  }

  Future<void> _ascoltaOFerma(Scheda scheda) async {
    final lettore = widget.servizi.lettore;
    if (_inLettura) {
      await lettore.ferma();
      return;
    }
    setState(() => _inLettura = true);
    try {
      await lettore.leggi('${scheda.titolo}. ${scheda.testo}', _lingua);
    } finally {
      if (mounted) setState(() => _inLettura = false);
    }
  }

  void _apriChat(Scheda scheda) {
    if (_inLettura) widget.servizi.lettore.ferma();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            ChatPage(servizi: widget.servizi, opera: scheda.opera, titolo: scheda.titolo),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Scheda>(
      future: _scheda,
      builder: (context, stato) {
        return Scaffold(
          // Il titolo sta nel corpo: nella barra i titoli lunghi verrebbero tagliati.
          appBar: AppBar(),
          body: switch (stato) {
            AsyncSnapshot(hasData: true) => _contenuto(context, stato.data!),
            AsyncSnapshot(hasError: true) => _errore(context, stato.error!),
            _ => const Center(child: CircularProgressIndicator()),
          },
        );
      },
    );
  }

  Widget _errore(BuildContext context, Object errore) {
    final nonTrovata = errore is OperaNonTrovataException;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(nonTrovata ? Icons.search_off : Icons.wifi_off, size: 56),
            const SizedBox(height: 16),
            Text(
              t(_lingua, nonTrovata ? Testo.operaNonTrovata : Testo.erroreRete),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (!nonTrovata) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => setState(_carica),
                child: Text(t(_lingua, Testo.riprova)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _contenuto(BuildContext context, Scheda scheda) {
    final tema = Theme.of(context);
    final opera = scheda.opera;
    final sottotitolo = [opera.autore, ?opera.anno].join(', ');
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        ImmagineOpera(url: opera.immagineUrl),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(scheda.titolo, style: tema.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                sottotitolo,
                style: tema.textTheme.titleMedium?.copyWith(
                  color: tema.colorScheme.onSurfaceVariant,
                ),
              ),
              if (scheda.traduzioneFallita) ...[
                const SizedBox(height: 12),
                Card(
                  color: tema.colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(t(_lingua, Testo.traduzioneNonDisponibile)),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _ascoltaOFerma(scheda),
                      icon: Icon(_inLettura ? Icons.stop : Icons.play_arrow),
                      label: _EtichettaSuUnaRiga(t(_lingua, _inLettura ? Testo.ferma : Testo.ascolta)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _apriChat(scheda),
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: _EtichettaSuUnaRiga(t(_lingua, Testo.faiUnaDomanda)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(scheda.testo, style: tema.textTheme.bodyLarge?.copyWith(height: 1.5)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Immagine dell'opera, o un segnaposto se manca o non si carica.
class ImmagineOpera extends StatelessWidget {
  const ImmagineOpera({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final segnaposto = Container(
      key: const Key('immagine-segnaposto'),
      height: 220,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.image_not_supported_outlined, size: 48)),
    );
    if (url == null) return segnaposto;
    return Container(
      color: Colors.black,
      height: 280,
      child: Image.network(
        url!,
        fit: BoxFit.contain,
        // Wikimedia rifiuta le richieste senza un User-Agent riconoscibile; nel browser
        // invece non si può impostare (lo manda il browser stesso).
        headers: kIsWeb ? null : const {'User-Agent': 'GuidaMusealeMVP/1.0 (progetto universitario)'},
        loadingBuilder: (context, child, progresso) => progresso == null
            ? child
            : const Center(child: CircularProgressIndicator()),
        errorBuilder: (context, error, stackTrace) => segnaposto,
      ),
    );
  }
}

/// Etichetta di pulsante che, se non ci sta, si rimpicciolisce invece di andare a capo
/// (in italiano, francese e spagnolo "Fai una domanda" e simili sono lunghi).
class _EtichettaSuUnaRiga extends StatelessWidget {
  const _EtichettaSuUnaRiga(this.testo);

  final String testo;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(testo, maxLines: 1));
}
