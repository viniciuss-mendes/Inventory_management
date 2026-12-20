import 'package:material_ui/material_ui.dart';

import '../models/movimentacao.dart';
import '../services/sessao.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/estados.dart';
import '../widgets/itens.dart';

/// The stock history, grouped by day.
class AbaMovimentacoes extends StatefulWidget {
  const AbaMovimentacoes({super.key, required this.sessao, this.aoVoltar});

  final Sessao sessao;

  /// Set when there is no navigation item to leave this screen with.
  final VoidCallback? aoVoltar;

  @override
  State<AbaMovimentacoes> createState() => _AbaMovimentacoesState();
}

class _AbaMovimentacoesState extends State<AbaMovimentacoes> {
  static const _limite = 100;

  late final Stream<List<Movimentacao>> _movimentacoes;
  TipoMovimentacao? _tipo;

  @override
  void initState() {
    super.initState();
    _movimentacoes = widget.sessao.estoque.watchMovements(limit: _limite);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: widget.aoVoltar == null
            ? null
            : BackButton(onPressed: widget.aoVoltar),
        title: const Text('Histórico'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              spacing: 8,
              children: [
                for (final t in <TipoMovimentacao?>[
                  null,
                  ...TipoMovimentacao.values,
                ])
                  ChoiceChip(
                    label: Text(t?.label ?? 'Todas'),
                    selected: t == _tipo,
                    onSelected: (_) => setState(() => _tipo = t),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ConteudoDeStream<List<Movimentacao>>(
              stream: _movimentacoes,
              builder: _lista,
            ),
          ),
        ],
      ),
    );
  }

  Widget _lista(BuildContext context, List<Movimentacao> todas) {
    final visiveis =
        todas.where((m) => _tipo == null || m.tipo == _tipo).toList();
    if (visiveis.isEmpty) {
      return const EstadoVazio(
        imagem: 'engradado',
        titulo: 'Nenhuma movimentação',
        mensagem: 'Abra um item para registrar o que entrou ou saiu.',
      );
    }

    final agora = DateTime.now();
    String dia(int i) => formatarDia(visiveis[i].data, agora);

    return ListView.builder(
      padding: EdgeInsets.only(
        bottom: 24 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: visiveis.length + 1,
      itemBuilder: (context, i) {
        if (i == visiveis.length) {
          if (todas.length < _limite) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Mostrando as $_limite movimentações mais recentes.',
              textAlign: TextAlign.center,
              style: context.textoSuave,
            ),
          );
        }
        final item = ItemDeMovimentacao(movimentacao: visiveis[i]);
        if (i > 0 && dia(i) == dia(i - 1)) return item;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 4),
              child: Text(
                dia(i),
                style: context.textoSuave.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            item,
          ],
        );
      },
    );
  }
}
