import 'package:material_ui/material_ui.dart';

import '../../app.dart';
import 'accesso_page.dart';
import 'elenco_opere_page.dart';

/// Ingresso dell'area curatore: il login, oppure l'elenco delle opere se è già collegato.
/// L'area è solo in italiano: la usa il personale del museo.
class AreaCuratore extends StatelessWidget {
  const AreaCuratore({super.key, required this.servizi});

  final Servizi servizi;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: servizi.accesso.collegato,
      builder: (context, collegato, _) =>
          collegato ? ElencoOperePage(servizi: servizi) : AccessoPage(accesso: servizi.accesso),
    );
  }
}

/// Contenuto centrato e non troppo largo: il curatore lavora spesso dal browser del PC.
class ColonnaCuratore extends StatelessWidget {
  const ColonnaCuratore({super.key, this.larghezza = 720, required this.child});

  final double larghezza;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: larghezza),
          child: child,
        ),
      );
}

/// Messaggio al centro della schermata, con Riprova se [riprova] è indicato.
class MessaggioCentrale extends StatelessWidget {
  const MessaggioCentrale({super.key, required this.icona, required this.testo, this.riprova});

  const MessaggioCentrale.erroreRete({super.key, required this.riprova})
      : icona = Icons.wifi_off,
        testo = 'Dati non caricati. Controlla la connessione e riprova.';

  final IconData icona;
  final String testo;
  final VoidCallback? riprova;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icona, size: 56),
            const SizedBox(height: 16),
            Text(
              testo,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (riprova != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: riprova, child: const Text('Riprova')),
            ],
          ],
        ),
      ),
    );
  }
}
