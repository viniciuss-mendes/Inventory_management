import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/demo/dados_demo.dart';
import 'package:inventory_management/models/analise.dart';
import 'package:inventory_management/models/movimentacao.dart';
import 'package:inventory_management/models/planejamento.dart';
import 'package:inventory_management/models/produto.dart';

void main() {
  // Early in the day, so today's entries would still be in the future.
  for (final agora in [DateTime(2026, 3, 10, 7), DateTime(2027, 1, 1, 23)]) {
    for (final (nome, gerar) in [
      ('shop', gerarMercadoDemo),
      ('home', gerarCasaDemo),
    ]) {
      group('demo $nome at $agora', () {
        final dados = gerar(agora);

        test('every balance follows from the one before', () {
          for (final p in dados.produtos) {
            var saldo = 0;
            final historico =
                dados.historico.where((m) => m.produtoId == p.id).toList();
            for (final m in historico.reversed) {
              saldo += m.quantidade;
              expect(m.saldo, saldo, reason: p.nome);
              expect(saldo, greaterThanOrEqualTo(0), reason: p.nome);
            }
            expect(saldo, p.quantidade, reason: p.nome);
            expect(historico.last.motivo, Movimentacao.motivoInicial);
          }
        });

        test('is sorted and never in the future', () {
          for (var i = 0; i < dados.historico.length; i++) {
            final data = dados.historico[i].data;
            expect(data.isAfter(agora), isFalse);
            if (i > 0) {
              expect(data.isAfter(dados.historico[i - 1].data), isFalse);
            }
          }
        });

        test('shows every status and every section of the plan', () {
          expect(
            dados.produtos.map((p) => p.situacao(agora)).toSet(),
            SituacaoProduto.values.toSet(),
          );
          final plano = Planejamento.calcular(
            produtos: dados.produtos,
            movimentacoes: dados.historico,
            agora: agora,
          );
          expect(plano.paraComprar(30), isNotEmpty);
          expect(plano.riscos, isNotEmpty);
          expect(plano.parados, isNotEmpty);
          expect(plano.giro, greaterThan(0));
        });

        test('gives the analyses something to show', () {
          for (final dias in [7, 30, 90]) {
            final analise = Analise.calcular(
              produtos: dados.produtos,
              movimentacoes: dados.historico,
              agora: agora,
              dias: dias,
            );
            expect(analise.consumido, greaterThan(0));
            expect(analise.porPessoa.length, greaterThan(1));
            expect(analise.validades.any((d) => d.produtos.isNotEmpty), isTrue);
          }
        });
      });
    }
  }
}
