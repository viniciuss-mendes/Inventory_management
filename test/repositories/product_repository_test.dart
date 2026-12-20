import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/movimentacao.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/models/unidade.dart';
import 'package:inventory_management/repositories/product_repository.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirestoreProductRepository repository;
  late CollectionReference<Map<String, dynamic>> produtos;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = FirestoreProductRepository(
      'e1',
      diasDeAviso: 7,
      firestore: firestore,
    );
    produtos = firestore.collection('espacos/e1/produtos');
  });

  final arroz = Produto(
    nome: 'Arroz',
    quantidade: 40,
    setor: 'Alimentos',
    codigo: '789',
    minimo: 5,
    custo: 4.5,
    lote: 12,
    validade: DateTime(2026, 12, 10),
    unidade: Unidade.pacote,
    imagem: 'arroz',
  );

  Future<Produto> cadastrar() async {
    await repository.add(arroz, autor: ana);
    // The fake does not wait for the writes of a transaction.
    await pumpEventQueue();
    return (await repository.watchAll().first).single;
  }

  test('starts empty', () async {
    expect(await repository.watchAll().first, isEmpty);
    expect(await repository.watchById('missing').first, isNull);
  });

  test('add stores the product and its first history entry', () async {
    final produto = await cadastrar();

    expect(produto.nome, 'Arroz');
    expect(produto.codigo, '789');
    expect(produto.custo, 4.5);
    expect(produto.validade, DateTime(2026, 12, 10));
    expect(produto.fabricacao, isNull);
    expect(produto.unidade, Unidade.pacote);
    expect(produto.imagem, 'arroz');
    expect(produto.diasDeAviso, 7);

    final doc = await produtos.doc(produto.id).get();
    final registro = (await repository.watchMovements().first).single;
    expect(doc.data(), isNot(contains('fabricacao')));
    expect(doc['ultimaMovimentacao'], registro.id);
    expect(registro.saldo, 40);
    expect(registro.usuarioNome, 'Ana Lima');
    expect(registro.valor, 180);
  });

  test('move changes the quantity and records it', () async {
    final produto = await cadastrar();

    await repository.move(
      produtoId: produto.id!,
      tipo: TipoMovimentacao.saida,
      quantidade: 15,
      motivo: 'Venda',
      autor: ana,
    );
    await pumpEventQueue();

    expect((await repository.watchById(produto.id!).first)?.quantidade, 25);
    final saida = (await repository.watchMovements(produtoId: produto.id).first)
        .firstWhere((m) => m.tipo == TipoMovimentacao.saida);
    expect(saida.quantidade, -15);
    expect(saida.saldo, 25);
    expect(saida.motivo, 'Venda');
  });

  test('a move that does not fit changes nothing', () async {
    final produto = await cadastrar();

    await expectLater(
      repository.move(
        produtoId: produto.id!,
        tipo: TipoMovimentacao.saida,
        quantidade: 41,
        motivo: 'Venda',
        autor: ana,
      ),
      throwsA(isA<EstoqueInsuficienteException>()),
    );

    expect((await repository.watchById(produto.id!).first)?.quantidade, 40);
    expect(await repository.watchMovements().first, hasLength(1));
  });

  test('moving a deleted product is reported', () async {
    await expectLater(
      repository.move(
        produtoId: 'missing',
        tipo: TipoMovimentacao.entrada,
        quantidade: 1,
        motivo: 'Compra',
        autor: ana,
      ),
      throwsA(isA<ProdutoInexistenteException>()),
    );
  });

  test('update clears removed fields and leaves the quantity alone', () async {
    final produto = await cadastrar();

    await repository.update(
      Produto(
        id: produto.id,
        nome: 'Arroz integral',
        quantidade: 999,
        setor: 'Grãos',
      ),
    );
    await pumpEventQueue();

    final salvo = await repository.watchById(produto.id!).first;
    expect(salvo?.nome, 'Arroz integral');
    expect(salvo?.validade, isNull);
    expect(salvo?.lote, isNull);
    expect(salvo?.quantidade, 40);
  });

  test('each space has its own stock', () async {
    await cadastrar();
    final outro = FirestoreProductRepository('e2', firestore: firestore);

    expect(await outro.watchAll().first, isEmpty);
    expect(await outro.watchMovements().first, isEmpty);
  });

  test('delete removes the product and keeps its history', () async {
    final produto = await cadastrar();

    await repository.delete(produto.id!);
    await pumpEventQueue();

    expect(await repository.watchAll().first, isEmpty);
    expect(await repository.watchMovements().first, hasLength(1));
  });

  test('reads documents without the newer fields', () async {
    await produtos.add({
      'nome': 'Feijão',
      'setor': 'Alimentos',
      'lote': 3,
      'quantidade': 9,
      'fabricacao': Timestamp.fromDate(DateTime(2025, 5, 1)),
      'validade': Timestamp.fromDate(DateTime(2026, 5, 1)),
    });

    final produto = (await repository.watchAll().first).single;

    expect(produto.nome, 'Feijão');
    expect(produto.fabricacao, DateTime(2025, 5, 1));
    expect(produto.minimo, 0);
    expect(produto.unidade, Unidade.un);
  });
}
