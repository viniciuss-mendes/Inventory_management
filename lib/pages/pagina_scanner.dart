import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../widgets/estados.dart';

/// Reads a barcode or QR code with the camera and pops with its value.
class PaginaScanner extends StatefulWidget {
  const PaginaScanner({super.key});

  @override
  State<PaginaScanner> createState() => _PaginaScannerState();
}

class _PaginaScannerState extends State<PaginaScanner> {
  bool _lido = false;

  void _aoDetectar(BarcodeCapture captura) {
    final codigo = captura.barcodes
        .map((b) => b.rawValue?.trim() ?? '')
        .where((c) => c.isNotEmpty)
        .firstOrNull;
    // The camera keeps reporting the same code until the screen closes.
    if (codigo == null || _lido || !mounted) return;
    _lido = true;
    Navigator.pop(context, codigo);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Escanear código')),
      body: Column(
        children: [
          Expanded(
            child: MobileScanner(
              onDetect: _aoDetectar,
              errorBuilder: (context, erro) {
                final negada =
                    erro.errorCode == MobileScannerErrorCode.permissionDenied;
                return EstadoVazio(
                  icone: Icons.no_photography_outlined,
                  titulo: negada
                      ? 'Câmera sem permissão'
                      : 'Não foi possível abrir a câmera',
                  mensagem: negada
                      ? 'Libere o acesso à câmera nas configurações do '
                          'aparelho para ler códigos.'
                      : 'Digite o código no cadastro ou na busca.',
                );
              },
            ),
          ),
          const SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text('Aponte para o código de barras ou QR code.'),
            ),
          ),
        ],
      ),
    );
  }
}
