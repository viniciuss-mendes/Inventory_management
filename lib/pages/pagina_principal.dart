import 'package:material_ui/material_ui.dart';

import '../models/espaco.dart';
import '../models/movimentacao.dart';
import '../models/produto.dart';
import '../services/services.dart';
import '../services/sessao.dart';
import '../utils/csv.dart';
import '../widgets/estados.dart';
import '../widgets/layout.dart';
import '../widgets/navegacao.dart';
import 'aba_alertas.dart';
import 'aba_analises.dart';
import 'aba_compras.dart';
import 'aba_conta.dart';
import 'aba_inicio.dart';
import 'aba_movimentacoes.dart';
import 'aba_produtos.dart';
import 'folha_espacos.dart';
import 'pagina_formulario_produto.dart';
import 'pagina_produto.dart';

/// The app after sign in: tabs that share one live list of products.
///
/// Narrow screens have a floating bar at the bottom and open products on top of
/// it. Wide ones have a panel on the side, and show products next to the list.
class PaginaPrincipal extends StatefulWidget {
  const PaginaPrincipal({
    super.key,
    required this.sessao,
    required this.espacos,
  });

  final Sessao sessao;

  /// Every space of this person, to switch between them.
  final List<Espaco> espacos;

  @override
  State<PaginaPrincipal> createState() => _PaginaPrincipalState();
}

enum _Aba { inicio, produtos, compras, analises, conta, historico, alertas }

class _PaginaPrincipalState extends State<PaginaPrincipal> {
  /// The bottom bar has room for these. The other ones open from the first tab.
  static const _ordemInferior = [
    _Aba.inicio,
    _Aba.produtos,
    _Aba.compras,
    _Aba.analises,
    _Aba.conta,
  ];

  /// Tabs in the side panel, from top to bottom.
  static const _ordemLateral = [
    _Aba.inicio,
    _Aba.produtos,
    _Aba.compras,
    _Aba.analises,
    _Aba.historico,
    _Aba.alertas,
    _Aba.conta,
  ];

  late final Stream<List<Produto>> _estoque;
  final _busca = TextEditingController();
  FiltroProduto _filtro = FiltroProduto.todos;
  _Aba _aba = _Aba.inicio;

  /// Tabs are built when they open for the first time, because some of them
  /// read a lot of history.
  final _abertas = {_Aba.inicio};

  /// Product shown next to the list, on wide screens.
  String? _selecionado;

  Sessao get _sessao => widget.sessao;

  bool get _amplo => MediaQuery.sizeOf(context).width >= larguraAmpla;

  @override
  void initState() {
    super.initState();
    _estoque = _sessao.estoque.watchAll();
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  void _abrir(Widget pagina) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => pagina));
  }

  void _irPara(_Aba aba) {
    setState(() {
      _aba = aba;
      _abertas.add(aba);
    });
  }

  void _abrirProduto(Produto produto) {
    if (_amplo) {
      _selecionado = produto.id;
      _irPara(_Aba.produtos);
      return;
    }
    _abrir(PaginaProduto(produtoId: produto.id!, sessao: _sessao));
  }

  void _novoProduto(List<Produto> produtos, {String codigo = ''}) {
    _abrir(
      PaginaFormularioProduto(
        sessao: _sessao,
        codigo: codigo,
        setores: setoresDe(produtos),
      ),
    );
  }

  void _verProdutos(FiltroProduto filtro, {String busca = ''}) {
    _filtro = filtro;
    _busca.text = busca;
    _irPara(_Aba.produtos);
  }

  Future<void> _usarUm(Produto produto) async {
    final vocabulario = _sessao.vocabulario;
    Future<void> mover(
      TipoMovimentacao tipo,
      int quantidade,
      String motivo,
    ) =>
        _sessao.estoque.move(
          produtoId: produto.id!,
          tipo: tipo,
          quantidade: quantidade,
          motivo: motivo,
          autor: _sessao.usuario,
        );
    try {
      await mover(TipoMovimentacao.saida, 1, vocabulario.saidaRapida);
      if (!mounted) return;
      mostrarAviso(
        context,
        '${vocabulario.saida} 1: ${produto.nome}',
        acao: SnackBarAction(
          label: 'Desfazer',
          onPressed: () async {
            try {
              await mover(
                TipoMovimentacao.ajuste,
                produto.quantidade,
                'Correção de erro',
              );
            } on Exception {
              if (mounted) mostrarAviso(context, 'Não foi possível desfazer.');
            }
          },
        ),
      );
    } on Exception {
      if (mounted) mostrarAviso(context, 'Não foi possível registrar.');
    }
  }

  Future<void> _escanear(List<Produto> produtos) async {
    final codigo = await Services.read(context).escanear(context);
    if (codigo == null || !mounted) return;

    final encontrados = produtos.where((p) => p.codigo == codigo).toList();
    if (encontrados.length == 1) {
      _abrirProduto(encontrados.single);
    } else if (encontrados.isNotEmpty) {
      // The same barcode on several batches: let the user pick one.
      _verProdutos(FiltroProduto.todos, busca: codigo);
    } else {
      _novoProduto(produtos, codigo: codigo);
      mostrarAviso(context, 'Código novo. Complete o cadastro.');
    }
  }

  Future<void> _exportar(List<Produto> produtos) async {
    if (produtos.isEmpty) {
      mostrarAviso(context, 'Ainda não há itens para exportar.');
      return;
    }
    try {
      await Services.read(context)
          .compartilhar('estoque.csv', gerarCsvDeProdutos(produtos));
    } on Exception {
      if (mounted) mostrarAviso(context, 'Não foi possível exportar.');
    }
  }

  void _trocarEspaco() => mostrarFolhaDeEspacos(
        context,
        usuario: _sessao.usuario,
        espacos: widget.espacos,
        atual: _sessao.espaco,
      );

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // The system back button returns to the first tab before leaving.
      canPop: _aba == _Aba.inicio,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) _irPara(_Aba.inicio);
      },
      child: StreamBuilder<List<Produto>>(
        stream: _estoque,
        builder: (context, snapshot) {
          final produtos = snapshot.data ?? const <Produto>[];
          final agora = DateTime.now();
          final alertas = produtos
              .where((p) => p.situacao(agora) != SituacaoProduto.normal)
              .length;
          final Widget corpo;
          if (snapshot.hasError) {
            corpo = const EstadoVazio.erro();
          } else if (!snapshot.hasData) {
            corpo = const Center(child: CircularProgressIndicator());
          } else {
            corpo = IndexedStack(
              index: _aba.index,
              children: [
                for (final aba in _Aba.values)
                  if (_abertas.contains(aba))
                    _conteudo(aba, produtos, alertas)
                  else
                    const SizedBox.shrink(),
              ],
            );
          }

          final amplo = _amplo;
          final ordem = amplo ? _ordemLateral : _ordemInferior;
          final comRotulos = MediaQuery.sizeOf(context).width >= 1200;
          final navegacao = NavegacaoFlutuante(
            lateral: amplo,
            comRotulos: comRotulos,
            destinos: [for (final aba in ordem) _destino(aba, alertas)],
            atual: ordem.indexOf(_aba),
            aoIr: (i) => _irPara(ordem[i]),
            topo: !amplo
                ? null
                : BotaoDeEspaco(
                    espaco: _sessao.espaco,
                    compacto: !comRotulos,
                    aoTocar: _trocarEspaco,
                  ),
          );

          return Scaffold(
            // Lets the content show through the floating bar.
            extendBody: true,
            body: Row(
              children: [
                if (amplo)
                  SafeArea(
                    right: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
                      child: navegacao,
                    ),
                  ),
                // The key keeps the state of the tabs when the window changes.
                Expanded(key: const ValueKey('abas'), child: corpo),
              ],
            ),
            bottomNavigationBar: amplo
                ? null
                : SafeArea(
                    minimum: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: navegacao,
                      ),
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _conteudo(_Aba aba, List<Produto> produtos, int alertas) {
    // Tabs outside the bottom bar need their own way back.
    final voltar = _amplo ? null : () => _irPara(_Aba.inicio);
    return switch (aba) {
      _Aba.inicio => AbaInicio(
          sessao: _sessao,
          produtos: produtos,
          alertas: alertas,
          aoTrocarEspaco: _amplo ? null : _trocarEspaco,
          aoVerProdutos: _verProdutos,
          aoAbrir: _abrirProduto,
          aoVerAlertas: () => _irPara(_Aba.alertas),
          aoVerHistorico: () => _irPara(_Aba.historico),
          aoVerCompras: () => _irPara(_Aba.compras),
          aoCriar: () => _novoProduto(produtos),
          aoEscanear: () => _escanear(produtos),
        ),
      _Aba.produtos => AbaProdutos(
          vocabulario: _sessao.vocabulario,
          produtos: produtos,
          busca: _busca,
          filtro: _filtro,
          aoFiltrar: (f) => setState(() => _filtro = f),
          aoAbrir: _abrirProduto,
          aoUsar: _usarUm,
          aoCriar: () => _novoProduto(produtos),
          aoEscanear: () => _escanear(produtos),
          selecionado: _selecionado,
          detalhes: _amplo ? _detalhes() : null,
        ),
      _Aba.compras => AbaCompras(
          sessao: _sessao,
          produtos: produtos,
          aoAbrir: _abrirProduto,
        ),
      _Aba.analises => AbaAnalises(
          sessao: _sessao,
          produtos: produtos,
          aoAbrir: _abrirProduto,
        ),
      _Aba.conta => AbaConta(
          sessao: _sessao,
          aoTrocarEspaco: _trocarEspaco,
          aoExportar: () => _exportar(produtos),
        ),
      _Aba.historico => AbaMovimentacoes(sessao: _sessao, aoVoltar: voltar),
      _Aba.alertas => AbaAlertas(
          produtos: produtos,
          aoAbrir: _abrirProduto,
          aoVoltar: voltar,
        ),
    };
  }

  Destino _destino(_Aba aba, int alertas) => switch (aba) {
        _Aba.inicio => const Destino('Início', Icons.home_outlined, Icons.home),
        _Aba.produtos => Destino(
            _sessao.vocabulario.itens,
            Icons.grid_view_outlined,
            Icons.grid_view_rounded,
          ),
        _Aba.compras => const Destino(
            'Compras',
            Icons.shopping_basket_outlined,
            Icons.shopping_basket,
          ),
        _Aba.analises => const Destino(
            'Análises',
            Icons.insert_chart_outlined,
            Icons.insert_chart,
          ),
        _Aba.historico =>
          const Destino('Histórico', Icons.history, Icons.history),
        _Aba.alertas => Destino(
            'Alertas',
            Icons.notifications_outlined,
            Icons.notifications,
            avisos: alertas,
          ),
        _Aba.conta =>
          const Destino('Conta', Icons.person_outline, Icons.person),
      };

  Widget _detalhes() {
    final id = _selecionado;
    if (id == null) {
      return const EstadoVazio(
        imagem: 'organizador',
        titulo: 'Escolha um item',
        mensagem: 'Os detalhes, a previsão e o histórico aparecem aqui.',
      );
    }
    return PaginaProduto(
      key: ValueKey(id),
      produtoId: id,
      sessao: _sessao,
      aoExcluir: () => setState(() => _selecionado = null),
    );
  }
}
