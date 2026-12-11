import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/curatore.dart';
import '../../models/opera.dart';
import 'area_curatore.dart';
import 'modifica_opera_page.dart';

/// Tutte le opere del museo, con lo stato della scheda.
class ElencoOperePage extends StatefulWidget {
  const ElencoOperePage({super.key, required this.servizi});

  final Servizi servizi;

  @override
  State<ElencoOperePage> createState() => _ElencoOperePageState();
}

class _ElencoOperePageState extends State<ElencoOperePage> {
  late Future<List<Opera>> _opere = widget.servizi.curatore.elenco();

  void _ricarica() {
    setState(() {
      _opere = widget.servizi.curatore.elenco();
    });
  }

  Future<void> _apri({Opera? opera, required String codiceProposto}) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ModificaOperaPage(
          servizi: widget.servizi,
          opera: opera,
          codiceProposto: codiceProposto,
        ),
      ),
    );
    if (mounted) _ricarica();
  }

  Future<void> _esci() async {
    try {
      await widget.servizi.accesso.esci();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Uscita non riuscita. Riprova.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Opera>>(
      future: _opere,
      builder: (context, stato) {
        // Durante un ricaricamento resta visibile l'elenco precedente, ma senza "Nuova
        // opera": il codice da proporre si calcola sull'elenco aggiornato.
        final opere = stato.data;
        final aggiornato = stato.connectionState == ConnectionState.done && opere != null;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Opere del museo'),
            actions: [
              IconButton(tooltip: 'Esci', icon: const Icon(Icons.logout), onPressed: _esci),
            ],
          ),
          floatingActionButton: aggiornato
              ? FloatingActionButton.extended(
                  onPressed: () => _apri(codiceProposto: primoCodiceLibero(opere)),
                  icon: const Icon(Icons.add),
                  label: const Text('Nuova opera'),
                )
              : null,
          body: switch (stato) {
            AsyncSnapshot(hasError: true) => MessaggioCentrale.erroreRete(riprova: _ricarica),
            AsyncSnapshot(data: final opere?) when opere.isEmpty => const MessaggioCentrale(
                icona: Icons.museum_outlined,
                testo: 'Non c\'è ancora nessuna opera.',
              ),
            AsyncSnapshot(data: final opere?) => _elenco(opere),
            _ => const Center(child: CircularProgressIndicator()),
          },
        );
      },
    );
  }

  Widget _elenco(List<Opera> opere) {
    return ColonnaCuratore(
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 96), // spazio per "Nuova opera"
        itemCount: opere.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) {
          final opera = opere[i];
          return ListTile(
            leading: Text(opera.codice, style: Theme.of(context).textTheme.titleMedium),
            title: Text(opera.titolo),
            subtitle: Text([opera.autore, ?opera.anno].join(', ')),
            trailing: EtichettaStato(pubblicata: opera.pubblicata),
            onTap: () => _apri(opera: opera, codiceProposto: opera.codice),
          );
        },
      ),
    );
  }
}

/// "Pubblicata" o "Bozza", su sfondo colorato.
class EtichettaStato extends StatelessWidget {
  const EtichettaStato({super.key, required this.pubblicata});

  final bool pubblicata;

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: pubblicata ? colori.primaryContainer : colori.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          pubblicata ? 'Pubblicata' : 'Bozza',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: pubblicata ? colori.onPrimaryContainer : colori.onSurfaceVariant,
              ),
        ),
      ),
    );
  }
}
