import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme/app_theme.dart';
import '../utils/codigo_de_barras.dart';
import '../widgets/estados.dart';

/// Reads a barcode or QR code with the camera and pops with its value. The
/// number can also be typed, for damaged labels.
class PaginaScanner extends StatefulWidget {
  const PaginaScanner({super.key});

  @override
  State<PaginaScanner> createState() => _PaginaScannerState();
}

class _PaginaScannerState extends State<PaginaScanner> {
  final _camera = MobileScannerController();
  bool _lido = false;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _aoDetectar(BarcodeCapture captura) {
    final codigo = captura.barcodes
        .map((b) => b.rawValue?.trim() ?? '')
        .where((c) => c.isNotEmpty)
        .firstOrNull;
    if (codigo != null) _terminar(codigo);
  }

  void _terminar(String codigo) {
    // The camera keeps reporting the same code until the screen closes.
    if (_lido || !mounted) return;
    _lido = true;
    HapticFeedback.mediumImpact();
    Navigator.pop(context, codigo);
  }

  Future<void> _digitar() async {
    final codigo = await showDialog<String>(
      context: context,
      builder: (_) => const _DigitarCodigo(),
    );
    if (codigo != null) _terminar(codigo);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Escanear código'),
        actions: [
          ValueListenableBuilder(
            valueListenable: _camera,
            builder: (context, estado, _) {
              if (estado.torchState == TorchState.unavailable) {
                return const SizedBox.shrink();
              }
              final acesa = estado.torchState == TorchState.on;
              return IconButton(
                tooltip: acesa ? 'Apagar a luz' : 'Acender a luz',
                onPressed: _camera.toggleTorch,
                icon: Icon(acesa ? Icons.flash_on : Icons.flash_off),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: MobileScanner(
              controller: _camera,
              onDetect: _aoDetectar,
              overlayBuilder: (context, limites) => const _Mira(),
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
                          'aparelho, ou digite o número.'
                      : 'Digite o número que fica embaixo das barras.',
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                spacing: 8,
                children: [
                  const Text('Aponte para o código de barras ou QR code.'),
                  OutlinedButton.icon(
                    onPressed: _digitar,
                    icon: const Icon(Icons.keyboard_outlined),
                    label: const Text('Digitar o número'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Shows where to point. The whole picture is read, not only this part.
class _Mira extends StatelessWidget {
  const _Mira();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FractionallySizedBox(
        widthFactor: 0.78,
        child: AspectRatio(
          aspectRatio: 1.7,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: Cores.etiqueta, width: 3),
              borderRadius: BorderRadius.circular(24),
            ),
          ),
        ),
      ),
    );
  }
}

class _DigitarCodigo extends StatefulWidget {
  const _DigitarCodigo();

  @override
  State<_DigitarCodigo> createState() => _DigitarCodigoState();
}

class _DigitarCodigoState extends State<_DigitarCodigo> {
  final _codigo = TextEditingController();
  String? _erro;

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  void _confirmar() {
    final gtin = gtinDe(_codigo.text);
    if (gtin.isEmpty) {
      setState(() => _erro = 'Confira os números');
    } else {
      Navigator.pop(context, gtin);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Número do código'),
      content: TextField(
        key: const Key('campo-numero'),
        controller: _codigo,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(14),
        ],
        onSubmitted: (_) => _confirmar(),
        decoration: InputDecoration(
          hintText: '7891000100103',
          errorText: _erro,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        TextButton(onPressed: _confirmar, child: const Text('Procurar')),
      ],
    );
  }
}
