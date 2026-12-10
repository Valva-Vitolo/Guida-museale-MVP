import 'package:material_ui/material_ui.dart';

import '../l10n/testi.dart';
import '../lingue.dart';
import '../stato/lingua_controller.dart';

/// Pulsante "🌐 IT ▾" che apre la lista delle lingue disponibili.
class PulsanteLingua extends StatelessWidget {
  const PulsanteLingua({super.key, required this.lingua});

  final LinguaController lingua;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      key: const Key('pulsante-lingua'),
      onPressed: () => _mostraSelettore(context),
      child: Text('🌐 ${lingua.value.toUpperCase()} ▾'),
    );
  }

  Future<void> _mostraSelettore(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                t(lingua.value, Testo.scegliLingua),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final codice in lingueSupportate)
              ListTile(
                title: Text(nomiLingue[codice]!),
                trailing: codice == lingua.value ? const Icon(Icons.check) : null,
                onTap: () {
                  lingua.imposta(codice);
                  Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }
}
