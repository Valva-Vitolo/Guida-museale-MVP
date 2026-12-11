import 'package:material_ui/material_ui.dart';

import '../../data/accesso_curatore.dart';
import 'area_curatore.dart';

/// Login del curatore. Gli account si creano dalla dashboard di Supabase, non dall'app.
class AccessoPage extends StatefulWidget {
  const AccessoPage({super.key, required this.accesso});

  final AccessoCuratore accesso;

  @override
  State<AccessoPage> createState() => _AccessoPageState();
}

class _AccessoPageState extends State<AccessoPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _inAttesa = false;
  String? _errore;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _entra() async {
    if (_inAttesa) return;
    final email = _email.text.trim();
    if (email.isEmpty || _password.text.isEmpty) {
      setState(() => _errore = 'Inserisci email e password.');
      return;
    }
    setState(() {
      _inAttesa = true;
      _errore = null;
    });
    String? errore;
    try {
      // Se riesce, AreaCuratore passa da sola all'elenco delle opere.
      await widget.accesso.entra(email, _password.text);
    } on CredenzialiErrateException {
      errore = 'Email o password non corrette.';
    } catch (_) {
      errore = 'Accesso non riuscito. Controlla la connessione e riprova.';
    }
    if (mounted) {
      setState(() {
        _inAttesa = false;
        _errore = errore;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Area curatore')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ColonnaCuratore(
            larghezza: 420,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Accedi per creare e revisionare le schede delle opere.',
                    style: tema.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    key: const Key('campo-email'),
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.username],
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('campo-password'),
                    controller: _password,
                    obscureText: true,
                    textInputAction: TextInputAction.go,
                    autofillHints: const [AutofillHints.password],
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _entra(),
                  ),
                  if (_errore != null) ...[
                    const SizedBox(height: 16),
                    Text(_errore!, style: TextStyle(color: tema.colorScheme.error)),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _inAttesa ? null : _entra,
                    child: Text(_inAttesa ? 'Accesso in corso…' : 'Accedi'),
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
