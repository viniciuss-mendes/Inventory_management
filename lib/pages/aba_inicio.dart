import 'package:material_ui/material_ui.dart';

import '../models/movimentacao.dart';
import '../models/produto.dart';
import '../services/sessao.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/convites.dart';
import '../widgets/foto.dart';
import '../widgets/itens.dart';
import '../widgets/layout.dart';
import 'aba_produtos.dart';
import 'folha_espacos.dart';

/// Overview: what needs someone now, shortcuts and the latest changes.
class AbaInicio extends StatefulWidget {
  const AbaInicio({
    super.key,
    required this.sessao,
    required this.produtos,
    required this.alertas,
    required this.aoTrocarEspaco,
    required this.aoVerProdutos,
    required this.aoAbrir,
    required this.aoVerAlertas,
    required this.aoVerHistorico,
    required this.aoVerCompras,
    required this.aoCriar,
    required this.aoEscanear,
  });

  final Sessao sessao;
  final List<Produto> produtos;
  final int alertas;

  /// Null when the navigation already shows the open space.
  final VoidCallback? aoTrocarEspaco;
  final ValueChanged<FiltroProduto> aoVerProdutos;
  final ValueChanged<Produto> aoAbrir;
  final VoidCallback aoVerAlertas;
  final VoidCallback aoVerHistorico;
  final VoidCallback aoVerCompras;
  final VoidCallback aoCriar;
  final VoidCallback aoEscanear;

  @override
  State<AbaInicio> createState() => _AbaInicioState();
}

class _AbaInicioState extends State<AbaInicio> {
  late final Stream<List<Movimentacao>> _recentes;

  @override
  void initState() {
    super.initState();
    _recentes = widget.sessao.estoque.watchMovements(limit: 6);
  }

  @override
  Widget build(BuildContext context) {
    final agora = DateTime.now();
    final urgentes = widget.produtos
        .where((p) => p.situacao(agora) != SituacaoProduto.normal)
        .toList()
      ..sort(
        (a, b) => a.situacao(agora).index.compareTo(b.situacao(agora).index),
      );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListaCentralizada(
          larguraMaxima: 1120,
          topo: 12,
          children: [
            if (widget.aoTrocarEspaco case final aoTrocar?) ...[
              Row(
                children: [
                  Expanded(
                    child: BotaoDeEspaco(
                      espaco: widget.sessao.espaco,
                      aoTocar: aoTrocar,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Alertas',
                    iconSize: 26,
                    onPressed: widget.aoVerAlertas,
                    icon: Badge(
                      isLabelVisible: widget.alertas > 0,
                      label: Text('${widget.alertas}'),
                      child: const Icon(Icons.notifications_outlined),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
            ConvitesRecebidos(widget.sessao.usuario),
            _Destaque(
              sessao: widget.sessao,
              vazio: widget.produtos.isEmpty,
              urgentes: urgentes,
              agora: agora,
              aoCriar: widget.aoCriar,
              aoVerCompras: widget.aoVerCompras,
              aoVerAlertas: widget.aoVerAlertas,
            ),
            const SizedBox(height: 14),
            _atalhos(),
            if (urgentes.isNotEmpty) ..._precisam(urgentes, agora),
            DuasColunas(
              primeira: widget.produtos.isEmpty ? const [] : _resumo(agora),
              segunda: _ultimas(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _atalhos() {
    return Wrap(
      spacing: 8,
      children: [
        _Atalho(Icons.add, 'Novo item', widget.aoCriar),
        _Atalho(Icons.qr_code_scanner, 'Escanear', widget.aoEscanear),
      ],
    );
  }

  List<Widget> _precisam(List<Produto> urgentes, DateTime agora) => [
        TituloDeSecao(
          'Precisam de atenção',
          acao: 'Ver ${urgentes.length}',
          aoTocar: widget.aoVerAlertas,
        ),
        SizedBox(
          height: 232,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: urgentes.length > 8 ? 8 : urgentes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => SizedBox(
              width: 164,
              child: CartaoDeProduto(
                produto: urgentes[i],
                aoTocar: () => widget.aoAbrir(urgentes[i]),
              ),
            ),
          ),
        ),
      ];

  List<Widget> _resumo(DateTime agora) {
    final produtos = widget.produtos;
    final disponiveis = produtos.where((p) => !p.semEstoque).length;
    final valor = produtos.fold(0.0, (soma, p) => soma + p.valorTotal);
    int contar(FiltroProduto f) =>
        produtos.where((p) => f.aceita(p, agora)).length;
    final v = widget.sessao.vocabulario;

    Widget linha(String rotulo, String valor, [FiltroProduto? filtro]) =>
        InkWell(
          onTap: filtro == null ? null : () => widget.aoVerProdutos(filtro),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                Expanded(child: Text(rotulo)),
                Text(
                  valor,
                  style: const TextStyle(
                    fontFamily: fonteDeTitulo,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: filtro == null
                      ? Colors.transparent
                      : context.cores.textoSuave,
                ),
              ],
            ),
          ),
        );

    return [
      TituloDeSecao(v.resumo),
      Card(
        child: Column(
          children: [
            linha(
              '${v.itens} disponíveis',
              formatarNumero(disponiveis),
              FiltroProduto.todos,
            ),
            const Divider(),
            linha(
              'Para repor',
              formatarNumero(contar(FiltroProduto.baixo)),
              FiltroProduto.baixo,
            ),
            const Divider(),
            linha(
              'Vencem em ${widget.sessao.espaco.tipo.diasDeAviso} dias',
              formatarNumero(contar(FiltroProduto.vencendo)),
              FiltroProduto.vencendo,
            ),
            const Divider(),
            linha('Valor guardado', formatarMoeda(valor)),
          ],
        ),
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
                      : 'O que entra e o que sai aparece aqui.',
                  textAlign: TextAlign.center,
                  style: context.textoSuave,
                ),
              );
            }
            return Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (final m in itens)
                      ItemDeMovimentacao(movimentacao: m, mostrarDia: true),
                  ],
                ),
              ),
            );
          },
        ),
      ];
}

/// Says in one sentence how things are, with the items themselves floating next
/// to it.
class _Destaque extends StatelessWidget {
  const _Destaque({
    required this.sessao,
    required this.vazio,
    required this.urgentes,
    required this.agora,
    required this.aoCriar,
    required this.aoVerCompras,
    required this.aoVerAlertas,
  });

  final Sessao sessao;
  final bool vazio;
  final List<Produto> urgentes;
  final DateTime agora;
  final VoidCallback aoCriar;
  final VoidCallback aoVerCompras;
  final VoidCallback aoVerAlertas;

  static const _lugares = [
    (Alignment(0, 0.6), 150.0, 0.0),
    (Alignment(1, -0.95), 112.0, 0.12),
    (Alignment(-1, -0.8), 108.0, -0.14),
    (Alignment(0.98, 1), 88.0, 0.08),
  ];

  static const _semUrgencia = ['cesta', 'leite', 'maca', 'pao'];

  ({String titulo, String detalhe}) get _frase {
    if (vazio) {
      return (
        titulo: 'Sua prateleira está pronta',
        detalhe: 'Cadastre o primeiro item ou escaneie um código de barras.',
      );
    }
    int contar(Set<SituacaoProduto> s) =>
        urgentes.where((p) => s.contains(p.situacao(agora))).length;
    final acabou = contar({SituacaoProduto.semEstoque, SituacaoProduto.baixo});
    final vence = contar({SituacaoProduto.vencendo, SituacaoProduto.vencido});
    if (acabou + vence == 0) {
      return (
        titulo: 'Está tudo em ordem',
        detalhe: 'Nada acabando e nada perto de vencer.',
      );
    }
    final partes = [
      if (acabou > 0) '$acabou acabando',
      if (vence > 0) '$vence para vencer',
    ];
    return (
      titulo: partes.join(' e '),
      detalhe: 'Veja o que repor e o que usar primeiro.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final frase = _frase;
    final mostrados = urgentes.take(_lugares.length).toList();
    final cena = [
      for (final (i, (posicao, tamanho, giro)) in _lugares.indexed)
        i < mostrados.length
            ? ItemFlutuante(
                mostrados[i].imagem,
                nome: mostrados[i].nome,
                posicao,
                tamanho: tamanho,
                giro: giro,
              )
            : ItemFlutuante(
                _semUrgencia[i],
                posicao,
                tamanho: tamanho,
                giro: giro,
              ),
    ];

    return Vitrine(
      child: LayoutBuilder(
        builder: (context, limites) {
          final amplo = limites.maxWidth >= 640;
          final texto = Padding(
            padding: EdgeInsets.all(amplo ? 32 : 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Olá, ${sessao.usuario.primeiroNome}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Cores.etiqueta,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  frase.titulo,
                  style: (amplo
                          ? Theme.of(context).textTheme.displaySmall
                          : Theme.of(context).textTheme.headlineMedium)
                      ?.copyWith(color: Cores.sobreVitrine),
                ),
                const SizedBox(height: 8),
                Text(
                  frase.detalhe,
                  style: const TextStyle(
                    fontSize: 15.5,
                    color: Cores.sobreVitrineSuave,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Cores.etiqueta,
                    foregroundColor: Cores.sobreEtiqueta,
                    minimumSize: const Size(64, 50),
                  ),
                  onPressed: vazio
                      ? aoCriar
                      : urgentes.isEmpty
                          ? aoVerCompras
                          : aoVerAlertas,
                  child: Text(
                    vazio
                        ? 'Cadastrar o primeiro'
                        : urgentes.isEmpty
                            ? 'Ver a lista de compras'
                            : 'Ver o que precisa de você',
                  ),
                ),
              ],
            ),
          );
          if (amplo) {
            return ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 300),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 6, child: texto),
                    Expanded(
                      flex: 5,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 22, 28, 18),
                        child: CenaFlutuante(cena, escala: 1.05),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 176,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
                  child: CenaFlutuante(cena, escala: 0.78),
                ),
              ),
              texto,
            ],
          );
        },
      ),
    );
  }
}

class _Atalho extends StatelessWidget {
  const _Atalho(this.icone, this.rotulo, this.aoTocar);

  final IconData icone;
  final String rotulo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      style: FilledButton.styleFrom(
        backgroundColor: context.cores.superficie,
        foregroundColor: context.cores.texto,
        minimumSize: const Size(64, 50),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        textStyle: const TextStyle(
          fontFamily: 'Red Hat Text',
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      onPressed: aoTocar,
      icon: Icon(icone, size: 20, color: context.cores.destaque),
      label: Text(rotulo),
    );
  }
}
