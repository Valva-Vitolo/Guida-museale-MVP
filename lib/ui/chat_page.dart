import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../l10n/testi.dart';
import '../llm/llm_client.dart';
import '../models/opera.dart';
import '../servizi/chat_service.dart';

/// Chat con l'LLM su un'opera.
class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    required this.servizi,
    required this.opera,
    this.titolo,
    this.limite = 20,
  });

  final Servizi servizi;
  final Opera opera;

  /// Titolo da mostrare (quello tradotto); se manca, quello originale dell'opera.
  final String? titolo;
  final int limite;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late final ChatService _chat = ChatService(
    opera: widget.opera,
    llm: widget.servizi.llm,
    repo: widget.servizi.repo,
    limite: widget.limite,
  );
  final _campo = TextEditingController();
  final _scorrimento = ScrollController();
  bool _inAttesa = false;
  bool _errore = false;

  String get _lingua => widget.servizi.lingua.value;
  bool get _limiteRaggiunto => _chat.domandeRimaste <= 0;

  @override
  void dispose() {
    _campo.dispose();
    _scorrimento.dispose();
    super.dispose();
  }

  Future<void> _invia() async {
    final domanda = _campo.text.trim();
    if (domanda.isEmpty || _inAttesa || _limiteRaggiunto) return;

    setState(() {
      _inAttesa = true;
      _errore = false;
    });
    try {
      await _chat.chiedi(domanda);
      _campo.clear();
    } on LlmException {
      _errore = true;
    } on LimiteRaggiuntoException {
      // Il campo è già disabilitato: niente da fare.
    } finally {
      if (mounted) setState(() => _inAttesa = false);
      _scorriInFondo();
    }
  }

  void _scorriInFondo() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scorrimento.hasClients) {
        _scorrimento.animateTo(
          _scorrimento.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final messaggi = _chat.cronologia;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t(_lingua, Testo.chiediAllOpera)),
            Text(widget.titolo ?? widget.opera.titolo, style: tema.textTheme.bodySmall),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scorrimento,
                padding: const EdgeInsets.all(16),
                itemCount: messaggi.length + (_inAttesa ? 1 : 0),
                itemBuilder: (context, i) {
                  if (i == messaggi.length) return const _Fumetto.inAttesa();
                  final m = messaggi[i];
                  return _Fumetto(testo: m.contenuto, delVisitatore: m.ruolo == 'user');
                },
              ),
            ),
            if (_errore)
              Container(
                color: tema.colorScheme.errorContainer,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(t(_lingua, Testo.erroreRete))),
                    TextButton(onPressed: _invia, child: Text(t(_lingua, Testo.riprova))),
                  ],
                ),
              ),
            if (_limiteRaggiunto)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  t(_lingua, Testo.limiteRaggiunto),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: tema.colorScheme.error),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  t(_lingua, Testo.domandeRimaste).replaceAll('{n}', '${_chat.domandeRimaste}'),
                  style: tema.textTheme.bodySmall,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _campo,
                      enabled: !_limiteRaggiunto,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _invia(),
                      decoration: InputDecoration(
                        hintText: t(_lingua, Testo.scriviDomanda),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    key: const Key('invia'),
                    tooltip: t(_lingua, Testo.invia),
                    onPressed: _inAttesa || _limiteRaggiunto ? null : _invia,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Fumetto extends StatelessWidget {
  const _Fumetto({required this.testo, required this.delVisitatore}) : _inAttesa = false;

  const _Fumetto.inAttesa()
      : testo = '',
        delVisitatore = false,
        _inAttesa = true;

  final String testo;
  final bool delVisitatore;
  final bool _inAttesa;

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    return Align(
      alignment: delVisitatore ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.8),
        decoration: BoxDecoration(
          color: delVisitatore ? colori.primary : colori.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: _inAttesa
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(
                testo,
                style: TextStyle(color: delVisitatore ? colori.onPrimary : colori.onSurface),
              ),
      ),
    );
  }
}
