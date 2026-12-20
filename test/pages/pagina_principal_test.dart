import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/models/user_role.dart';
import 'package:inventory_management/pages/pagina_funcionarios.dart';
import 'package:inventory_management/pages/pagina_principal.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

Produto _produto(
  String nome, {
  int quantidade = 10,
  int minimo = 0,
  double custo = 0,
  String setor = 'Alimentos',
  String codigo = '',
  DateTime? validade,
}) {
  return Produto(
    nome: nome,
    quantidade: quantidade,
    minimo: minimo,
    custo: custo,
    setor: setor,
    codigo: codigo,
    validade: validade,
  );
}

InMemoryProductRepository _estoque() => InMemoryProductRepository([
      _produto('Arroz', custo: 5),
      _produto('Feijão', quantidade: 2, minimo: 5, codigo: '789'),
      _produto('Leite', validade: DateTime(2020), setor: 'Laticínios'),
    ]);

void main() {
  Future<void> abrir(
    WidgetTester tester, {
    AppUser usuario = ana,
    InMemoryProductRepository? products,
    InMemoryUserRepository? users,
    List<String>? exportados,
  }) {
    return pumpApp(
      tester,
      home: PaginaPrincipal(usuario: usuario),
      products: products ?? _estoque(),
      users: users,
      compartilhar: (_, conteudo) async => exportados?.add(conteudo),
    );
  }

  testWidgets('the dashboard summarizes the stock', (tester) async {
    await abrir(tester);

    expect(find.text('Olá, Ana'), findsOneWidget);
    expect(find.text('22 unidades'), findsOneWidget);
    expect(find.textContaining('50,00'), findsOneWidget);
    expect(find.text('Vencidos'), findsOneWidget);
  });

  testWidgets('an indicator opens the matching products', (tester) async {
    await abrir(tester);

    await tester.tocar(find.text('Estoque baixo'));

    expect(find.text('Feijão'), findsOneWidget);
    expect(find.text('Arroz'), findsNothing);
  });

  testWidgets('search ignores accents and matches barcodes', (tester) async {
    await abrir(tester);
    await tester.tocar(find.text('Produtos').last);

    for (final busca in ['feijao', '789']) {
      await tester.enterText(find.byKey(const Key('campo-busca')), busca);
      await tester.pumpAndSettle();
      expect(find.text('Feijão'), findsOneWidget);
      expect(find.text('Arroz'), findsNothing);
    }

    await tester.enterText(find.byKey(const Key('campo-busca')), 'nada');
    await tester.pumpAndSettle();
    await tester.tocar(find.text('Limpar filtros'));
    expect(find.text('Arroz'), findsOneWidget);
  });

  testWidgets('filters by sector and sorts by quantity', (tester) async {
    await abrir(tester);
    await tester.tocar(find.text('Produtos').last);

    await tester.tocar(find.byTooltip('Ordenar'));
    await tester.tocar(find.text('Menor quantidade'));
    expect(
      tester.getTopLeft(find.text('Feijão')).dy,
      lessThan(tester.getTopLeft(find.text('Arroz')).dy),
    );

    await tester.tocar(find.byTooltip('Filtrar por setor'));
    await tester.tocar(find.text('Laticínios').last);
    expect(find.text('Leite'), findsOneWidget);
    expect(find.text('Arroz'), findsNothing);
  });

  testWidgets('alerts group what needs attention', (tester) async {
    await abrir(tester);
    await tester.tocar(find.text('Alertas'));

    expect(find.text('Vencido (1)'), findsOneWidget);
    expect(find.text('Estoque baixo (1)'), findsOneWidget);
    expect(find.text('Arroz'), findsNothing);
  });

  testWidgets('empty stock invites to add the first product', (tester) async {
    await abrir(tester, products: InMemoryProductRepository());
    await tester.tocar(find.text('Produtos').last);

    expect(find.text('Nenhum produto ainda'), findsOneWidget);
    await tester.tocar(find.text('Cadastrar produto'));
    expect(find.text('Novo produto'), findsOneWidget);
  });

  testWidgets('exports the stock', (tester) async {
    final exportados = <String>[];
    await abrir(tester, exportados: exportados);

    await tester.tocar(find.text('Exportar'));

    expect(exportados.single, contains('Feijão'));
  });

  testWidgets('the plan explains itself before there are any exits',
      (tester) async {
    await abrir(tester);
    await tester.tocar(find.text('Planejamento'));

    expect(find.text('Ainda não há saídas para analisar'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Olá, Ana'), findsOneWidget);
  });

  testWidgets('back returns to the first tab', (tester) async {
    await abrir(tester);
    await tester.tocar(find.text('Conta'));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Olá, Ana'), findsOneWidget);
  });

  testWidgets('only admins manage the team', (tester) async {
    await abrir(tester);
    await tester.tocar(find.text('Conta'));
    expect(find.text('Equipe'), findsNothing);
  });

  testWidgets('admins are told about people waiting for approval',
      (tester) async {
    await abrir(
      tester,
      usuario: anaAdmin,
      users: InMemoryUserRepository([
        const AppUser(
          id: 'u2',
          name: 'Bia',
          email: 'bia@example.com',
          role: UserRole.pending,
        ),
      ]),
    );

    await tester.tocar(find.text('1 pessoa aguarda aprovação'));

    expect(find.byType(PaginaFuncionarios), findsOneWidget);
    expect(find.text('Bia'), findsOneWidget);
  });
}
