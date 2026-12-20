import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/produto.dart';
import '../services/services.dart';
import '../utils/csv.dart';
import '../widgets/estados.dart';
import '../widgets/layout.dart';
import 'aba_alertas.dart';
import 'aba_conta.dart';
import 'aba_inicio.dart';
import 'aba_movimentacoes.dart';
import 'aba_planejamento.dart';
import 'aba_produtos.dart';
import 'pagina_formulario_produto.dart';
import 'pagina_funcionarios.dart';
import 'pagina_produto.dart';

/// The app after sign in: tabs that share one live list of products.
///
/// Narrow screens have a bar at the bottom and open products on top of it. Wide
/// ones have a rail on the side, and show products next to the list.
class PaginaPrincipal extends StatefulWidget {
  const PaginaPrincipal({super.key, required this.usuario});

  final AppUser usuario;

  @override
  State<PaginaPrincipal> createState() => _PaginaPrincipalState();
}

class _PaginaPrincipalState extends State<PaginaPrincipal> {
  static const _inicio = 0;
  static const _produtos = 1;
  static const _historico = 2;

  /// Not in the bottom bar, which has no room for it: opened from the first tab.
  static const _planejamento = 5;

  /// Tabs in the side rail, from top to bottom.
  static const _ordemLateral = [
    _inicio,
    _produtos,
    _historico,
    _planejamento,
    3,
    4,
  ];

  late final Stream<List<Produto>> _estoque;
  final _busca = TextEditingController();
  FiltroProduto _filtro = FiltroProduto.todos;
  int _aba = _inicio;
  bool _planejamentoAberto = false;

  /// Product shown next to the list, on wide screens.
  String? _selecionado;

  @override
  void initState() {
    super.initState();
    _estoque = Services.read(context).products.watchAll();
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  void _abrir(Widget pagina) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => pagina));
  }

  void _irPara(int aba) {
    setState(() {
      _aba = aba;
      if (aba == _planejamento) _planejamentoAberto = true;
    });
  }

  void _abrirProduto(Produto produto) {
    if (MediaQuery.sizeOf(context).width >= larguraAmpla) {
      setState(() {
        _selecionado = produto.id;
        _aba = _produtos;
      });
      return;
    }
    _abrir(PaginaProduto(produtoId: produto.id!, usuario: widget.usuario));
  }

  void _novoProduto(List<Produto> produtos, {String codigo = ''}) {
    _abrir(
      PaginaFormularioProduto(
        usuario: widget.usuario,
        codigo: codigo,
        setores: setoresDe(produtos),
      ),
    );
  }

  void _verProdutos(FiltroProduto filtro, {String busca = ''}) {
    setState(() {
      _filtro = filtro;
      _busca.text = busca;
      _aba = _produtos;
    });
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
      mostrarAviso(context, 'Código novo. Complete o cadastro do produto.');
    }
  }

  Future<void> _exportar(List<Produto> produtos) async {
    if (produtos.isEmpty) {
      mostrarAviso(context, 'Não há produtos para exportar.');
      return;
    }
    try {
      await Services.read(context)
          .compartilhar('estoque.csv', gerarCsvDeProdutos(produtos));
    } on Exception {
      if (mounted) mostrarAviso(context, 'Não foi possível exportar.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // The system back button returns to the first tab before leaving.
      canPop: _aba == _inicio,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) _irPara(_inicio);
      },
      child: StreamBuilder<List<Produto>>(
        stream: _estoque,
        builder: (context, snapshot) {
          final produtos = snapshot.data ?? const <Produto>[];
          final agora = DateTime.now();
          final alertas = produtos
              .where((p) => p.situacao(agora) != SituacaoProduto.normal)
              .length;

          final largura = MediaQuery.sizeOf(context).width;
          final amplo = largura >= larguraAmpla;
          final rotulosAoLado = largura >= 1200;
          final Widget corpo;
          if (snapshot.hasError) {
            corpo = const EstadoVazio.erro();
          } else if (!snapshot.hasData) {
            corpo = const Center(child: CircularProgressIndicator());
          } else {
            corpo = IndexedStack(
              index: _aba,
              children: [
                AbaInicio(
                  usuario: widget.usuario,
                  produtos: produtos,
                  aoVerProdutos: _verProdutos,
                  aoAbrir: _abrirProduto,
                  aoVerPlanejamento:
                      amplo ? null : () => _irPara(_planejamento),
                  aoVerHistorico: () => _irPara(_historico),
                  aoVerEquipe: () =>
                      _abrir(PaginaFuncionarios(usuario: widget.usuario)),
                  aoCriar: () => _novoProduto(produtos),
                  aoEscanear: () => _escanear(produtos),
                  aoExportar: () => _exportar(produtos),
                ),
                AbaProdutos(
                  produtos: produtos,
                  busca: _busca,
                  filtro: _filtro,
                  aoFiltrar: (f) => setState(() => _filtro = f),
                  aoAbrir: _abrirProduto,
                  aoCriar: () => _novoProduto(produtos),
                  aoEscanear: () => _escanear(produtos),
                  selecionado: _selecionado,
                  detalhes: amplo ? _detalhes() : null,
                ),
                const AbaMovimentacoes(),
                AbaAlertas(produtos: produtos, aoAbrir: _abrirProduto),
                AbaConta(
                  usuario: widget.usuario,
                  aoVerEquipe: widget.usuario.role.canManageUsers
                      ? () =>
                          _abrir(PaginaFuncionarios(usuario: widget.usuario))
                      : null,
                  aoExportar: () => _exportar(produtos),
                ),
                if (_planejamentoAberto)
                  AbaPlanejamento(
                    produtos: produtos,
                    aoAbrir: _abrirProduto,
                    aoVoltar: amplo ? null : () => _irPara(_inicio),
                  ),
              ],
            );
          }

          final destinos = [
            const _Destino(Icons.home_outlined, 'Início', Icons.home),
            const _Destino(
              Icons.inventory_2_outlined,
              'Produtos',
              Icons.inventory_2,
            ),
            const _Destino(Icons.swap_vert, 'Histórico'),
            _Destino(
              Icons.notifications_outlined,
              'Alertas',
              Icons.notifications,
              alertas,
            ),
            const _Destino(Icons.person_outline, 'Conta', Icons.person),
            const _Destino(Icons.insights, 'Planejamento'),
          ];

          return Scaffold(
            body: Row(
              children: [
                if (amplo) ...[
                  SafeArea(
                    right: false,
                    child: NavigationRail(
                      scrollable: true,
                      extended: rotulosAoLado,
                      labelType: rotulosAoLado
                          ? NavigationRailLabelType.none
                          : NavigationRailLabelType.all,
                      selectedIndex: _ordemLateral.indexOf(_aba),
                      onDestinationSelected: (i) => _irPara(_ordemLateral[i]),
                      destinations: [
                        for (final aba in _ordemLateral) destinos[aba].lateral,
                      ],
                    ),
                  ),
                  const VerticalDivider(),
                ],
                // The key keeps the state of the tabs when the window changes.
                Expanded(key: const ValueKey('abas'), child: corpo),
              ],
            ),
            bottomNavigationBar: amplo
                ? null
                : NavigationBar(
                    selectedIndex: _aba == _planejamento ? _inicio : _aba,
                    onDestinationSelected: _irPara,
                    destinations: [
                      for (final d in destinos.take(_planejamento)) d.inferior,
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _detalhes() {
    final id = _selecionado;
    if (id == null) {
      return const EstadoVazio(
        icone: Icons.touch_app_outlined,
        titulo: 'Escolha um produto',
        mensagem: 'Os detalhes, a previsão e o histórico aparecem aqui.',
      );
    }
    return PaginaProduto(
      key: ValueKey(id),
      produtoId: id,
      usuario: widget.usuario,
      aoExcluir: () => setState(() => _selecionado = null),
    );
  }
}

/// A tab, as it appears in the bottom bar and in the side rail.
class _Destino {
  const _Destino(this.icone, this.rotulo, [this.iconeAtivo, this.avisos = 0]);

  final IconData icone;
  final String rotulo;
  final IconData? iconeAtivo;
  final int avisos;

  Widget _icone(IconData icone) => Badge(
        isLabelVisible: avisos > 0,
        label: Text('$avisos'),
        child: Icon(icone),
      );

  NavigationDestination get inferior => NavigationDestination(
        icon: _icone(icone),
        selectedIcon: _icone(iconeAtivo ?? icone),
        label: rotulo,
      );

  NavigationRailDestination get lateral => NavigationRailDestination(
        icon: _icone(icone),
        selectedIcon: _icone(iconeAtivo ?? icone),
        label: Text(rotulo),
      );
}
