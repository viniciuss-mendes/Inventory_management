import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/movimentacao.dart';
import '../models/produto.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import 'foto.dart';

/// Section heading with an optional action on the right.
class TituloDeSecao extends StatelessWidget {
  const TituloDeSecao(this.texto, {super.key, this.acao, this.aoTocar});

  final String texto;
  final String? acao;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 4),
      child: ConstrainedBox(
        // As tall as the ones with an action, so columns line up.
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child:
                    Text(texto, style: Theme.of(context).textTheme.titleMedium),
              ),
            ),
            if (acao case final acao?)
              TextButton(onPressed: aoTocar, child: Text(acao)),
          ],
        ),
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
    final cor = situacao.cor(context.cores);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(situacao.icone, size: 14, color: cor),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              situacao.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Where an item is, its batch and when it expires.
String detalhesDoProduto(Produto produto) => [
      if (produto.setor.isNotEmpty) produto.setor,
      if (produto.lote != null) 'Lote ${produto.lote}',
      if (produto.validade != null) 'Val. ${formatarData(produto.validade!)}',
    ].join(' · ');

/// A quantity with its unit, the number standing out.
class QuantidadeDoProduto extends StatelessWidget {
  const QuantidadeDoProduto(this.produto, {super.key, this.tamanho = 22});

  final Produto produto;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: formatarNumero(produto.quantidade),
            style: TextStyle(
              fontFamily: fonteDeTitulo,
              fontSize: tamanho,
              fontWeight: FontWeight.w800,
            ),
          ),
          TextSpan(
            text: ' ${produto.unidade.sigla}',
            style: TextStyle(
              fontSize: 12 + tamanho * 0.06,
              color: context.cores.textoSuave,
            ),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// An item as it stands on the shelf: its picture, how much there is, and a
/// button to take one.
class CartaoDeProduto extends StatelessWidget {
  const CartaoDeProduto({
    super.key,
    required this.produto,
    required this.aoTocar,
    this.aoUsar,
    this.rotuloDeUso = '',
    this.selecionado = false,
  });

  final Produto produto;
  final VoidCallback aoTocar;

  /// Takes one unit. Null when there is nothing to take.
  final VoidCallback? aoUsar;
  final String rotuloDeUso;

  /// Whether its details are open next to the list.
  final bool selecionado;

  @override
  Widget build(BuildContext context) {
    final cores = context.cores;
    final situacao = produto.situacao(DateTime.now());
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(
          color: selecionado ? cores.destaque : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, limites) => Stack(
                    children: [
                      // Leaves room for the status in the corner.
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: Opacity(
                          opacity: produto.semEstoque ? 0.35 : 1,
                          child: Foto.de(
                            produto,
                            tamanho: math.max(
                              0,
                              limites.biggest.shortestSide -
                                  (situacao == SituacaoProduto.normal ? 6 : 20),
                            ),
                          ),
                        ),
                      ),
                      if (situacao != SituacaoProduto.normal)
                        Align(
                          alignment: Alignment.topLeft,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: cores.superficie,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: ChipDeSituacao(situacao),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                produto.nome,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                [
                  produto.setor,
                  if (produto.validade != null)
                    'val. ${formatarDiaEMes(produto.validade!)}',
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textoSuave.copyWith(fontSize: 12.5),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(child: QuantidadeDoProduto(produto, tamanho: 24)),
                  if (aoUsar case final aoUsar?)
                    IconButton.filledTonal(
                      tooltip: '$rotuloDeUso 1 de ${produto.nome}',
                      onPressed: aoUsar,
                      icon: const Icon(Icons.remove),
                    )
                  else
                    const SizedBox(height: 48),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An item in a list: picture, name, status and quantity.
class ItemDeProduto extends StatelessWidget {
  const ItemDeProduto({
    super.key,
    required this.produto,
    required this.aoTocar,
  });

  final Produto produto;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final situacao = produto.situacao(DateTime.now());
    return Card(
      child: InkWell(
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
          child: Row(
            children: [
              Foto.de(produto, tamanho: 60),
              const SizedBox(width: 14),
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
                    const SizedBox(height: 2),
                    Text(detalhesDoProduto(produto), style: context.textoSuave),
                    if (situacao != SituacaoProduto.normal) ...[
                      const SizedBox(height: 8),
                      ChipDeSituacao(situacao),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              QuantidadeDoProduto(produto),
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
    final cores = context.cores;
    final m = movimentacao;
    final (icone, cor) = switch (m.tipo) {
      TipoMovimentacao.entrada => (Icons.south_west, cores.positivo),
      TipoMovimentacao.saida => (Icons.north_east, cores.alerta),
      TipoMovimentacao.ajuste => (Icons.fact_check_outlined, cores.textoSuave),
    };
    final sinal = m.quantidade > 0 ? '+' : '';
    final hora = formatarHora(m.data);
    final quando =
        mostrarDia ? '${formatarDia(m.data, DateTime.now())}, $hora' : hora;

    // Not a ListTile: its fixed height cuts the numbers off with large text.
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: cor.withValues(alpha: 0.13),
              child: Icon(
                icone,
                color: cor,
                size: 20,
                semanticLabel: m.tipo.label,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mostrarProduto ? m.produtoNome : m.motivo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    [
                      if (mostrarProduto) m.motivo else m.tipo.label,
                      m.usuarioNome,
                      quando,
                    ].where((t) => t.isNotEmpty).join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textoSuave,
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
                    fontFeatures: numerosAlinhados,
                  ),
                ),
                Text(
                  'saldo ${formatarNumero(m.saldo)}',
                  style: context.textoSuave.copyWith(fontSize: 12),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
