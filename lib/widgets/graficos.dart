import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/analise.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';

/// Money bought and used over time, as pairs of columns. Tap, hover or use a
/// screen reader to get the numbers of each part.
class GraficoDeGastos extends StatefulWidget {
  const GraficoDeGastos({
    super.key,
    required this.trechos,
    required this.rotuloDoConsumo,
  });

  /// Oldest first.
  final List<Trecho> trechos;
  final String rotuloDoConsumo;

  @override
  State<GraficoDeGastos> createState() => _GraficoDeGastosState();
}

class _GraficoDeGastosState extends State<GraficoDeGastos> {
  static const _altura = 176.0;

  int? _escolhido;

  @override
  Widget build(BuildContext context) {
    final cores = context.cores;
    final trechos = widget.trechos;
    final ultimo = trechos.length - 1;
    final escolhido = math.min(_escolhido ?? ultimo, ultimo);
    final maior = trechos.fold(
      1.0,
      (m, t) => math.max(m, math.max(t.comprado, t.consumido)),
    );
    final atual = trechos[escolhido];
    final eixo = context.textoSuave.copyWith(fontSize: 12);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(_periodo(atual), style: context.textoSuave),
        const SizedBox(height: 4),
        Wrap(
          spacing: 20,
          runSpacing: 4,
          children: [
            _Legenda(
              cores.serieEntrada,
              'Comprado: ${formatarMoeda(atual.comprado)}',
            ),
            _Legenda(
              cores.serieSaida,
              '${widget.rotuloDoConsumo}: ${formatarMoeda(atual.consumido)}',
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          height: _altura,
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: cores.borda)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, t) in trechos.indexed)
                Expanded(child: _par(i, t, maior, i == escolhido)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        ExcludeSemantics(
          child: Row(
            children: [
              Text(formatarDiaEMes(trechos.first.inicio), style: eixo),
              const Spacer(),
              Text('hoje', style: eixo),
            ],
          ),
        ),
      ],
    );
  }

  Widget _par(int i, Trecho t, double maior, bool escolhido) {
    final cores = context.cores;
    void escolher() => setState(() => _escolhido = i);
    return Semantics(
      label: '${_periodo(t)}: comprado ${formatarMoeda(t.comprado)}, '
          '${widget.rotuloDoConsumo.toLowerCase()} '
          '${formatarMoeda(t.consumido)}',
      selected: escolhido,
      excludeSemantics: true,
      child: MouseRegion(
        onEnter: (_) => escolher(),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: escolher,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: escolhido ? cores.superficieAlta : Colors.transparent,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(10)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 2,
                children: [
                  _coluna(t.comprado / maior, cores.serieEntrada),
                  _coluna(t.consumido / maior, cores.serieSaida),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _periodo(Trecho t) {
    final inicio = formatarDiaEMes(t.inicio);
    final fim = formatarDiaEMes(t.fim);
    return inicio == fim ? 'Dia $inicio' : 'De $inicio a $fim';
  }

  static Widget _coluna(double proporcao, Color cor) {
    return Flexible(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 16),
        height: _altura * 0.94 * proporcao,
        decoration: BoxDecoration(
          color: cor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
        ),
      ),
    );
  }
}

class _Legenda extends StatelessWidget {
  const _Legenda(this.cor, this.texto);

  final Color cor;
  final String texto;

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
        const SizedBox(width: 7),
        Flexible(
          child:
              Text(texto, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }
}

/// Names with bars from the largest to the smallest, each with its value.
class BarrasHorizontais extends StatelessWidget {
  const BarrasHorizontais({
    super.key,
    required this.fatias,
    required this.formatar,
  });

  final List<Fatia> fatias;
  final String Function(double) formatar;

  @override
  Widget build(BuildContext context) {
    final cores = context.cores;
    final maior = fatias.fold(0.0, (m, f) => math.max(m, f.valor));
    return Column(
      spacing: 14,
      children: [
        for (final f in fatias)
          MergeSemantics(
            child: Column(
              spacing: 6,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        f.nome,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      formatar(f.valor),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontFeatures: numerosAlinhados,
                      ),
                    ),
                  ],
                ),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: maior == 0 ? 0 : f.valor / maior,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(5),
                    color: cores.serieEntrada,
                    backgroundColor: cores.superficieAlta,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Units used on each day of the week.
class GraficoDaSemana extends StatelessWidget {
  const GraficoDaSemana(this.valores, {super.key});

  /// From Monday to Sunday.
  final List<int> valores;

  static const _dias = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];
  static const _altura = 96.0;

  @override
  Widget build(BuildContext context) {
    final cores = context.cores;
    final maior = valores.fold(1, math.max);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 8,
      children: [
        for (final (i, v) in valores.indexed)
          Expanded(
            child: MergeSemantics(
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatarNumero(v),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: math.max(3, _altura * v / maior),
                    constraints: const BoxConstraints(maxWidth: 34),
                    decoration: BoxDecoration(
                      // The busiest day stands out.
                      color: v == maior
                          ? cores.serieEntrada
                          : cores.serieEntrada.withValues(alpha: 0.4),
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(6)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _dias[i],
                    maxLines: 1,
                    style: context.textoSuave.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// The next five weeks, with what expires on each day. Tapping a day that has
/// something calls [aoEscolher].
class CalendarioDeValidade extends StatelessWidget {
  const CalendarioDeValidade({
    super.key,
    required this.dias,
    required this.escolhido,
    required this.aoEscolher,
  });

  final List<DiaDeValidade> dias;
  final DateTime? escolhido;
  final ValueChanged<DateTime> aoEscolher;

  @override
  Widget build(BuildContext context) {
    // Weeks start on Monday, so the first one may begin with empty places.
    final vagas = dias.first.dia.weekday - 1;
    final casas = [...List<DiaDeValidade?>.filled(vagas, null), ...dias];
    return Column(
      spacing: 6,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (final d in const ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'])
                Expanded(
                  child: Text(
                    d,
                    textAlign: TextAlign.center,
                    style: context.textoSuave.copyWith(fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
        for (var i = 0; i < casas.length; i += 7)
          Row(
            spacing: 6,
            children: [
              for (var j = i; j < i + 7; j++)
                Expanded(
                  child: j < casas.length && casas[j] != null
                      ? _dia(context, casas[j]!)
                      : const SizedBox(height: 48),
                ),
            ],
          ),
      ],
    );
  }

  Widget _dia(BuildContext context, DiaDeValidade d) {
    final cores = context.cores;
    final quantos = d.produtos.length;
    final ativo = d.dia == escolhido;
    final cor = quantos == 0
        ? cores.superficieAlta.withValues(alpha: 0.5)
        : cores.alerta.withValues(alpha: math.min(0.22 + quantos * 0.14, 0.6));
    final conteudo = Container(
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: cor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          width: 2,
          color: ativo ? cores.texto : Colors.transparent,
        ),
      ),
      child: Text(
        '${d.dia.day}',
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: 14,
          fontWeight: quantos == 0 ? FontWeight.w400 : FontWeight.w700,
          color: quantos == 0 ? cores.textoSuave : cores.texto,
        ),
      ),
    );
    if (quantos == 0) return ExcludeSemantics(child: conteudo);
    return Semantics(
      button: true,
      selected: ativo,
      label: '${formatarData(d.dia)}: '
          '${quantos == 1 ? '1 item vence' : '$quantos itens vencem'}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => aoEscolher(d.dia),
        child: conteudo,
      ),
    );
  }
}
