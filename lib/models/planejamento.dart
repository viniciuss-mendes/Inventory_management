import 'dart:math' as math;

import 'movimentacao.dart';
import 'produto.dart';

/// How much an item matters: the [a] items add up to about 80% of the value
/// that leaves the stock, the [b] items to the next 15%, and the [c] items to
/// the rest.
enum ClasseAbc { a, b, c }

/// Stock that will probably expire before someone needs it.
class RiscoDeVencimento {
  const RiscoDeVencimento(this.produto, this.unidades);

  final Produto produto;
  final int unidades;

  double get valor => unidades * produto.custo;
}

/// Units that came in and went out in seven days. Counts are left out.
class SemanaDeMovimento {
  const SemanaDeMovimento(this.inicio, this.entradas, this.saidas);

  final DateTime inicio;
  final int entradas;
  final int saidas;
}

/// What to expect from a product, based on what left the stock.
///
/// Batches of the same product are registered separately but share a barcode,
/// so they are planned together.
class ItemPlanejado {
  const ItemPlanejado._({
    required this.lotes,
    required this.disponivel,
    required this.consumo,
    required this.diasComEstoque,
    required this.saldoMedio,
    this.classe,
  });

  /// Fewer days than this would turn one busy day into a forecast.
  static const _diasMinimos = 7.0;

  final List<Produto> lotes;

  /// Units in stock that have not expired.
  final int disponivel;

  /// Units used in the period. Losses are not consumption.
  final int consumo;

  /// Days of the period in which there was something to take.
  final double diasComEstoque;

  /// Average quantity in stock during the period.
  final double saldoMedio;

  /// Null when nothing left the stock.
  final ClasseAbc? classe;

  /// The batch to open for this item: the one that expires first.
  Produto get principal => lotes.first;

  String get nome => principal.nome;

  /// The highest of the batches, so a purchase is never underestimated.
  double get custo => lotes.map((p) => p.custo).reduce(math.max);

  int get minimo => lotes.map((p) => p.minimo).reduce(math.max);

  double get valorConsumido => consumo * custo;

  double get valorDisponivel => disponivel * custo;

  /// Units per day while there was stock: days without any do not count,
  /// because nobody could take what was not there. Null without consumption.
  double? get consumoDiario =>
      consumo == 0 ? null : consumo / math.max(diasComEstoque, _diasMinimos);

  /// Whole days that the stock will last, or null when it cannot be told.
  int? get diasRestantes {
    if (disponivel == 0) return 0;
    final diario = consumoDiario;
    return diario == null ? null : (disponivel / diario).floor();
  }

  /// Units to buy to get through [dias] days and still have the minimum.
  int sugestaoDeCompra(int dias) {
    // The small number absorbs rounding errors such as 30.000000000000004.
    final necessario = ((consumoDiario ?? 0) * dias - 1e-9).ceil();
    return math.max(0, necessario + minimo - disponivel);
  }

  ItemPlanejado _comClasse(ClasseAbc classe) => ItemPlanejado._(
        lotes: lotes,
        disponivel: disponivel,
        consumo: consumo,
        diasComEstoque: diasComEstoque,
        saldoMedio: saldoMedio,
        classe: classe,
      );
}

/// Forecasts and indicators computed from the stock history.
class Planejamento {
  const Planejamento._({
    required this.agora,
    required this.inicio,
    required this.itens,
    required this.semanas,
    required this.riscos,
    required this.perdas,
  });

  /// Reads the [movimentacoes] of the last [janela] days, newest first.
  ///
  /// The list may be cut at some number of entries. The period then starts at
  /// the oldest entry, so missing history is never taken for days without
  /// consumption.
  factory Planejamento.calcular({
    required List<Produto> produtos,
    required List<Movimentacao> movimentacoes,
    required DateTime agora,
  }) {
    final limite = agora.subtract(const Duration(days: janela));
    final maisAntiga = movimentacoes.isEmpty ? agora : movimentacoes.last.data;
    final inicio = maisAntiga.isAfter(limite) ? maisAntiga : limite;
    final recentes =
        movimentacoes.where((m) => !m.data.isBefore(inicio)).toList();

    final grupos = <String, List<Produto>>{};
    final chaves = <String, String>{};
    for (final p in produtos) {
      final chave = p.codigo.isEmpty ? 'id:${p.id}' : 'codigo:${p.codigo}';
      grupos.putIfAbsent(chave, () => []).add(p);
      chaves[p.id!] = chave;
    }
    final porGrupo = <String, List<Movimentacao>>{};
    for (final m in recentes) {
      // The history of deleted products has nothing left to plan.
      if (chaves[m.produtoId] case final chave?) {
        porGrupo.putIfAbsent(chave, () => []).add(m);
      }
    }

    final itens = _classificar([
      for (final MapEntry(key: chave, value: lotes) in grupos.entries)
        _item(lotes, porGrupo[chave] ?? const [], inicio, agora),
    ]);

    final custos = {for (final p in produtos) p.id!: p.custo};
    return Planejamento._(
      agora: agora,
      inicio: inicio,
      itens: itens,
      semanas: _semanas(recentes, inicio, agora),
      riscos: [for (final i in itens) ..._riscos(i, agora)]
        ..sort((a, b) => b.valor.compareTo(a.valor)),
      perdas: recentes.where((m) => m.ehPerda).fold(
            0,
            (soma, m) => soma - m.quantidade * (custos[m.produtoId] ?? 0),
          ),
    );
  }

  /// Days of history that count. Older consumption says little about today.
  static const janela = 90;

  static const _semanasNoGrafico = 12;

  /// An item has to sit still for this long before it is called idle.
  static const _diasParado = 30;

  final DateTime agora;

  /// When the history that was used starts.
  final DateTime inicio;
  final List<ItemPlanejado> itens;

  /// Oldest first, ending today.
  final List<SemanaDeMovimento> semanas;

  /// Most expensive first.
  final List<RiscoDeVencimento> riscos;

  /// Cost of what broke or expired in the period.
  final double perdas;

  int get diasDeHistorico => (agora.difference(inicio).inHours / 24).round();

  double get valorConsumido => itens.fold(0, (s, i) => s + i.valorConsumido);

  /// How many times the stock was renewed in the period: the cost of what was
  /// used over the average cost of what was kept. Null without enough data.
  double? get giro {
    final medio = itens.fold(0.0, (s, i) => s + i.saldoMedio * i.custo);
    return medio <= 0 || valorConsumido == 0 ? null : valorConsumido / medio;
  }

  /// What to buy to get through [dias] days, what runs out first coming first.
  List<ItemPlanejado> paraComprar(int dias) {
    const nunca = 1 << 30;
    return itens.where((i) => i.sugestaoDeCompra(dias) > 0).toList()
      ..sort((a, b) {
        final prazo = (a.diasRestantes ?? nunca).compareTo(
          b.diasRestantes ?? nunca,
        );
        return prazo != 0
            ? prazo
            : b.valorConsumido.compareTo(a.valorConsumido);
      });
  }

  double custoDaCompra(int dias) =>
      itens.fold(0, (s, i) => s + i.sugestaoDeCompra(dias) * i.custo);

  /// Items in stock that nobody needed, the most expensive first.
  List<ItemPlanejado> get parados => itens
      .where(
        (i) =>
            i.disponivel > 0 &&
            i.consumo == 0 &&
            i.diasComEstoque >= _diasParado,
      )
      .toList()
    ..sort((a, b) => b.valorDisponivel.compareTo(a.valorDisponivel));

  static ItemPlanejado _item(
    List<Produto> lotes,
    List<Movimentacao> movimentacoes,
    DateTime inicio,
    DateTime agora,
  ) {
    const diaEmMs = Duration.millisecondsPerDay;
    double dias(DateTime de, DateTime ate) =>
        math.max(0, ate.difference(de).inMilliseconds) / diaEmMs;

    // Walks back from today's quantity, undoing one change at a time.
    var saldo = lotes.fold(0, (soma, p) => soma + p.quantidade);
    var fim = agora;
    var diasComEstoque = 0.0;
    var saldoVezesDias = 0.0;
    void recuar(DateTime ate) {
      final duracao = dias(ate, fim);
      if (saldo > 0) {
        diasComEstoque += duracao;
        saldoVezesDias += saldo * duracao;
      }
      fim = ate;
    }

    for (final m in movimentacoes) {
      recuar(m.data);
      saldo -= m.quantidade;
    }
    recuar(inicio);

    final periodo = dias(inicio, agora);
    return ItemPlanejado._(
      lotes: [...lotes]..sort(_porValidade),
      disponivel: lotes
          .where((p) => !p.isExpired(agora))
          .fold(0, (soma, p) => soma + p.quantidade),
      consumo: movimentacoes
          .where((m) => m.ehConsumo)
          .fold(0, (soma, m) => soma - m.quantidade),
      diasComEstoque: diasComEstoque,
      saldoMedio: periodo == 0 ? 0 : saldoVezesDias / periodo,
    );
  }

  static int _porValidade(Produto a, Produto b) {
    final nunca = DateTime(9999);
    return (a.validade ?? nunca).compareTo(b.validade ?? nunca);
  }

  static List<ItemPlanejado> _classificar(List<ItemPlanejado> itens) {
    final ordenados = [...itens]
      ..sort((a, b) => b.valorConsumido.compareTo(a.valorConsumido));
    final total = ordenados.fold(0.0, (s, i) => s + i.valorConsumido);
    var acumulado = 0.0;
    return [
      for (final item in ordenados)
        if (item.valorConsumido == 0)
          item
        else
          item._comClasse(
            () {
              final antes = acumulado / total;
              acumulado += item.valorConsumido;
              if (antes < 0.8) return ClasseAbc.a;
              return antes < 0.95 ? ClasseAbc.b : ClasseAbc.c;
            }(),
          ),
    ];
  }

  /// Uses the batches in the order they expire and reports what is left of each
  /// one on its last day.
  static List<RiscoDeVencimento> _riscos(ItemPlanejado item, DateTime agora) {
    final riscos = <RiscoDeVencimento>[];
    var usadas = 0;
    for (final lote in item.lotes) {
      final prazo = lote.diasParaVencer(agora);
      // Consumption further ahead than the history behind it is a guess.
      if (prazo == null || prazo > janela) break;
      if (prazo < 0 || lote.quantidade <= 0) continue;
      final ateVencer = ((item.consumoDiario ?? 0) * prazo).floor();
      final aproveitadas =
          (ateVencer - usadas).clamp(0, lote.quantidade).toInt();
      usadas += aproveitadas;
      if (aproveitadas < lote.quantidade) {
        riscos.add(RiscoDeVencimento(lote, lote.quantidade - aproveitadas));
      }
    }
    return riscos;
  }

  static List<SemanaDeMovimento> _semanas(
    List<Movimentacao> movimentacoes,
    DateTime inicio,
    DateTime agora,
  ) {
    final hoje = DateTime.utc(agora.year, agora.month, agora.day);
    int semanasAtras(DateTime data) =>
        hoje.difference(DateTime.utc(data.year, data.month, data.day)).inDays ~/
        7;

    final quantas = math.min(semanasAtras(inicio) + 1, _semanasNoGrafico);
    final entradas = List.filled(quantas, 0);
    final saidas = List.filled(quantas, 0);
    for (final m in movimentacoes) {
      final i = math.max(0, semanasAtras(m.data));
      if (i >= quantas) continue;
      if (m.tipo == TipoMovimentacao.entrada) entradas[i] += m.quantidade;
      if (m.tipo == TipoMovimentacao.saida) saidas[i] -= m.quantidade;
    }
    return [
      for (var i = quantas - 1; i >= 0; i--)
        SemanaDeMovimento(
          DateTime(agora.year, agora.month, agora.day - i * 7 - 6),
          entradas[i],
          saidas[i],
        ),
    ];
  }
}
