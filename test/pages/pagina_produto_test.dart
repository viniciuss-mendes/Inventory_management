import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/espaco.dart';
import 'package:inventory_management/models/movimentacao.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/models/unidade.dart';
import 'package:inventory_management/pages/pagina_formulario_produto.dart';
import 'package:inventory_management/pages/pagina_produto.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

void main() {
  InMemoryProductRepository estoque() => InMemoryProductRepository([
        const Produto(nome: 'Arroz', quantidade: 10, setor: 'Alimentos'),
      ]);

  group('PaginaProduto', () {
    Future<InMemoryProductRepository> abrir(
      WidgetTester tester, {
      AppUser usuario = ana,
      Espaco? espaco,
    }) async {
      final products = estoque();
      await pumpApp(
        tester,
        home: naSessao(
          (s) => PaginaProduto(produtoId: 'p0', sessao: s),
          usuario: usuario,
          espaco: espaco ?? loja,
        ),
        products: products,
      );
      return products;
    }

    Future<void> informar(WidgetTester tester, String quantidade) async {
      await tester.enterText(
        find.byKey(const Key('campo-movimentacao')),
        quantidade,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('records an exit with its reason', (tester) async {
      final products = await abrir(tester);

      await tester.tocar(find.text('Saída'));
      await informar(tester, '4');
      await tester.tocar(find.text('Perda ou avaria'));
      expect(find.text('De 10 para 6 un'), findsOneWidget);
      await tester.tocar(find.text('Confirmar'));

      expect(products.items.single.quantidade, 6);
      final registro = products.historico.single;
      expect(registro.tipo, TipoMovimentacao.saida);
      expect(registro.quantidade, -4);
      expect(registro.motivo, 'Perda ou avaria');
      expect(registro.usuarioNome, 'Ana Lima');
    });

    testWidgets('does not let more units out than there are', (tester) async {
      final products = await abrir(tester);

      await tester.tocar(find.text('Saída'));
      await informar(tester, '11');

      expect(find.text('Só há 10'), findsOneWidget);
      await tester.tocar(find.text('Confirmar'));
      expect(products.historico, isEmpty);
    });

    testWidgets('explains when someone else took the units meanwhile',
        (tester) async {
      final products = await abrir(tester);
      await tester.tocar(find.text('Saída'));
      await informar(tester, '8');

      await products.move(
        produtoId: 'p0',
        tipo: TipoMovimentacao.saida,
        quantidade: 5,
        motivo: 'Venda',
        autor: ana,
      );
      await tester.tocar(find.text('Confirmar'));

      expect(find.text('Só há 5 un.'), findsOneWidget);
      expect(products.items.single.quantidade, 5);
    });

    testWidgets('explains when the product was deleted meanwhile',
        (tester) async {
      final products = await abrir(tester);
      await tester.tocar(find.text('Saída'));

      await products.delete('p0');
      await tester.tocar(find.text('Confirmar'));

      expect(find.text('Este item foi excluído.'), findsOneWidget);
    });

    testWidgets('a physical count sets the total', (tester) async {
      final products = await abrir(tester);

      await tester.tocar(find.text('Corrigir a quantidade'));
      await informar(tester, '7');
      await tester.tocar(find.text('Confirmar'));

      expect(products.items.single.quantidade, 7);
      expect(products.historico.single.quantidade, -3);
    });

    testWidgets('a home talks about using things, not about selling them',
        (tester) async {
      await abrir(tester, espaco: casa);

      expect(find.text('Em casa'), findsOneWidget);
      await tester.tocar(find.text('Usar'));
      expect(find.text('Estragou'), findsOneWidget);
      expect(find.text('Venda'), findsNothing);
    });

    testWidgets('only those who manage the space delete, after confirming',
        (tester) async {
      await abrir(tester, usuario: bia, espaco: casa);
      expect(find.byTooltip('Excluir'), findsNothing);
      await tester.pumpWidget(const SizedBox());

      final products = await abrir(tester);
      await tester.tocar(find.byTooltip('Excluir'));
      await tester.tocar(find.text('Cancelar'));
      expect(products.items, hasLength(1));

      await tester.tocar(find.byTooltip('Excluir'));
      await tester.tocar(find.text('Excluir'));
      expect(products.items, isEmpty);
    });
  });

  group('PaginaFormularioProduto', () {
    Future<void> digitar(WidgetTester tester, String campo, String texto) =>
        tester.enterText(find.byKey(Key(campo)), texto);

    testWidgets('only asks for the essential fields', (tester) async {
      final products = InMemoryProductRepository();
      await pumpApp(
        tester,
        home: naSessao((s) => PaginaFormularioProduto(sessao: s)),
        products: products,
      );

      await tester.tocar(find.text('Cadastrar item'));
      expect(find.text('Digite o nome'), findsOneWidget);
      expect(find.text('Preencha este campo'), findsOneWidget);
      expect(find.text('Digite a quantidade'), findsOneWidget);
      expect(products.items, isEmpty);

      await digitar(tester, 'campo-nome', 'Martelo');
      await digitar(tester, 'campo-setor', 'Ferramentas');
      await digitar(tester, 'campo-quantidade', '3');
      await tester.tocar(find.text('Cadastrar item'));

      expect(products.items.single.nome, 'Martelo');
      expect(products.items.single.validade, isNull);
      expect(products.historico, hasLength(1));
    });

    testWidgets('saves every field', (tester) async {
      final products = InMemoryProductRepository();
      await pumpApp(
        tester,
        home: naSessao(
          (s) => PaginaFormularioProduto(
            sessao: s,
            modelo: const Produto(
              nome: '',
              quantidade: 0,
              setor: '',
              codigo: '789',
            ),
            setores: const ['Alimentos'],
          ),
        ),
        products: products,
      );

      await digitar(tester, 'campo-nome', 'Arroz');
      await tester.tocar(find.text('Alimentos'));
      await tester.tocar(find.byKey(const Key('campo-unidade')));
      await tester.tocar(find.text('Pacote (pct)').last);
      await tester.tocar(find.text('Trocar imagem'));
      await tester.tocar(find.bySemanticsLabel('Arroz'));
      await digitar(tester, 'campo-quantidade', '40');
      await digitar(tester, 'campo-minimo', '5');
      await digitar(tester, 'campo-custo', '1.234,50');
      await digitar(tester, 'campo-lote', '12');
      await tester.tocar(find.byKey(const Key('campo-validade')));
      await tester.tocar(find.text('OK'));
      await tester.tocar(find.text('Cadastrar item'));

      final salvo = products.items.single;
      expect(salvo.setor, 'Alimentos');
      expect(salvo.unidade, Unidade.pacote);
      expect(salvo.imagem, 'arroz');
      expect(salvo.codigo, '789');
      expect(salvo.minimo, 5);
      expect(salvo.custo, 1234.5);
      expect(salvo.lote, 12);
      expect(salvo.diasParaVencer(DateTime.now()), 0);
    });

    testWidgets('editing keeps the quantity out of the form', (tester) async {
      final products = estoque();
      await pumpApp(
        tester,
        home: naSessao(
          (s) => PaginaFormularioProduto(
            sessao: s,
            produto: products.items.single,
          ),
        ),
        products: products,
      );

      expect(find.byKey(const Key('campo-quantidade')), findsNothing);
      await digitar(tester, 'campo-nome', 'Arroz integral');
      await digitar(tester, 'campo-custo', 'abc');
      await tester.tocar(find.text('Salvar alterações'));
      expect(find.text('Valor inválido. Exemplo: 12,50'), findsOneWidget);

      await digitar(tester, 'campo-custo', '');
      await tester.tocar(find.text('Salvar alterações'));
      expect(products.items.single.nome, 'Arroz integral');
      expect(products.items.single.quantidade, 10);
    });
  });
}
