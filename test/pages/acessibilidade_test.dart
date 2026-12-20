import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/movimentacao.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/pages/pagina_formulario_produto.dart';
import 'package:inventory_management/pages/pagina_funcionarios.dart';
import 'package:inventory_management/pages/pagina_principal.dart';
import 'package:inventory_management/pages/pagina_produto.dart';
import 'package:inventory_management/pages/pagina_registro.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

/// Every main screen has to be readable and usable with a screen reader, with
/// large text and on a small phone.
void main() {
  // The default test font has square letters, much wider than any real font.
  setUpAll(() async {
    final pasta = Directory(
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts',
    );
    final fonte = FontLoader('Roboto');
    for (final arquivo in pasta.listSync().whereType<File>()) {
      final nome = arquivo.uri.pathSegments.last.toLowerCase();
      if (RegExp(r'^roboto-(regular|medium|bold)\.ttf$').hasMatch(nome)) {
        fonte.addFont(
          Future.value(ByteData.sublistView(arquivo.readAsBytesSync())),
        );
      }
    }
    await fonte.load();
  });

  Future<InMemoryProductRepository> estoque() async {
    final produtos = InMemoryProductRepository([
      Produto(
        nome: 'Leite integral tipo A em embalagem econômica de 1 litro',
        setor: 'Laticínios e derivados',
        quantidade: 6,
        minimo: 12,
        custo: 4.8,
        codigo: '7891000400401',
        validade: DateTime(2020),
      ),
      const Produto(nome: 'Sabão', setor: 'Limpeza', quantidade: 0),
    ]);
    await produtos.move(
      produtoId: 'p0',
      tipo: TipoMovimentacao.entrada,
      quantidade: 3,
      motivo: 'Devolução de cliente',
      autor: ana,
    );
    for (var i = 0; i < 4; i++) {
      await produtos.move(
        produtoId: 'p0',
        tipo: TipoMovimentacao.saida,
        quantidade: 2,
        motivo: i == 0 ? 'Vencimento' : 'Venda',
        autor: ana,
      );
    }
    return produtos;
  }

  final telas = <String, Widget?>{
    'login': null,
    'sign-up': const PaginaRegistro(),
    'product': PaginaProduto(produtoId: 'p0', usuario: anaAdmin),
    'product form': PaginaFormularioProduto(usuario: anaAdmin),
    'team': PaginaFuncionarios(usuario: anaAdmin),
    for (final aba in ['Início', 'Produtos', 'Histórico', 'Alertas', 'Conta'])
      'tab $aba': PaginaPrincipal(usuario: anaAdmin),
    'tab Planejamento': PaginaPrincipal(usuario: anaAdmin),
  };

  Future<void> abrir(WidgetTester tester, String nome, Widget? tela) async {
    await pumpApp(
      tester,
      home: tela,
      products: await estoque(),
      users: InMemoryUserRepository([anaAdmin]),
    );
    if (nome.startsWith('tab ')) {
      await tester.tocar(find.text(nome.substring(4)).last);
    }
  }

  for (final MapEntry(key: nome, value: tela) in telas.entries) {
    testWidgets('$nome meets the accessibility guidelines', (tester) async {
      final semantica = tester.ensureSemantics();
      await abrir(tester, nome, tela);

      await expectLater(tester, meetsGuideline(textContrastGuideline));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantica.dispose();
    });

    testWidgets('$nome fits a small phone with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await abrir(tester, nome, tela);

      // Any overflow fails the test.
      tester.view.physicalSize = const Size(320, 568);
      await tester.pumpAndSettle();
    });
  }
}
