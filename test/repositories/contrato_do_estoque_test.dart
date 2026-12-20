import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/movimentacao.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/repositories/product_repository.dart';

import '../helpers/fakes.dart';

/// What every screen counts on. Running it against both implementations is what
/// makes the in-memory one a fair stand-in, in the demo and in the tests.
void main() {
  final implementacoes = <String, ProductRepository Function()>{
    'Firestore': () => FirestoreProductRepository(
          'e1',
          firestore: FakeFirebaseFirestore(),
        ),
    'memory': InMemoryProductRepository.new,
  };

  for (final MapEntry(key: nome, value: criar) in implementacoes.entries) {
    group('stock in $nome', () {
      late ProductRepository estoque;
      setUp(() => estoque = criar());

      Future<Produto> cadastrar(String nome, {int quantidade = 10}) async {
        await estoque.add(
          Produto(nome: nome, quantidade: quantidade, setor: 'Geral', lote: 4),
          autor: ana,
        );
        // The fake Firestore does not wait for the writes of a transaction.
        await pumpEventQueue();
        final todos = await estoque.watchAll().first;
        return todos.firstWhere((p) => p.nome == nome);
      }

      Future<void> mover(
        String id,
        TipoMovimentacao tipo,
        int quantidade,
      ) async {
        await estoque.move(
          produtoId: id,
          tipo: tipo,
          quantidade: quantidade,
          motivo: 'Motivo',
          autor: ana,
        );
        await pumpEventQueue();
      }

      Future<int?> quantidadeDe(String id) async =>
          (await estoque.watchById(id).first)?.quantidade;

      test('a new product starts its history', () async {
        final produto = await cadastrar('Arroz');

        final registro = (await estoque.watchMovements().first).single;
        expect(registro.produtoId, produto.id);
        expect(registro.tipo, TipoMovimentacao.ajuste);
        expect(registro.motivo, Movimentacao.motivoInicial);
        expect(registro.saldo, 10);
      });

      test('entries, exits and counts change the quantity', () async {
        final id = (await cadastrar('Arroz')).id!;

        await mover(id, TipoMovimentacao.entrada, 5);
        expect(await quantidadeDe(id), 15);
        await mover(id, TipoMovimentacao.saida, 8);
        expect(await quantidadeDe(id), 7);
        await mover(id, TipoMovimentacao.ajuste, 9);
        expect(await quantidadeDe(id), 9);

        final historico = await estoque.watchMovements().first;
        expect(historico.map((m) => m.quantidade).toSet(), {10, 5, -8, 2});
      });

      test('refuses an exit that is too big, leaving no trace', () async {
        final id = (await cadastrar('Arroz')).id!;

        await expectLater(
          mover(id, TipoMovimentacao.saida, 11),
          throwsA(
            isA<EstoqueInsuficienteException>()
                .having((e) => e.disponivel, 'disponivel', 10),
          ),
        );
        expect(await quantidadeDe(id), 10);
        expect(await estoque.watchMovements().first, hasLength(1));
      });

      test('editing never changes the quantity', () async {
        final id = (await cadastrar('Arroz')).id!;

        await estoque.update(
          Produto(id: id, nome: 'Feijão', quantidade: 999, setor: 'Outro'),
        );
        await pumpEventQueue();

        final salvo = await estoque.watchById(id).first;
        expect(salvo?.nome, 'Feijão');
        expect(salvo?.lote, isNull);
        expect(salvo?.quantidade, 10);
      });

      test('a deleted product keeps its history to itself', () async {
        final apagado = await cadastrar('Arroz');
        await cadastrar('Feijão');
        await estoque.delete(apagado.id!);
        await pumpEventQueue();
        final novo = await cadastrar('Milho');

        expect(await estoque.watchById(apagado.id!).first, isNull);
        expect(await estoque.watchMovements().first, hasLength(3));
        final doNovo = await estoque.watchMovements(produtoId: novo.id).first;
        expect(doNovo.single.produtoNome, 'Milho');
        await expectLater(
          mover(apagado.id!, TipoMovimentacao.entrada, 1),
          throwsA(isA<ProdutoInexistenteException>()),
        );
      });

      test('the history can be limited', () async {
        final id = (await cadastrar('Arroz')).id!;
        await mover(id, TipoMovimentacao.entrada, 1);

        expect(await estoque.watchMovements(limit: 1).first, hasLength(1));
      });
    });
  }
}
