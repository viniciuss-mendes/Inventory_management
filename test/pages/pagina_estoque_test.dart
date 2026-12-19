import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/pages/pagina_adicionar_produto.dart';
import 'package:inventory_management/pages/pagina_estoque.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

Produto _produto({required String nome, required DateTime validade}) {
  return Produto(
    nome: nome,
    quantidade: 10,
    setor: 'Alimentos',
    lote: 5,
    fabricacao: DateTime(2020, 1, 1),
    validade: validade,
  );
}

void main() {
  group('PaginaEstoque', () {
    testWidgets('shows a message when the stock is empty', (tester) async {
      await pumpApp(tester, const PaginaEstoque());

      expect(find.text('Nada por aqui ainda'), findsOneWidget);
    });

    testWidgets('lists products and flags expired ones', (tester) async {
      final products = InMemoryProductRepository([
        _produto(nome: 'Arroz', validade: DateTime(2999, 1, 1)),
        _produto(nome: 'Leite', validade: DateTime(2020, 6, 1)),
      ]);
      await pumpApp(tester, const PaginaEstoque(), products: products);

      expect(find.text('Arroz'), findsOneWidget);
      expect(find.text('Leite'), findsOneWidget);
      expect(find.text('01/06/2020 (vencido)'), findsOneWidget);
      expect(find.textContaining('(vencido)'), findsOneWidget);
    });

    testWidgets('the add button opens the product form', (tester) async {
      await pumpApp(tester, const PaginaEstoque());

      await tester.tap(find.byTooltip('Adicionar produto'));
      await tester.pumpAndSettle();

      expect(find.byType(PaginaAdicionarProduto), findsOneWidget);
    });
  });

  group('PaginaAdicionarProduto', () {
    Future<void> escolherData(WidgetTester tester, String campo) async {
      await tester.tap(find.byKey(Key(campo)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    testWidgets('requires every field', (tester) async {
      final products = InMemoryProductRepository();
      await pumpApp(tester, const PaginaAdicionarProduto(), products: products);

      await tester.tap(find.text('Adicionar'));
      await tester.pumpAndSettle();

      expect(find.text('Digite o nome'), findsOneWidget);
      expect(find.text('Digite o setor do produto'), findsOneWidget);
      expect(find.text('Digite o lote do produto'), findsOneWidget);
      expect(find.text('Digite a quantidade do produto'), findsOneWidget);
      expect(find.text('Informe a data de fabricação'), findsOneWidget);
      expect(find.text('Informe a data de validade'), findsOneWidget);
      expect(products.items, isEmpty);
    });

    testWidgets('saves the product when the form is valid', (tester) async {
      final products = InMemoryProductRepository();
      await pumpApp(tester, const PaginaAdicionarProduto(), products: products);

      await tester.enterText(find.byKey(const Key('campo-nome')), 'Arroz');
      await tester.enterText(find.byKey(const Key('campo-setor')), 'Alimentos');
      await tester.enterText(find.byKey(const Key('campo-lote')), '12');
      await tester.enterText(find.byKey(const Key('campo-quantidade')), '40');
      await escolherData(tester, 'campo-fabricacao');
      await escolherData(tester, 'campo-validade');

      await tester.tap(find.text('Adicionar'));
      await tester.pumpAndSettle();

      expect(find.text('Registro efetuado'), findsOneWidget);
      expect(products.items, hasLength(1));
      expect(products.items.single.nome, 'Arroz');
      expect(products.items.single.lote, 12);
      expect(products.items.single.quantidade, 40);
    });
  });
}
