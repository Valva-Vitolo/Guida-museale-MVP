import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import '../../models/curatore.dart';
import '../../models/opera.dart';
import 'area_curatore.dart';

/// Le domande dei visitatori su un'opera, con le risposte dell'LLM. Sola lettura.
class DomandePage extends StatefulWidget {
  const DomandePage({super.key, required this.servizi, required this.opera});

  final Servizi servizi;
  final Opera opera;

  @override
  State<DomandePage> createState() => _DomandePageState();
}

class _DomandePageState extends State<DomandePage> {
  late Future<List<DomandaVisitatore>> _domande =
      widget.servizi.curatore.domande(widget.opera.id);

  void _ricarica() {
    setState(() {
      _domande = widget.servizi.curatore.domande(widget.opera.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Domande: ${widget.opera.titolo}')),
      body: FutureBuilder<List<DomandaVisitatore>>(
        future: _domande,
        builder: (context, stato) {
          if (stato.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (stato.hasError) return MessaggioCentrale.erroreRete(riprova: _ricarica);
          final domande = stato.data!;
          if (domande.isEmpty) {
            return const MessaggioCentrale(
              icona: Icons.chat_bubble_outline,
              testo: 'Nessun visitatore ha ancora fatto domande su quest\'opera.',
            );
          }
          return ColonnaCuratore(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: domande.length,
              itemBuilder: (context, i) => _Domanda(domande[i]),
            ),
          );
        },
      ),
    );
  }
}

class _Domanda extends StatelessWidget {
  const _Domanda(this.domanda);

  final DomandaVisitatore domanda;

  @override
  Widget build(BuildContext context) {
    final testi = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_dataEOra(domanda.creataIl.toLocal()), style: testi.labelSmall),
            const SizedBox(height: 4),
            Text(domanda.domanda, style: testi.titleMedium),
            const SizedBox(height: 8),
            Text(domanda.risposta),
          ],
        ),
      ),
    );
  }
}

/// Es. "11/12/2026 09:05".
String _dataEOra(DateTime d) {
  String due(int n) => n.toString().padLeft(2, '0');
  return '${due(d.day)}/${due(d.month)}/${d.year} ${due(d.hour)}:${due(d.minute)}';
}
