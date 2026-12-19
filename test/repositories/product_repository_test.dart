import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/repositories/product_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirestoreProductRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = FirestoreProductRepository(firestore: firestore);
  });

  test('starts empty', () async {
    expect(await repository.watchAll().first, isEmpty);
  });

  test('add stores a product that watchAll then returns', () async {
    await repository.add(
      Produto(
        nome: 'Arroz',
        quantidade: 40,
        setor: 'Alimentos',
        lote: 12,
        fabricacao: DateTime(2026, 1, 10),
        validade: DateTime(2026, 12, 10),
      ),
    );

    final produtos = await repository.watchAll().first;

    expect(produtos, hasLength(1));
    expect(produtos.single.nome, 'Arroz');
    expect(produtos.single.quantidade, 40);
    expect(produtos.single.validade, DateTime(2026, 12, 10));
    expect(produtos.single.id, isNotNull);
  });

  test('reads documents written by older versions of the app', () async {
    await firestore.collection('estoque').add({
      'nome': 'Feijão',
      'setor': 'Alimentos',
      'lote': 3,
      'quantidade': 9,
      'fabricacao': Timestamp.fromDate(DateTime(2025, 5, 1)),
      'validade': Timestamp.fromDate(DateTime(2026, 5, 1)),
    });

    final produtos = await repository.watchAll().first;

    expect(produtos.single.nome, 'Feijão');
    expect(produtos.single.fabricacao, DateTime(2025, 5, 1));
  });
}
