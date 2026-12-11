import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/testi.dart';
import '../models/opera.dart';
import 'curatore/area_curatore.dart';
import 'scanner_page.dart';
import 'scheda_page.dart';
import 'selettore_lingua.dart';

/// Home: il visitatore inserisce il codice dell'opera o scansiona il QR.
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.servizi});

  final Servizi servizi;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _codice = TextEditingController();
  bool _codiceMancante = false;

  String get _lingua => widget.servizi.lingua.value;

  @override
  void dispose() {
    _codice.dispose();
    super.dispose();
  }

  void _apri(String codice) {
    if (normalizzaCodice(codice).isEmpty) {
      setState(() => _codiceMancante = true);
      return;
    }
    setState(() => _codiceMancante = false);
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SchedaPage(servizi: widget.servizi, codice: codice),
      ),
    );
  }

  Future<void> _scansiona() async {
    final letto = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => ScannerPage(lingua: _lingua)),
    );
    if (letto != null && mounted) _apri(letto);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('area-curatore'),
          tooltip: 'Area curatore',
          icon: const Icon(Icons.admin_panel_settings_outlined),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => AreaCuratore(servizi: widget.servizi)),
          ),
        ),
        actions: [PulsanteLingua(lingua: widget.servizi.lingua)],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.museum_outlined, size: 72, color: tema.colorScheme.primary),
                  const SizedBox(height: 12),
                  Text(
                    t(_lingua, Testo.titoloApp),
                    textAlign: TextAlign.center,
                    style: tema.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _codice,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.go,
                    textAlign: TextAlign.center,
                    style: tema.textTheme.headlineSmall,
                    decoration: InputDecoration(
                      labelText: t(_lingua, Testo.codiceOpera),
                      hintText: '001',
                      errorText: _codiceMancante ? t(_lingua, Testo.inserisciCodice) : null,
                      errorMaxLines: 2,
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: _apri,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => _apri(_codice.text),
                    child: Text(t(_lingua, Testo.apri)),
                  ),
                  const SizedBox(height: 32),
                  OutlinedButton.icon(
                    onPressed: _scansiona,
                    icon: const Icon(Icons.qr_code_scanner),
                    label: Text(t(_lingua, Testo.scansionaQr)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
