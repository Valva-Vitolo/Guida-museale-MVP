import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../l10n/testi.dart';

/// Inquadra il QR accanto all'opera e torna indietro con il testo letto (il codice).
class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key, required this.lingua});

  final String lingua;

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  bool _letto = false;

  void _rilevato(BarcodeCapture cattura) {
    if (_letto) return;
    for (final codice in cattura.barcodes) {
      final valore = codice.rawValue;
      if (valore != null && valore.trim().isNotEmpty) {
        _letto = true;
        Navigator.pop(context, valore);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t(widget.lingua, Testo.scansionaQr))),
      body: Stack(
        children: [
          MobileScanner(onDetect: _rilevato),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black54,
              padding: const EdgeInsets.all(16),
              child: Text(
                t(widget.lingua, Testo.inquadraQr),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
