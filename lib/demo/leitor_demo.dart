import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../services/leitor_de_foto.dart';
import '../services/services.dart';
import '../widgets/foto.dart';

/// Reads barcodes with a library served by the demo itself, instead of one from
/// another site. Browsers with their own reader do not need it.
void prepararLeitorDaDemo() {
  if (!kIsWeb) return;
  MobileScannerPlatform.instance.setBarcodeLibraryScriptUrl('leitor/leitor.js');
}

/// Offers the real camera, and labels to "scan" for those without one.
Future<String?> escolherCodigoDemo(BuildContext context) async {
  final escolha = await showDialog<String>(
    context: context,
    builder: (context) => _Exemplos(
      titulo: 'Escanear',
      explicacao: 'Aponte a câmera para um produto de verdade, ou escolha um '
          'exemplo:',
      exemplos: {
        '': (
          const Icon(Icons.photo_camera_outlined),
          'Usar a câmera',
          'A imagem não sai do seu aparelho'
        ),
        '7891000100103': (
          const Foto('lata', tamanho: 40),
          'Leite condensado 395 g',
          'Vem do catálogo, já com nome e foto'
        ),
        '200000001002': (
          const Foto('cafe', tamanho: 40),
          'Café torrado 500 g',
          'Já está no Mercado da Vila'
        ),
        '200000001007': (
          const Foto('leite', tamanho: 40),
          'Leite integral 1 L',
          'Dois lotes no Mercado da Vila'
        ),
        '200000009999': (
          const Icon(Icons.help_outline),
          'Código desconhecido',
          'Pede o nome do produto'
        ),
      },
    ),
  );
  if (escolha != '' || !context.mounted) return escolha;
  return Services.abrirScanner(context);
}

/// Text recognition runs on phones only, so the demo has examples of what it
/// reads.
Future<FotoLida?> escolherFotoDemo(BuildContext context) async {
  final escolha = await showDialog<String>(
    context: context,
    builder: (context) => const _Exemplos(
      titulo: 'Foto da embalagem',
      explicacao: 'No app para Android, a câmera lê o texto da embalagem sem '
          'enviar a foto. O navegador não tem esse recurso: escolha um '
          'exemplo do que seria lido.',
      exemplos: {
        'BAUDUCCO|Wafer|Chocolate|PESO LÍQUIDO 140 g': (
          Foto('biscoito', tamanho: 40),
          'Pacote de wafer',
          'BAUDUCCO · Wafer · Chocolate'
        ),
        'YOKI|Farofa|Pronta|TEMPERADA': (
          Foto('farinha', tamanho: 40),
          'Saco de farofa',
          'YOKI · Farofa · Pronta'
        ),
        'Coca-Cola|SEM AÇÚCAR|350 ml': (
          Foto('refrigerante', tamanho: 40),
          'Lata de refrigerante',
          'Coca-Cola · SEM AÇÚCAR · 350 ml'
        ),
      },
    ),
  );
  return escolha == null ? null : FotoLida(textos: escolha.split('|'));
}

class _Exemplos extends StatelessWidget {
  const _Exemplos({
    required this.titulo,
    required this.explicacao,
    required this.exemplos,
  });

  final String titulo;
  final String explicacao;

  /// What each choice returns, and how it is shown.
  final Map<String, (Widget, String, String)> exemplos;

  @override
  Widget build(BuildContext context) {
    return SimpleDialog(
      title: Text(titulo),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Text(explicacao),
        ),
        for (final MapEntry(key: valor, value: (imagem, nome, detalhe))
            in exemplos.entries)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            leading: SizedBox.square(
              dimension: 40,
              child: Center(child: imagem),
            ),
            title: Text(nome),
            subtitle: Text(detalhe),
            onTap: () => Navigator.pop(context, valor),
          ),
      ],
    );
  }
}
