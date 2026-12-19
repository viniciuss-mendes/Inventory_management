import 'package:material_ui/material_ui.dart';

import '../models/movimentacao.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/estados.dart';
import '../widgets/itens.dart';

/// The stock history, grouped by day.
class AbaMovimentacoes extends StatefulWidget {
  const AbaMovimentacoes({super.key});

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
    _movimentacoes =
        Services.read(context).products.watchMovements(limit: _limite);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Histórico')),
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
        icone: Icons.swap_vert,
        titulo: 'Nenhuma movimentação',
        mensagem: 'Abra um produto para registrar uma entrada ou saída.',
      );
    }

    final agora = DateTime.now();
    String dia(int i) => formatarDia(visiveis[i].data, agora);

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: visiveis.length + 1,
      itemBuilder: (context, i) {
        if (i == visiveis.length) {
          if (todas.length < _limite) return const SizedBox.shrink();
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Mostrando as $_limite movimentações mais recentes.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textoSuave),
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
                style: const TextStyle(
                  color: AppColors.textoSuave,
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
