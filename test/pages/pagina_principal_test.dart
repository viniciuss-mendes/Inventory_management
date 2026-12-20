import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/espaco.dart';
import 'package:inventory_management/models/item_da_lista.dart';
import 'package:inventory_management/models/movimentacao.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

InMemoryProductRepository _estoque() => InMemoryProductRepository([
      const Produto(
        nome: 'Arroz',
        quantidade: 10,
        setor: 'Despensa',
        custo: 5,
      ),
      const Produto(
        nome: 'Feijão',
        quantidade: 2,
        minimo: 5,
        setor: 'Despensa',
        codigo: '789',
      ),
      Produto(
        nome: 'Leite',
        quantidade: 10,
        setor: 'Geladeira',
        validade: DateTime(2020),
      ),
    ]);

void main() {
  Future<void> abrir(
    WidgetTester tester, {
    String? aba,
    AppUser usuario = ana,
    Espaco? espaco,
    InMemoryProductRepository? products,
    InMemoryListaRepository? lista,
    List<String>? exportados,
  }) async {
    await pumpApp(
      tester,
      home: principal(usuario: usuario, espaco: espaco),
      products: products ?? _estoque(),
      lista: lista,
      compartilhar: (_, conteudo) async => exportados?.add(conteudo),
    );
    if (aba != null) await tester.tocar(find.text(aba).last);
  }

  Future<void> voltar(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  group('first tab', () {
    testWidgets('says what needs attention', (tester) async {
      await abrir(tester);

      expect(find.text('Olá, Ana'), findsOneWidget);
      expect(find.text('1 acabando e 1 para vencer'), findsOneWidget);
      expect(find.textContaining('50,00'), findsOneWidget);

      await tester.tocar(find.text('Para repor'));
      expect(find.text('Feijão'), findsOneWidget);
      expect(find.text('Arroz'), findsNothing);
    });

    testWidgets('a new space invites to add the first item', (tester) async {
      await abrir(tester, products: InMemoryProductRepository());

      await tester.tocar(find.text('Cadastrar o primeiro'));
      expect(find.text('Adicionar itens'), findsOneWidget);
    });

    testWidgets('back returns to it from any tab', (tester) async {
      await abrir(tester, aba: 'Conta');
      await voltar(tester);
      expect(find.text('Olá, Ana'), findsOneWidget);

      await tester.tocar(find.byTooltip('Alertas'));
      expect(find.text('Vencido (1)'), findsOneWidget);
      expect(find.text('Acabando (1)'), findsOneWidget);
      expect(find.text('Arroz'), findsNothing);
      await tester.tocar(find.byType(BackButton));
      expect(find.text('Olá, Ana'), findsOneWidget);
    });
  });

  group('items', () {
    testWidgets('search ignores accents and matches barcodes', (tester) async {
      await abrir(tester, aba: 'Itens');

      for (final busca in ['feijao', '789']) {
        await tester.preencher({'campo-busca': busca});
        expect(find.text('Feijão'), findsOneWidget);
        expect(find.text('Arroz'), findsNothing);
      }

      await tester.preencher({'campo-busca': 'nada'});
      await tester.tocar(find.text('Limpar filtros'));
      expect(find.text('Arroz'), findsOneWidget);
    });

    testWidgets('filters by place and sorts by quantity', (tester) async {
      await abrir(tester, aba: 'Itens');
      await tester.tocar(find.byTooltip('Ordenar'));
      await tester.tocar(find.text('Menor quantidade'));
      expect(
        tester.getTopLeft(find.text('Feijão')).dx,
        lessThan(tester.getTopLeft(find.text('Arroz')).dx),
      );

      await tester.tocar(find.byTooltip('Filtrar por lugar'));
      await tester.tocar(find.text('Geladeira').last);
      expect(find.text('Leite'), findsOneWidget);
      expect(find.text('Arroz'), findsNothing);
    });

    testWidgets('one tap takes a unit, and can be undone', (tester) async {
      final products = _estoque();
      await abrir(tester, aba: 'Itens', products: products);

      await tester.tocar(find.byTooltip('Usar 1 de Arroz'));
      expect(products.items.first.quantidade, 9);
      expect(products.historico.first.motivo, 'Consumo');

      await tester.tocar(find.text('Desfazer'));
      expect(products.items.first.quantidade, 10);
    });
  });

  group('shopping', () {
    testWidgets('writes, ticks and stores what was missing', (tester) async {
      final products = _estoque();
      final lista = InMemoryListaRepository();
      await abrir(tester, aba: 'Compras', products: products, lista: lista);

      // Typed by hand, but recognized as something that is already kept.
      await tester.preencher({'campo-lista': 'feijao'});
      await tester.tocar(find.byTooltip('Adicionar à lista'));
      expect(lista.itens.single.produtoId, 'p1');

      await tester.tocar(find.byType(Checkbox));
      await tester.tocar(find.text('Guardar 1 comprado'));

      expect(lista.itens, isEmpty);
      expect(products.items[1].quantidade, 3);
      expect(products.historico.single.motivo, 'Compra');
    });

    testWidgets('suggestions go to the list only once', (tester) async {
      final lista = InMemoryListaRepository();
      await abrir(tester, aba: 'Compras', lista: lista);

      await tester.tocar(find.byTooltip('Pôr Feijão na lista'));
      expect(lista.itens.single.quantidade, 3);
      expect(find.byTooltip('Feijão já está na lista'), findsOneWidget);
    });

    testWidgets('what someone else adds shows up', (tester) async {
      final lista = InMemoryListaRepository();
      await abrir(tester, aba: 'Compras', lista: lista);
      expect(find.textContaining('A lista está vazia'), findsOneWidget);

      await lista.adicionar(
        const [ItemDaLista(id: '', nome: 'Pão')],
        autor: bia,
      );
      await tester.pumpAndSettle();

      expect(find.text('Pão'), findsOneWidget);
      expect(find.text('Bia Reis'), findsOneWidget);
    });
  });

  group('analyses', () {
    testWidgets('explain themselves before there is any history',
        (tester) async {
      await abrir(tester, aba: 'Análises');
      expect(find.text('Ainda não há o que analisar'), findsOneWidget);
    });

    testWidgets('add up what was used and wasted', (tester) async {
      final products = _estoque();
      await abrir(tester, aba: 'Análises', products: products);
      for (final (quantidade, motivo, quem) in [
        (3, 'Consumo', ana),
        (1, 'Estragou', bia),
      ]) {
        await products.move(
          produtoId: 'p0',
          tipo: TipoMovimentacao.saida,
          quantidade: quantidade,
          motivo: motivo,
          autor: quem,
        );
      }
      await tester.pumpAndSettle();

      expect(find.textContaining('15,00'), findsWidgets);
      expect(find.textContaining('25,0% do que saiu'), findsOneWidget);
      expect(find.text('Mais usados em 30 dias'), findsOneWidget);
      expect(find.text('Quem mais registra'), findsOneWidget);
    });
  });

  testWidgets('exports the stock', (tester) async {
    final exportados = <String>[];
    await abrir(tester, aba: 'Conta', exportados: exportados);

    await tester.tocar(find.text('Exportar itens'));

    expect(exportados.single, contains('Feijão'));
  });

  testWidgets('the theme changes at once', (tester) async {
    await abrir(tester, aba: 'Conta');
    Brightness tema() =>
        Theme.of(tester.element(find.text('Aparência'))).brightness;

    await tester.tocar(find.text('Escuro'));
    expect(tema(), Brightness.dark);
    await tester.tocar(find.text('Claro'));
    expect(tema(), Brightness.light);
  });

  testWidgets('a shop uses the words of a shop', (tester) async {
    await abrir(tester, espaco: loja, aba: 'Produtos');

    expect(find.byTooltip('Filtrar por setor'), findsOneWidget);
    await tester.tocar(find.text('Conta'));
    expect(find.text('Equipe'), findsOneWidget);
  });
}
