import 'package:material_ui/material_ui.dart';

import '../models/movimentacao.dart';
import '../models/produto.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';

/// Section heading with an optional action on the right.
class TituloDeSecao extends StatelessWidget {
  const TituloDeSecao(this.texto, {super.key, this.acao, this.aoTocar});

  final String texto;
  final String? acao;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(texto, style: Theme.of(context).textTheme.titleMedium),
          ),
          if (acao case final acao?)
            TextButton(onPressed: aoTocar, child: Text(acao)),
        ],
      ),
    );
  }
}

/// Pill with the icon and name of a product status.
class ChipDeSituacao extends StatelessWidget {
  const ChipDeSituacao(this.situacao, {super.key});

  final SituacaoProduto situacao;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: situacao.cor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(situacao.icone, size: 14, color: situacao.cor),
          const SizedBox(width: 4),
          Text(
            situacao.label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

/// A product in a list: name, sector, status and quantity.
class ItemDeProduto extends StatelessWidget {
  const ItemDeProduto({
    super.key,
    required this.produto,
    required this.aoTocar,
    this.selecionado = false,
  });

  final Produto produto;

  /// Whether its details are open next to the list.
  final bool selecionado;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final situacao = produto.situacao(DateTime.now());
    final detalhes = [
      produto.setor,
      if (produto.lote != null) 'Lote ${produto.lote}',
      if (produto.validade != null) 'Val. ${formatarData(produto.validade!)}',
    ].join(' · ');

    return Card(
      shape: selecionado
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.destaque, width: 2),
            )
          : null,
      child: InkWell(
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      produto.nome,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detalhes,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textoSuave,
                      ),
                    ),
                    if (situacao != SituacaoProduto.normal) ...[
                      const SizedBox(height: 8),
                      ChipDeSituacao(situacao),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatarNumero(produto.quantidade),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Text(
                    'un.',
                    style: TextStyle(fontSize: 12, color: AppColors.textoSuave),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An entry of the stock history.
class ItemDeMovimentacao extends StatelessWidget {
  const ItemDeMovimentacao({
    super.key,
    required this.movimentacao,
    this.mostrarProduto = true,
    this.mostrarDia = false,
  });

  final Movimentacao movimentacao;
  final bool mostrarProduto;
  final bool mostrarDia;

  @override
  Widget build(BuildContext context) {
    final m = movimentacao;
    final (icone, cor) = switch (m.tipo) {
      TipoMovimentacao.entrada => (Icons.south_west, AppColors.positivo),
      TipoMovimentacao.saida => (Icons.north_east, AppColors.critico),
      TipoMovimentacao.ajuste => (
          Icons.fact_check_outlined,
          AppColors.destaque,
        ),
    };
    final sinal = m.quantidade > 0 ? '+' : '';
    final hora = formatarHora(m.data);
    final quando =
        mostrarDia ? '${formatarDia(m.data, DateTime.now())}, $hora' : hora;

    // Not a ListTile: its fixed height cuts the numbers off with large text.
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: cor.withValues(alpha: 0.14),
              child: Icon(
                icone,
                color: cor,
                size: 20,
                semanticLabel: m.tipo.label,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mostrarProduto ? m.produtoNome : m.motivo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  Text(
                    [
                      if (mostrarProduto) m.motivo else m.tipo.label,
                      m.usuarioNome,
                      quando,
                    ].where((t) => t.isNotEmpty).join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textoSuave,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$sinal${formatarNumero(m.quantidade)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'saldo ${formatarNumero(m.saldo)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textoSuave,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
