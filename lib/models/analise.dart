import 'dart:math' as math;

import 'movimentacao.dart';
import 'produto.dart';

/// Money that came in, was used and was lost in part of a period.
class Trecho {
  Trecho(this.inicio, this.fim);

  /// First and last day, both included.
  final DateTime inicio;
  final DateTime fim;
  double comprado = 0;
  double consumido = 0;
  double perdido = 0;
}

/// A name and how much it adds up to.
typedef Fatia = ({String nome, double valor});

/// Units of a product that were used in a period.
typedef ItemUsado = ({Produto produto, int unidades});

/// Products that expire on the same day.
typedef DiaDeValidade = ({DateTime dia, List<Produto> produtos});

/// What happened in the last days, in money and in habits.
///
/// `Planejamento` looks ahead; this looks back.
class Analise {
  const Analise._({
    required this.dias,
    required this.trechos,
    required this.comprado,
    required this.consumido,
    required this.perdido,
    required this.compradoAntes,
    required this.consumidoAntes,
    required this.perdidoAntes,
    required this.porSetor,
    required this.porPessoa,
    required this.maisUsados,
    required this.porDiaDaSemana,
    required this.validades,
  });

  factory Analise.calcular({
    required List<Produto> produtos,
    required List<Movimentacao> movimentacoes,
    required DateTime agora,
    required int dias,
  }) {
    DateTime dia(int atras) =>
        DateTime(agora.year, agora.month, agora.day - atras);
    final inicio = dia(dias - 1);
    final inicioAnterior = dia(dias * 2 - 1);

    final trechos = _trechos(dia, dias);
    final semana = List.filled(7, 0);
    final pessoas = <String, double>{};
    final usados = <String, int>{};
    var compradoAntes = 0.0;
    var consumidoAntes = 0.0;
    var perdidoAntes = 0.0;

    for (final m in movimentacoes) {
      if (m.data.isBefore(inicioAnterior)) continue;
      final compra = m.tipo == TipoMovimentacao.entrada;
      if (m.data.isBefore(inicio)) {
        if (compra) compradoAntes += m.valor;
        if (m.ehConsumo) consumidoAntes += m.valor;
        if (m.ehPerda) perdidoAntes += m.valor;
        continue;
      }
      final trecho = trechos.lastWhere(
        (t) => !m.data.isBefore(t.inicio),
        orElse: () => trechos.first,
      );
      if (compra) trecho.comprado += m.valor;
      if (m.ehPerda) trecho.perdido += m.valor;
      if (m.ehConsumo) {
        trecho.consumido += m.valor;
        semana[m.data.weekday - 1] -= m.quantidade;
        usados.update(
          m.produtoId,
          (u) => u - m.quantidade,
          ifAbsent: () => -m.quantidade,
        );
      }
      if (m.usuarioNome.isNotEmpty) {
        pessoas.update(m.usuarioNome, (n) => n + 1, ifAbsent: () => 1);
      }
    }

    // A period is only compared with one that was recorded from start to end.
    final temAnterior = movimentacoes.isNotEmpty &&
        !movimentacoes.last.data.isAfter(dia(dias * 2 - 2));
    double? anterior(double valor) => temAnterior ? valor : null;

    final setores = <String, double>{};
    for (final p in produtos) {
      if (p.valorTotal <= 0) continue;
      setores.update(
        p.setor,
        (v) => v + p.valorTotal,
        ifAbsent: () => p.valorTotal,
      );
    }

    return Analise._(
      dias: dias,
      trechos: trechos,
      comprado: trechos.fold(0, (s, t) => s + t.comprado),
      consumido: trechos.fold(0, (s, t) => s + t.consumido),
      perdido: trechos.fold(0, (s, t) => s + t.perdido),
      compradoAntes: anterior(compradoAntes),
      consumidoAntes: anterior(consumidoAntes),
      perdidoAntes: anterior(perdidoAntes),
      porSetor: _fatias(setores, 6),
      porPessoa: _fatias(pessoas, 6),
      maisUsados: [
        for (final p in produtos)
          if (usados[p.id] case final unidades?)
            (produto: p, unidades: unidades),
      ]..sort((a, b) => b.unidades.compareTo(a.unidades)),
      porDiaDaSemana: semana,
      validades: _validades(produtos, agora),
    );
  }

  /// How many days ahead [validades] goes: five weeks.
  static const diasDoCalendario = 35;

  final int dias;

  /// Oldest first, ending today. Longer periods have longer parts.
  final List<Trecho> trechos;
  final double comprado;
  final double consumido;
  final double perdido;

  /// The same totals in the period before. Null without enough history.
  final double? compradoAntes;
  final double? consumidoAntes;
  final double? perdidoAntes;

  /// Value in stock, the largest first. The smallest ones are added together.
  final List<Fatia> porSetor;

  /// Number of entries in the history made by each person.
  final List<Fatia> porPessoa;

  /// Most used first.
  final List<ItemUsado> maisUsados;

  /// Units used on each day of the week, from Monday to Sunday.
  final List<int> porDiaDaSemana;

  /// One entry per day from today on, with what expires on it.
  final List<DiaDeValidade> validades;

  bool get vazia => comprado == 0 && consumido == 0 && perdido == 0;

  /// Part of the value that left the stock without being useful.
  double? get desperdicio {
    final saiu = consumido + perdido;
    return saiu == 0 ? null : perdido / saiu;
  }

  /// Change from [antes] to [agora], such as 0.2 for 20% more.
  static double? variacao(double agora, double? antes) =>
      antes == null || antes == 0 ? null : agora / antes - 1;

  static List<Trecho> _trechos(DateTime Function(int) dia, int dias) {
    final passo = dias <= 7 ? 1 : (dias <= 31 ? 3 : 7);
    return [
      for (var fim = ((dias - 1) ~/ passo) * passo; fim >= 0; fim -= passo)
        Trecho(dia(math.min(fim + passo - 1, dias - 1)), dia(fim)),
    ];
  }

  static List<Fatia> _fatias(Map<String, double> valores, int limite) {
    final todas = [
      for (final MapEntry(:key, :value) in valores.entries)
        (nome: key, valor: value),
    ]..sort((a, b) => b.valor.compareTo(a.valor));
    if (todas.length <= limite) return todas;
    return [
      ...todas.take(limite - 1),
      (
        nome: 'Outros',
        valor: todas.skip(limite - 1).fold(0, (s, f) => s + f.valor),
      ),
    ];
  }

  static List<DiaDeValidade> _validades(
    List<Produto> produtos,
    DateTime agora,
  ) {
    final porDia = <int, List<Produto>>{};
    for (final p in produtos) {
      final prazo = p.diasParaVencer(agora);
      if (prazo == null || prazo < 0 || p.semEstoque) continue;
      porDia.putIfAbsent(prazo, () => []).add(p);
    }
    return [
      for (var i = 0; i < diasDoCalendario; i++)
        (
          dia: DateTime(agora.year, agora.month, agora.day + i),
          produtos: porDia[i] ?? const [],
        ),
    ];
  }
}
