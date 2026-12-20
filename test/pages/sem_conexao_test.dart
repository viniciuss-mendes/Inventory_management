import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/movimentacao.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/pages/pagina_formulario_produto.dart';
import 'package:inventory_management/pages/pagina_principal.dart';
import 'package:inventory_management/pages/pagina_produto.dart';
import 'package:inventory_management/repositories/sem_conexao_exception.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

/// Reads keep working from the cache and every change fails, which is what the
/// Firestore repository does without a connection.
class _EstoqueSemRede extends InMemoryProductRepository {
  _EstoqueSemRede(super.products);

  bool conectado = false;

  Future<void> _exigirRede() async {
    if (!conectado) throw const SemConexaoException();
  }

  @override
  Future<void> add(Produto produto, {required AppUser autor}) async {
    await _exigirRede();
    await super.add(produto, autor: autor);
  }

  @override
  Future<void> update(Produto produto) async {
    await _exigirRede();
    await super.update(produto);
  }

  @override
  Future<void> delete(String id) async {
    await _exigirRede();
    await super.delete(id);
  }

  @override
  Future<void> move({
    required String produtoId,
    required TipoMovimentacao tipo,
    required int quantidade,
    required String motivo,
    required AppUser autor,
  }) async {
    await _exigirRede();
    await super.move(
      produtoId: produtoId,
      tipo: tipo,
      quantidade: quantidade,
      motivo: motivo,
      autor: autor,
    );
  }
}

class _EstoqueQueCarregaDepois extends InMemoryProductRepository {
  final carga = StreamController<List<Produto>>();

  @override
  Stream<List<Produto>> watchAll() => carga.stream;
}

void main() {
  const arroz = Produto(nome: 'Arroz', quantidade: 10, setor: 'Alimentos');

  testWidgets('an exit keeps the form, and a retry records it once',
      (tester) async {
    final estoque = _EstoqueSemRede([arroz]);
    await pumpApp(
      tester,
      home: const PaginaProduto(produtoId: 'p0', usuario: ana),
      products: estoque,
    );

    await tester.tocar(find.text('Saída'));
    await tester.enterText(find.byKey(const Key('campo-movimentacao')), '4');
    await tester.pumpAndSettle();
    await tester.tocar(find.text('Confirmar'));
    expect(
      find.text('Não foi possível registrar. Verifique sua conexão.'),
      findsOneWidget,
    );
    expect(estoque.items.single.quantidade, 10);
    expect(estoque.historico, isEmpty);

    estoque.conectado = true;
    await tester.tocar(find.text('Confirmar'));
    expect(estoque.items.single.quantidade, 6);
    expect(estoque.historico, hasLength(1));
  });

  testWidgets('a new product stays in the form until it can be saved',
      (tester) async {
    final estoque = _EstoqueSemRede([]);
    await pumpApp(
      tester,
      home: const PaginaFormularioProduto(usuario: ana),
      products: estoque,
    );
    await tester.enterText(find.byKey(const Key('campo-nome')), 'Martelo');
    await tester.enterText(find.byKey(const Key('campo-setor')), 'Ferramentas');
    await tester.enterText(find.byKey(const Key('campo-quantidade')), '3');
    await tester.tocar(find.text('Cadastrar produto'));

    expect(
      find.text('Não foi possível salvar. Verifique sua conexão.'),
      findsOneWidget,
    );
    expect(find.text('Martelo'), findsOneWidget);
    expect(estoque.items, isEmpty);
  });

  testWidgets('a failed deletion keeps the product open', (tester) async {
    final estoque = _EstoqueSemRede([arroz]);
    await pumpApp(
      tester,
      home: PaginaProduto(produtoId: 'p0', usuario: anaAdmin),
      products: estoque,
    );
    await tester.tocar(find.byTooltip('Excluir'));
    await tester.tocar(find.text('Excluir'));

    expect(find.text('Não foi possível excluir.'), findsOneWidget);
    expect(find.text('Arroz'), findsOneWidget);
  });

  testWidgets('the app recovers by itself when the stock finally loads',
      (tester) async {
    final estoque = _EstoqueQueCarregaDepois();
    estoque.carga.addError(const SemConexaoException());
    await pumpApp(
      tester,
      home: const PaginaPrincipal(usuario: ana),
      products: estoque,
    );
    expect(find.text('Não foi possível carregar'), findsOneWidget);

    estoque.carga.add([arroz]);
    await tester.pumpAndSettle();
    expect(find.text('10 unidades'), findsOneWidget);
  });

  testWidgets('a failed export is reported', (tester) async {
    await pumpApp(
      tester,
      home: const PaginaPrincipal(usuario: ana),
      products: InMemoryProductRepository([arroz]),
      compartilhar: (_, __) async => throw Exception('no app to share with'),
    );
    await tester.tocar(find.text('Exportar'));

    expect(find.text('Não foi possível exportar.'), findsOneWidget);
  });
}
