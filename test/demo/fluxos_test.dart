import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/demo/demo_app.dart';
import 'package:inventory_management/pages/pagina_login.dart';
import 'package:inventory_management/pages/pagina_principal.dart';
import 'package:inventory_management/pages/pagina_produto.dart';
import 'package:inventory_management/widgets/foto.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

/// Whole journeys through the app that is published on the web.
void main() {
  final exportados = <(String, String)>[];

  Future<void> abrir(
    WidgetTester tester, {
    Size tela = const Size(600, 1800),
  }) async {
    exportados.clear();
    prepararTela(tester, tela);
    await tester.pumpWidget(
      DemoApp(
        catalogo: catalogoDeTeste(),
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

  Future<void> trocarEspaco(WidgetTester tester, String nome) async {
    await tester.tocar(find.byTooltip('Trocar de espaço'));
    await tester.tocar(find.text(nome).last);
  }

  Future<void> sair(WidgetTester tester) async {
    await tester.tocar(find.text('Conta'));
    await tester.tocar(find.text('Sair'));
    await tester.tocar(find.text('Sair').last);
    expect(find.byType(PaginaLogin), findsOneWidget);
  }

  Future<void> voltar(WidgetTester tester) =>
      tester.tocar(find.byType(BackButton));

  Future<void> abrirArroz(WidgetTester tester, String aba) async {
    await tester.tocar(find.text(aba).last);
    await tester.preencher({'campo-busca': 'arroz'});
    await tester.tocar(find.text('Arroz branco 5 kg').last);
  }

  testWidgets('a sale reaches the product, the history and the export',
      (tester) async {
    await abrir(tester);
    await trocarEspaco(tester, 'Mercado da Vila');
    await abrirArroz(tester, 'Produtos');
    expect(find.text('Previsão de acabar'), findsOneWidget);

    await tester.tocar(find.text('Saída'));
    await tester.preencher({'campo-movimentacao': '6'});
    await tester.tocar(find.text('Uso interno').last);
    expect(find.text('De 86 para 80 un'), findsOneWidget);
    await tester.tocar(find.text('Confirmar'));

    await voltar(tester);
    await tester.tocar(find.text('Início'));
    await tester.tocar(find.text('Ver todas'));
    expect(find.textContaining('Uso interno · Marina Costa'), findsWidgets);
    expect(find.text('saldo 80'), findsWidgets);

    await voltar(tester);
    await tester.tocar(find.text('Conta'));
    await tester.tocar(find.text('Exportar itens'));
    final (nome, conteudo) = exportados.single;
    expect(nome, 'estoque.csv');
    expect(conteudo, contains(';80;20;19,90;1592,00;'));
  });

  testWidgets('the two spaces keep their own items', (tester) async {
    await abrir(tester);
    expect(find.text('Na sua casa'), findsOneWidget);

    await trocarEspaco(tester, 'Mercado da Vila');
    expect(find.text('No seu estoque'), findsOneWidget);
    await tester.tocar(find.text('Produtos'));
    await tester.preencher({'campo-busca': 'banana'});
    expect(find.text('Nenhum item encontrado'), findsOneWidget);
  });

  testWidgets('someone invited accepts and joins the team', (tester) async {
    await abrir(tester);

    await naBarra(tester, 'Júlia, convidada');
    expect(find.text('Convite para Mercado da Vila'), findsOneWidget);
    await tester.tocar(find.text('Aceitar convite'));
    expect(find.text('Olá, Júlia'), findsOneWidget);

    await naBarra(tester, 'Marina, dona');
    await tester.tocar(find.text('Conta'));
    await tester.tocar(find.text('Equipe'));
    expect(find.text('Júlia Prado'), findsOneWidget);
  });

  testWidgets('inviting shows the message that would be sent', (tester) async {
    await abrir(tester);
    await tester.tocar(find.text('Conta'));
    await tester.tocar(find.text('Família'));
    await tester.tocar(find.text('Convidar'));
    await tester.preencher({'campo-email-do-convite': 'teo@example.com'});
    await tester.tocar(find.text('Enviar convite'));

    expect(find.textContaining('pronta para teo@example.com'), findsOneWidget);
    await tester.tocar(find.text('Entendi'));
    expect(find.text('Convites abertos'), findsOneWidget);
  });

  testWidgets('a visitor signs up and starts right away', (tester) async {
    await abrir(tester);
    await sair(tester);
    await tester.tocar(find.text('Criar conta'));
    await tester.preencher({
      'campo-nome': 'Téo',
      'campo-email': 'teo@example.com',
      'campo-senha': 'Girafa#Azul42',
      'campo-confirma-senha': 'Girafa#Azul42',
    });
    await tester.tocar(find.text('Criar conta').last);
    await tester.tocar(find.text('Já confirmei'));
    await tester.tocar(find.text('Começar'));

    expect(find.text('Casa de Téo'), findsOneWidget);
    expect(find.text('Sua prateleira está pronta'), findsOneWidget);
  });

  testWidgets('the team cannot delete items', (tester) async {
    await abrir(tester);
    await trocarEspaco(tester, 'Mercado da Vila');
    await abrirArroz(tester, 'Produtos');
    expect(find.byTooltip('Excluir'), findsOneWidget);

    // Switching closes what the owner had open.
    await naBarra(tester, 'Rafael, da equipe');
    expect(find.text('Olá, Rafael'), findsOneWidget);
    expect(find.byType(PaginaProduto), findsNothing);

    await abrirArroz(tester, 'Produtos');
    expect(find.byTooltip('Excluir'), findsNothing);
  });

  testWidgets('starting over brings the original data back', (tester) async {
    await abrir(tester);
    await abrirArroz(tester, 'Itens');
    await tester.tocar(find.byTooltip('Excluir'));
    await tester.tocar(find.text('Excluir'));
    expect(find.text('Nenhum item encontrado'), findsOneWidget);

    await naBarra(tester, 'Recomeçar');
    expect(find.text('Olá, Marina'), findsOneWidget);
    await abrirArroz(tester, 'Itens');
    expect(find.byType(PaginaProduto), findsOneWidget);
  });

  testWidgets('the simulated scanner covers the three outcomes',
      (tester) async {
    await abrir(tester);
    await trocarEspaco(tester, 'Mercado da Vila');

    await tester.tocar(find.text('Escanear'));
    await tester.tocar(find.text('Café torrado 500 g').last);
    expect(find.byType(PaginaProduto), findsOneWidget);
    await voltar(tester);

    await tester.tocar(find.text('Escanear'));
    await tester.tocar(find.text('Leite integral 1 L').last);
    expect(find.byType(PaginaProduto), findsNothing);
    expect(find.text('Leite integral 1 L'), findsNWidgets(2));

    await tester.tocar(find.text('Início'));
    await tester.tocar(find.text('Escanear'));
    await tester.tocar(find.text('Código desconhecido'));
    expect(find.text('Este código é novo por aqui'), findsOneWidget);
    await tester.tocar(find.text('Cadastrar do zero'));
    expect(find.text('Cadastrar item'), findsOneWidget);
    expect(find.text('200000009999'), findsOneWidget);
  });

  testWidgets('a label from the catalogue only asks for the quantity',
      (tester) async {
    await abrir(tester);
    await tester.tocar(find.text('Escanear'));
    await tester.tocar(find.text('Leite condensado 395 g'));
    await tester.tocar(find.byTooltip('Aumentar'));
    await tester.tocar(find.text('Guardar'));

    await tester.tocar(find.text('Itens'));
    await tester.preencher({'campo-busca': '7891000100103'});
    expect(find.text('Leite Condensado Moça 395 g'), findsOneWidget);
    expect(find.text('2 un', findRichText: true), findsOneWidget);
  });

  testWidgets('an example picture finds the product', (tester) async {
    await abrir(tester);
    await tester.tocar(find.text('Novo item'));
    await tester.tocar(find.text('Foto'));
    await tester.tocar(find.text('Pacote de wafer'));
    expect(find.text('Parece ser'), findsOneWidget);
    await tester.tocar(find.text('Wafer Chocolate'));
    expect(find.text('7891962036984'), findsOneWidget);
  });

  testWidgets('suggestions are exported for the chosen period', (tester) async {
    await abrir(tester);
    await trocarEspaco(tester, 'Mercado da Vila');
    await tester.tocar(find.text('Compras').last);

    await tester.tocar(find.text('60 dias'));
    await tester.tocar(find.text('Exportar'));
    final (nome, conteudo) = exportados.single;
    expect(nome, 'lista-de-compras.csv');
    expect(conteudo, contains('Refrigerante cola 2 L'));
  });

  testWidgets('every analysis has something to show', (tester) async {
    await abrir(tester, tela: const Size(600, 6000));
    await tester.tocar(find.text('Análises'));

    for (final titulo in [
      'Comprado e consumido',
      'O que vence nas próximas semanas',
      'Mais usados em 30 dias',
      'Onde está o seu dinheiro',
      'Dias de maior movimento',
      'Quem mais registra',
      'Deve vencer antes de usar',
      'Parados há mais de um mês',
      'Curva ABC',
    ]) {
      expect(find.text(titulo), findsOneWidget, reason: titulo);
    }
    await tester.tocar(find.text('90 dias'));
    expect(find.text('Mais usados em 90 dias'), findsOneWidget);
  });

  testWidgets('wide screens show the item next to the list', (tester) async {
    await abrir(tester, tela: const Size(1400, 900));

    await tester.tocar(find.text('Itens').first);
    expect(find.text('Escolha um item'), findsOneWidget);
    await abrirArroz(tester, 'Itens');
    expect(find.text('Em casa'), findsOneWidget);
    expect(find.byKey(const Key('campo-busca')), findsOneWidget);

    await tester.tocar(find.byTooltip('Excluir'));
    await tester.tocar(find.text('Excluir'));
    expect(find.byType(PaginaPrincipal), findsOneWidget);
    expect(find.text('Escolha um item'), findsOneWidget);
  });

  testWidgets('resizing the window keeps the open tab', (tester) async {
    await abrir(tester, tela: const Size(1400, 900));
    await tester.tocar(find.text('Análises').first);

    for (final tela in const [Size(500, 900), Size(900, 400), Size(320, 568)]) {
      tester.view.physicalSize = tela;
      await tester.pumpAndSettle();
      expect(find.text('Comprado'), findsOneWidget, reason: '$tela');
    }
  });

  testWidgets('pictures only float when animations are on', (tester) async {
    await abrir(tester);
    expect(find.byType(CenaFlutuante), findsWidgets);
    expect(tester.hasRunningAnimations, isFalse);

    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}
