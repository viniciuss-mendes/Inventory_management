import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/movimentacao.dart';
import '../models/produto.dart';
import '../models/user_role.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/indicador.dart';
import '../widgets/itens.dart';
import '../widgets/layout.dart';
import 'aba_produtos.dart';

/// Overview: key numbers, shortcuts and the latest stock changes.
class AbaInicio extends StatefulWidget {
  const AbaInicio({
    super.key,
    required this.usuario,
    required this.produtos,
    required this.aoVerProdutos,
    required this.aoAbrir,
    required this.aoVerPlanejamento,
    required this.aoVerHistorico,
    required this.aoVerEquipe,
    required this.aoCriar,
    required this.aoEscanear,
    required this.aoExportar,
  });

  final AppUser usuario;
  final List<Produto> produtos;
  final ValueChanged<FiltroProduto> aoVerProdutos;
  final ValueChanged<Produto> aoAbrir;

  /// Null when the navigation already shows the way there.
  final VoidCallback? aoVerPlanejamento;
  final VoidCallback aoVerHistorico;
  final VoidCallback aoVerEquipe;
  final VoidCallback aoCriar;
  final VoidCallback aoEscanear;
  final VoidCallback aoExportar;

  @override
  State<AbaInicio> createState() => _AbaInicioState();
}

class _AbaInicioState extends State<AbaInicio> {
  late final Stream<List<Movimentacao>> _recentes;
  Stream<List<AppUser>>? _equipe;

  @override
  void initState() {
    super.initState();
    final services = Services.read(context);
    _recentes = services.products.watchMovements(limit: 5);
    if (widget.usuario.role.canManageUsers) {
      _equipe = services.users.watchAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now();
    final produtos = widget.produtos;
    final unidades = produtos.fold(0, (soma, p) => soma + p.quantidade);
    final valor = produtos.fold(0.0, (soma, p) => soma + p.valorTotal);
    int contar(FiltroProduto f) =>
        produtos.where((p) => f.aceita(p, agora)).length;
    final baixo = contar(FiltroProduto.baixo);
    final vencendo = contar(FiltroProduto.vencendo);
    final vencidos = contar(FiltroProduto.vencidos);

    return Scaffold(
      appBar: AppBar(
        title: Text('Olá, ${widget.usuario.name.split(' ').first}'),
      ),
      body: ListaCentralizada(
        larguraMaxima: 1120,
        children: [
          if (_equipe case final equipe?)
            StreamBuilder<List<AppUser>>(
              stream: equipe,
              builder: (context, snapshot) {
                final pendentes = (snapshot.data ?? const <AppUser>[])
                    .where((u) => u.role == UserRole.pending)
                    .length;
                if (pendentes == 0) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.person_add_alt,
                        color: AppColors.destaque,
                      ),
                      title: Text(
                        pendentes == 1
                            ? '1 pessoa aguarda aprovação'
                            : '$pendentes pessoas aguardam aprovação',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: widget.aoVerEquipe,
                    ),
                  ),
                );
              },
            ),
          GradeDeIndicadores([
            Indicador(
              icone: Icons.inventory_2_outlined,
              rotulo: 'Produtos',
              valor: formatarNumero(produtos.length),
              detalhe: '${formatarNumero(unidades)} unidades',
              aoTocar: () => widget.aoVerProdutos(FiltroProduto.todos),
            ),
            Indicador(
              icone: Icons.payments_outlined,
              rotulo: 'Valor em estoque',
              valor: formatarMoeda(valor),
              detalhe: 'pelo custo unitário',
            ),
            Indicador(
              icone: Icons.trending_down,
              cor: baixo > 0 ? AppColors.alerta : null,
              rotulo: 'Estoque baixo',
              valor: formatarNumero(baixo),
              detalhe: 'para repor',
              aoTocar: () => widget.aoVerProdutos(FiltroProduto.baixo),
            ),
            Indicador(
              icone: vencidos > 0 ? Icons.event_busy : Icons.schedule,
              cor: vencidos > 0
                  ? AppColors.critico
                  : vencendo > 0
                      ? AppColors.alerta
                      : null,
              rotulo: vencidos > 0 ? 'Vencidos' : 'Vencem em breve',
              valor: formatarNumero(vencidos > 0 ? vencidos : vencendo),
              detalhe: vencidos > 0
                  ? '+ $vencendo a vencer em ${Produto.diasDeAviso} dias'
                  : 'nos próximos ${Produto.diasDeAviso} dias',
              aoTocar: () => widget.aoVerProdutos(
                vencidos > 0 ? FiltroProduto.vencidos : FiltroProduto.vencendo,
              ),
            ),
          ]),
          if (widget.aoVerPlanejamento case final aoVerPlanejamento?) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.insights, color: AppColors.destaque),
                title: const Text('Planejamento'),
                subtitle: const Text(
                  'O que vai faltar, quanto comprar e o que está parado',
                  style: TextStyle(color: AppColors.textoSuave),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: aoVerPlanejamento,
              ),
            ),
          ],
          LayoutBuilder(
            builder: (context, limites) {
              if (limites.maxWidth < 760) {
                return _coluna([..._atalhos(), ..._ultimas()]);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 24,
                children: [
                  Expanded(
                    child: _coluna([..._atalhos(), ..._urgentes(agora)]),
                  ),
                  Expanded(child: _coluna(_ultimas())),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  static Widget _coluna(List<Widget> children) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );

  List<Widget> _atalhos() => [
        const TituloDeSecao('Ações rápidas'),
        Row(
          children: [
            _Atalho(Icons.add_box_outlined, 'Novo produto', widget.aoCriar),
            const SizedBox(width: 12),
            _Atalho(Icons.qr_code_scanner, 'Escanear', widget.aoEscanear),
            const SizedBox(width: 12),
            _Atalho(Icons.ios_share, 'Exportar', widget.aoExportar),
          ],
        ),
      ];

  /// Only on wide screens, where there is room for more than the numbers.
  List<Widget> _urgentes(DateTime agora) {
    final urgentes = widget.produtos
        .where((p) => p.situacao(agora) != SituacaoProduto.normal)
        .toList()
      ..sort(
        (a, b) => a.situacao(agora).index.compareTo(b.situacao(agora).index),
      );
    if (urgentes.isEmpty) return const [];
    return [
      const TituloDeSecao('Precisam de atenção'),
      for (final p in urgentes.take(4))
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ItemDeProduto(produto: p, aoTocar: () => widget.aoAbrir(p)),
        ),
    ];
  }

  List<Widget> _ultimas() => [
        TituloDeSecao(
          'Últimas movimentações',
          acao: 'Ver todas',
          aoTocar: widget.aoVerHistorico,
        ),
        StreamBuilder<List<Movimentacao>>(
          stream: _recentes,
          builder: (context, snapshot) {
            final itens = snapshot.data ?? const <Movimentacao>[];
            if (itens.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  snapshot.hasError
                      ? 'Não foi possível carregar o histórico.'
                      : 'As entradas e saídas aparecem aqui.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textoSuave),
                ),
              );
            }
            return Card(
              child: Column(
                children: [
                  for (final m in itens)
                    ItemDeMovimentacao(movimentacao: m, mostrarDia: true),
                ],
              ),
            );
          },
        ),
      ];
}

class _Atalho extends StatelessWidget {
  const _Atalho(this.icone, this.rotulo, this.aoTocar);

  final IconData icone;
  final String rotulo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        color: AppColors.superficieAlta,
        child: InkWell(
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
            child: Column(
              children: [
                Icon(icone, color: AppColors.destaque),
                const SizedBox(height: 8),
                Text(
                  rotulo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
