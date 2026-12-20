import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/produto.dart';
import '../services/services.dart';
import '../utils/csv.dart';
import '../widgets/estados.dart';
import 'aba_alertas.dart';
import 'aba_conta.dart';
import 'aba_inicio.dart';
import 'aba_movimentacoes.dart';
import 'aba_produtos.dart';
import 'pagina_formulario_produto.dart';
import 'pagina_funcionarios.dart';
import 'pagina_produto.dart';
import 'pagina_scanner.dart';

/// The app after sign in: five tabs that share one live list of products.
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

  late final Stream<List<Produto>> _estoque;
  final _busca = TextEditingController();
  FiltroProduto _filtro = FiltroProduto.todos;
  int _aba = _inicio;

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

  void _abrirProduto(Produto produto) {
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
    final codigo = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const PaginaScanner()),
    );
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
        if (!saiu) setState(() => _aba = _inicio);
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
              index: _aba,
              children: [
                AbaInicio(
                  usuario: widget.usuario,
                  produtos: produtos,
                  aoVerProdutos: _verProdutos,
                  aoVerHistorico: () => setState(() => _aba = _historico),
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
              ],
            );
          }

          return Scaffold(
            body: corpo,
            bottomNavigationBar: NavigationBar(
              selectedIndex: _aba,
              onDestinationSelected: (i) => setState(() => _aba = i),
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Início',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: 'Produtos',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.swap_vert),
                  label: 'Histórico',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: alertas > 0,
                    label: Text('$alertas'),
                    child: const Icon(Icons.notifications_outlined),
                  ),
                  label: 'Alertas',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline),
                  selectedIcon: Icon(Icons.person),
                  label: 'Conta',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
