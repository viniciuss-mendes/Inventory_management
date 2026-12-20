import 'package:material_ui/material_ui.dart';

/// Stands in for the camera: the visitor picks which label to "scan".
Future<String?> escolherCodigoDemo(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Simular leitura'),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Text('No celular, a câmera lê o código. Aqui, escolha um:'),
        ),
        for (final (icone, titulo, detalhe, codigo) in const [
          (
            Icons.qr_code_2,
            'Café torrado 500 g',
            'Abre o produto',
            '200000001002',
          ),
          (
            Icons.layers_outlined,
            'Leite integral 1 L',
            'Dois lotes com o mesmo código',
            '200000001007',
          ),
          (
            Icons.fiber_new_outlined,
            'Código desconhecido',
            'Começa um cadastro',
            '200000009999',
          ),
        ])
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            leading: Icon(icone),
            title: Text(titulo),
            subtitle: Text(detalhe),
            onTap: () => Navigator.pop(context, codigo),
          ),
      ],
    ),
  );
}
