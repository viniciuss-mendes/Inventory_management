import 'package:flutter/widgets.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// What could be read in the picture of a package.
class FotoLida {
  const FotoLida({this.codigo = '', this.textos = const []});

  /// Barcode in the picture, if any.
  final String codigo;
  final List<String> textos;
}

/// Takes a picture and reads it. Completes with null when the user gives up.
typedef LerFoto = Future<FotoLida?> Function(BuildContext context);

/// Takes the picture with the camera and reads it on the device: it is not
/// sent anywhere.
Future<FotoLida?> fotografarEmbalagem(BuildContext context) async {
  final foto = await ImagePicker().pickImage(
    source: ImageSource.camera,
    maxWidth: 1600,
    maxHeight: 1600,
  );
  if (foto == null) return null;
  return lerEmbalagem(foto.path);
}

Future<FotoLida> lerEmbalagem(String caminho) async {
  final leitor = MobileScannerController(autoStart: false);
  final reconhecedor = TextRecognizer();
  try {
    final (codigos, texto) = await (
      leitor.analyzeImage(caminho),
      reconhecedor.processImage(InputImage.fromFilePath(caminho)),
    ).wait;
    final linhas = [for (final bloco in texto.blocks) ...bloco.lines]
      // The name of the product is in the largest letters.
      ..sort((a, b) => b.boundingBox.height.compareTo(a.boundingBox.height));
    return FotoLida(
      codigo: codigos?.barcodes.firstOrNull?.rawValue ?? '',
      textos: [for (final linha in linhas) linha.text],
    );
  } finally {
    await leitor.dispose();
    await reconhecedor.close();
  }
}
