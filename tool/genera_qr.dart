// Genera un'immagine QR per ogni opera del museo demo, in docs/qr/<codice>.png.
// Il QR contiene solo il codice dell'opera (es. "001"), lo stesso che il visitatore
// può scrivere a mano nella home dell'app.
//
// Uso: dart run tool/genera_qr.dart

import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:qr/qr.dart';

const codici = ['001', '002', '003', '004', '005', '006'];
const pixelPerModulo = 16;
const bordoModuli = 4; // margine bianco richiesto dallo standard QR

void main() {
  final cartella = Directory('docs/qr')..createSync(recursive: true);

  for (final codice in codici) {
    final qr = QrImage(QrCode(payload: QrPayload.fromString(codice)));
    final lato = (qr.moduleCount + 2 * bordoModuli) * pixelPerModulo;
    final immagine = img.Image(width: lato, height: lato, numChannels: 1);
    img.fill(immagine, color: img.ColorUint8.rgb(255, 255, 255));

    for (var y = 0; y < qr.moduleCount; y++) {
      for (var x = 0; x < qr.moduleCount; x++) {
        if (!qr.isDark(y, x)) continue;
        img.fillRect(
          immagine,
          x1: (x + bordoModuli) * pixelPerModulo,
          y1: (y + bordoModuli) * pixelPerModulo,
          x2: (x + bordoModuli + 1) * pixelPerModulo - 1,
          y2: (y + bordoModuli + 1) * pixelPerModulo - 1,
          color: img.ColorUint8.rgb(0, 0, 0),
        );
      }
    }

    final file = File('${cartella.path}/$codice.png')..writeAsBytesSync(img.encodePng(immagine));
    stdout.writeln('Creato ${file.path} ($lato×$lato px)');
  }
}
