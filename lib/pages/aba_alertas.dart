import 'package:material_ui/material_ui.dart';

import '../models/produto.dart';
import '../theme/app_theme.dart';
import '../widgets/estados.dart';
import '../widgets/itens.dart';
import '../widgets/layout.dart';

/// Everything that needs attention, most urgent first.
class AbaAlertas extends StatelessWidget {
  const AbaAlertas({super.key, required this.produtos, required this.aoAbrir});

  final List<Produto> produtos;
  final ValueChanged<Produto> aoAbrir;

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now();
    final grupos = {
      for (final s in SituacaoProduto.values)
        if (s != SituacaoProduto.normal)
          s: produtos.where((p) => p.situacao(agora) == s).toList(),
    }..removeWhere((_, itens) => itens.isEmpty);

    return Scaffold(
      appBar: AppBar(title: const Text('Alertas')),
      body: grupos.isEmpty
          ? const EstadoVazio(
              icone: Icons.check_circle_outline,
              titulo: 'Tudo em dia',
              mensagem: 'Produtos vencidos, perto de vencer ou abaixo do '
                  'estoque mínimo aparecem aqui.',
            )
          : ListaCentralizada(
              topo: 0,
              children: [
                for (final MapEntry(key: situacao, value: itens)
                    in grupos.entries) ...[
                  TituloDeSecao('${situacao.label} (${itens.length})'),
                  for (final p in itens)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ItemDeProduto(
                        produto: p,
                        aoTocar: () => aoAbrir(p),
                      ),
                    ),
                ],
              ],
            ),
    );
  }
}
