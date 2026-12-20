import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/planejamento.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';

/// Units in and out per week, as pairs of columns. Tap, hover or use a screen
/// reader to get the numbers of a week.
class GraficoSemanal extends StatefulWidget {
  const GraficoSemanal({super.key, required this.semanas});

  /// Oldest first.
  final List<SemanaDeMovimento> semanas;

  @override
  State<GraficoSemanal> createState() => _GraficoSemanalState();
}

class _GraficoSemanalState extends State<GraficoSemanal> {
  static const _altura = 140.0;
  static const _eixo = TextStyle(fontSize: 12, color: AppColors.textoSuave);

  int? _escolhida;

  @override
  Widget build(BuildContext context) {
    final semanas = widget.semanas;
    final ultima = semanas.length - 1;
    final escolhida = math.min(_escolhida ?? ultima, ultima);
    final maior = semanas.fold(
      1,
      (m, s) => math.max(m, math.max(s.entradas, s.saidas)),
    );
    final atual = semanas[escolhida];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _periodo(atual),
          style: const TextStyle(color: AppColors.textoSuave),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 20,
          runSpacing: 4,
          children: [
            _Legenda(AppColors.serieEntrada, 'Entradas', atual.entradas),
            _Legenda(AppColors.serieSaida, 'Saídas', atual.saidas),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          height: _altura,
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.borda)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, s) in semanas.indexed)
                Expanded(child: _semana(i, s, maior, i == escolhida)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(formatarDiaEMes(semanas.first.inicio), style: _eixo),
            const Spacer(),
            const Text('hoje', style: _eixo),
          ],
        ),
      ],
    );
  }

  Widget _semana(int i, SemanaDeMovimento s, int maior, bool escolhida) {
    void escolher() => setState(() => _escolhida = i);
    return Semantics(
      label: '${_periodo(s)}: ${s.entradas} entradas e ${s.saidas} saídas',
      selected: escolhida,
      excludeSemantics: true,
      child: MouseRegion(
        onEnter: (_) => escolher(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: escolher,
          child: ColoredBox(
            color: escolhida ? AppColors.superficieAlta : Colors.transparent,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 2,
              children: [
                _coluna(s.entradas / maior, AppColors.serieEntrada),
                _coluna(s.saidas / maior, AppColors.serieSaida),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _periodo(SemanaDeMovimento s) {
    final fim = DateTime(s.inicio.year, s.inicio.month, s.inicio.day + 6);
    return 'Semana de ${formatarDiaEMes(s.inicio)} a ${formatarDiaEMes(fim)}';
  }

  static Widget _coluna(double proporcao, Color cor) {
    return Flexible(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 18),
        height: _altura * 0.95 * proporcao,
        decoration: BoxDecoration(
          color: cor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        ),
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda(this.cor, this.rotulo, this.valor);

  final Color cor;
  final String rotulo;
  final int valor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: cor,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text('$rotulo: ${formatarNumero(valor)} un.'),
      ],
    );
  }
}
