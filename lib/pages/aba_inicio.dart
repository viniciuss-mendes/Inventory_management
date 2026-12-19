import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/movimentacao.dart';
import '../models/produto.dart';
import '../models/user_role.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/itens.dart';
import 'aba_produtos.dart';

/// Overview: key numbers, shortcuts and the latest stock changes.
class AbaInicio extends StatefulWidget {
  const AbaInicio({
    super.key,
    required this.usuario,
    required this.produtos,
    required this.aoVerProdutos,
    required this.aoVerHistorico,
    required this.aoVerEquipe,
    required this.aoCriar,
    required this.aoEscanear,
    required this.aoExportar,
  });

  final AppUser usuario;
  final List<Produto> produtos;
  final ValueChanged<FiltroProduto> aoVerProdutos;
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
      _equipe = services.users.watchManageable();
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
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
          _Par(
            _Indicador(
              icone: Icons.inventory_2_outlined,
              rotulo: 'Produtos',
              valor: formatarNumero(produtos.length),
              detalhe: '${formatarNumero(unidades)} unidades',
              aoTocar: () => widget.aoVerProdutos(FiltroProduto.todos),
            ),
            _Indicador(
              icone: Icons.payments_outlined,
              rotulo: 'Valor em estoque',
              valor: formatarMoeda(valor),
              detalhe: 'pelo custo unitário',
            ),
          ),
          const SizedBox(height: 12),
          _Par(
            _Indicador(
              icone: Icons.trending_down,
              cor: baixo > 0 ? AppColors.alerta : null,
              rotulo: 'Estoque baixo',
              valor: formatarNumero(baixo),
              detalhe: 'para repor',
              aoTocar: () => widget.aoVerProdutos(FiltroProduto.baixo),
            ),
            _Indicador(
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
          ),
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
        ],
      ),
    );
  }
}

/// Two widgets side by side with the same height.
class _Par extends StatelessWidget {
  const _Par(this.esquerda, this.direita);

  final Widget esquerda;
  final Widget direita;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: esquerda),
          const SizedBox(width: 12),
          Expanded(child: direita),
        ],
      ),
    );
  }
}

class _Indicador extends StatelessWidget {
  const _Indicador({
    required this.icone,
    required this.rotulo,
    required this.valor,
    required this.detalhe,
    this.cor,
    this.aoTocar,
  });

  final IconData icone;
  final String rotulo;
  final String valor;
  final String detalhe;

  /// Status color of the icon. Null when there is nothing to warn about.
  final Color? cor;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) {
    const suave = TextStyle(fontSize: 13, color: AppColors.textoSuave);
    return Card(
      child: InkWell(
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icone, size: 18, color: cor ?? AppColors.textoSuave),
                  const SizedBox(width: 6),
                  Expanded(child: Text(rotulo, style: suave)),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(detalhe, style: suave),
            ],
          ),
        ),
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
