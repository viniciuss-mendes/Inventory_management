import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/demo/demo_app.dart';
import 'package:inventory_management/pages/pagina_login.dart';
import 'package:inventory_management/pages/pagina_principal.dart';
import 'package:inventory_management/pages/pagina_produto.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/test_app.dart';

/// Whole journeys through the app that is published on the web.
void main() {
  final exportados = <(String, String)>[];

  Future<void> abrir(
    WidgetTester tester, {
    Size tela = const Size(600, 1600),
  }) async {
    exportados.clear();
    tester.view.physicalSize = tela;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      DemoApp(
        compartilhar: (nome, conteudo) async =>
            exportados.add((nome, conteudo)),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Uses the bar at the top, which scrolls sideways.
  Future<void> naBarra(WidgetTester tester, String texto) async {
    await tester.ensureVisible(find.text(texto).first);
    await tester.pumpAndSettle();
    await tester.tocar(find.text(texto).first);
  }

  Future<void> voltar(WidgetTester tester) =>
      tester.tocar(find.byType(BackButton));

  Future<void> buscar(WidgetTester tester, String texto) async {
    await tester.tocar(find.text('Produtos').last);
    await tester.enterText(find.byKey(const Key('campo-busca')), texto);
    await tester.pumpAndSettle();
  }

  testWidgets('a stock exit reaches the product, the history and the export',
      (tester) async {
    await abrir(tester);
    await buscar(tester, 'arroz');
    await tester.tocar(find.text('Arroz branco 5 kg').last);
    expect(find.text('86 un.'), findsOneWidget);
    expect(find.text('Previsão de falta'), findsOneWidget);

    await tester.tocar(find.text('Saída'));
    await tester.enterText(find.byKey(const Key('campo-movimentacao')), '6');
    await tester.pumpAndSettle();
    await tester.tocar(find.text('Uso interno').last);
    await tester.tocar(find.text('Confirmar'));
    expect(find.text('80 un.'), findsOneWidget);

    await voltar(tester);
    await tester.tocar(find.text('Histórico'));
    expect(find.textContaining('Uso interno · Marina Costa'), findsWidgets);
    expect(find.text('saldo 80'), findsWidgets);

    await tester.tocar(find.text('Conta'));
    await tester.tocar(find.text('Exportar estoque'));
    final (nome, conteudo) = exportados.single;
    expect(nome, 'estoque.csv');
    expect(conteudo, contains('"Arroz branco 5 kg";"200000001000";'));
    expect(conteudo, contains(';80;20;19,90;1592,00;'));
  });

  testWidgets('someone signs up, is approved and gets in', (tester) async {
    await abrir(tester);
    await tester.tocar(find.text('Conta'));
    await tester.tocar(find.text('Sair'));
    await tester.tocar(find.text('Sair').last);
    expect(find.byType(PaginaLogin), findsOneWidget);

    await naBarra(tester, 'Sem aprovação');
    expect(find.text('Aguardando aprovação'), findsOneWidget);

    await naBarra(tester, 'Administradora');
    await tester.tocar(find.text('1 pessoa aguarda aprovação'));
    await tester.tocar(find.text('Júlia Prado'));
    await tester.tocar(find.text('Funcionário').last);
    await tester.tocar(find.text('Salvar'));

    await naBarra(tester, 'Sem aprovação');
    expect(find.text('Olá, Júlia'), findsOneWidget);
  });

  testWidgets('a visitor can create an account', (tester) async {
    await abrir(tester);
    await tester.tocar(find.text('Conta'));
    await tester.tocar(find.text('Sair'));
    await tester.tocar(find.text('Sair').last);
    await tester.tocar(find.text('Criar conta'));
    for (final (campo, texto) in [
      ('campo-nome', 'Téo'),
      ('campo-email', 'teo@example.com'),
      ('campo-senha', 'segredo1'),
      ('campo-confirma-senha', 'segredo1'),
    ]) {
      await tester.enterText(find.byKey(Key(campo)), texto);
    }
    await tester.tocar(find.text('Criar conta').last);
    await tester.tocar(find.text('Já confirmei'));
    expect(find.text('Aguardando aprovação'), findsOneWidget);
  });

  testWidgets('employees cannot delete or manage the team', (tester) async {
    await abrir(tester);
    await buscar(tester, 'arroz');
    await tester.tocar(find.text('Arroz branco 5 kg').last);
    expect(find.byTooltip('Excluir'), findsOneWidget);

    // Switching closes what the administrator had open.
    await naBarra(tester, 'Funcionário');
    expect(find.text('Olá, Rafael'), findsOneWidget);
    expect(find.byType(PaginaProduto), findsNothing);

    await buscar(tester, 'arroz');
    await tester.tocar(find.text('Arroz branco 5 kg').last);
    expect(find.byTooltip('Excluir'), findsNothing);
  });

  testWidgets('starting over brings the original data back', (tester) async {
    await abrir(tester);
    await buscar(tester, 'arroz');
    await tester.tocar(find.text('Arroz branco 5 kg').last);
    await tester.tocar(find.byTooltip('Excluir'));
    await tester.tocar(find.text('Excluir'));
    expect(find.text('Nenhum produto encontrado'), findsOneWidget);

    await naBarra(tester, 'Recomeçar');
    expect(find.text('Olá, Marina'), findsOneWidget);
    await buscar(tester, 'arroz');
    expect(find.text('Arroz branco 5 kg'), findsWidgets);
  });

  testWidgets('the simulated scanner covers the three outcomes',
      (tester) async {
    await abrir(tester);

    await tester.tocar(find.text('Escanear'));
    await tester.tocar(find.text('Café torrado 500 g').last);
    expect(find.byType(PaginaProduto), findsOneWidget);
    await voltar(tester);

    await tester.tocar(find.text('Escanear'));
    await tester.tocar(find.text('Leite integral 1 L').last);
    expect(find.byType(PaginaProduto), findsNothing);
    expect(find.textContaining('Lote 307'), findsOneWidget);
    expect(find.textContaining('Lote 308'), findsOneWidget);

    await tester.tocar(find.text('Início'));
    await tester.tocar(find.text('Escanear'));
    await tester.tocar(find.text('Código desconhecido'));
    expect(find.text('Novo produto'), findsOneWidget);
    expect(find.text('200000009999'), findsOneWidget);
  });

  testWidgets('the plan lists what to buy and exports it', (tester) async {
    await abrir(tester, tela: const Size(600, 6000));
    await tester.tocar(find.text('Planejamento'));

    expect(find.text('Em falta'), findsWidgets);
    expect(find.text('Curva ABC'), findsOneWidget);
    expect(find.text('Deve vencer antes de sair'), findsOneWidget);

    await tester.tocar(find.text('60 dias'));
    await tester.tocar(find.text('Exportar lista'));
    final (nome, conteudo) = exportados.single;
    expect(nome, 'lista-de-compras.csv');
    expect(conteudo, contains('Refrigerante cola 2 L'));
    expect(conteudo, isNot(contains('Churrasqueira')));

    await voltar(tester);
    expect(find.text('Olá, Marina'), findsOneWidget);
  });

  testWidgets('wide screens show the product next to the list', (tester) async {
    await abrir(tester, tela: const Size(1400, 900));
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Precisam de atenção'), findsOneWidget);

    await tester.tocar(find.text('Planejamento'));
    expect(find.text('Lista de compras'), findsOneWidget);
    await tester.tocar(find.text('Conta'));
    expect(find.text('Exportar estoque'), findsOneWidget);

    await buscar(tester, 'arroz');
    expect(find.text('Escolha um produto'), findsOneWidget);
    await tester.tocar(find.text('Arroz branco 5 kg').last);
    expect(find.text('86 un.'), findsOneWidget);
    expect(find.byKey(const Key('campo-busca')), findsOneWidget);

    await tester.tocar(find.byTooltip('Excluir'));
    await tester.tocar(find.text('Excluir'));
    expect(find.byType(PaginaPrincipal), findsOneWidget);
    expect(find.text('Escolha um produto'), findsOneWidget);
  });

  testWidgets('resizing the window keeps the open tab', (tester) async {
    await abrir(tester, tela: const Size(1400, 900));
    await tester.tocar(find.text('Planejamento').first);

    for (final tela in const [Size(500, 900), Size(900, 400), Size(320, 568)]) {
      tester.view.physicalSize = tela;
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Com base em'),
        findsOneWidget,
        reason: '$tela',
      );
    }
  });
}
