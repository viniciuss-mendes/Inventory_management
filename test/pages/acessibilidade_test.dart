import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/espaco.dart';
import 'package:inventory_management/models/item_da_lista.dart';
import 'package:inventory_management/models/movimentacao.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/pages/pagina_formulario_produto.dart';
import 'package:inventory_management/pages/pagina_novo_espaco.dart';
import 'package:inventory_management/pages/pagina_pessoas.dart';
import 'package:inventory_management/pages/pagina_produto.dart';
import 'package:inventory_management/pages/pagina_registro.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

/// Every main screen has to be readable and usable with a screen reader, with
/// large text and on a small phone.
void main() {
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
      motivo: 'Presente',
      autor: ana,
    );
    for (var i = 0; i < 4; i++) {
      await produtos.move(
        produtoId: 'p0',
        tipo: TipoMovimentacao.saida,
        quantidade: 2,
        motivo: i == 0 ? 'Vencimento' : 'Consumo',
        autor: ana,
      );
    }
    return produtos;
  }

  final telas = <String, Widget?>{
    'login': null,
    'sign-up': const PaginaRegistro(),
    'first space': const PaginaNovoEspaco(usuario: ana),
    'product': naSessao((s) => PaginaProduto(produtoId: 'p0', sessao: s)),
    'product form': naSessao((s) => PaginaFormularioProduto(sessao: s)),
    'people': naSessao((s) => PaginaPessoas(sessao: s)),
    for (final aba in ['Início', 'Itens', 'Compras', 'Análises', 'Conta'])
      'tab $aba': principal(),
    'alerts': principal(),
    'spaces': principal(),
  };

  Future<void> abrir(WidgetTester tester, String nome, Widget? tela) async {
    final espacos = InMemoryEspacoRepository([casa]);
    await espacos.convidar(
      espaco: casa,
      email: 'caio@example.com',
      papel: Papel.administrador,
      autor: ana,
    );
    await pumpApp(
      tester,
      home: tela,
      products: await estoque(),
      espacos: espacos,
      lista: InMemoryListaRepository(const [
        ItemDaLista(id: 'a', nome: 'Pão de forma integral', autorNome: 'Bia'),
        ItemDaLista(id: 'b', nome: 'Sabão', produtoId: 'p1', comprado: true),
      ]),
    );
    if (nome.startsWith('tab ')) {
      await tester.tocar(find.text(nome.substring(4)).last);
    } else if (nome == 'alerts') {
      await tester.tocar(find.byTooltip('Alertas'));
    } else if (nome == 'spaces') {
      await tester.tocar(find.byTooltip('Trocar de espaço'));
    }
  }

  // The square letters of the default test font show colors without the blur
  // of small text, so contrast is measured before loading the real ones.
  for (final MapEntry(key: nome, value: tela) in telas.entries) {
    for (final tema in Brightness.values) {
      testWidgets('$nome meets the guidelines in ${tema.name}', (tester) async {
        final semantica = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = tema;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await abrir(tester, nome, tela);

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantica.dispose();
      });
    }
  }

  group('a small phone with large text fits', () {
    setUpAll(() async {
      for (final (familia, arquivos) in [
        ('Red Hat Display', ['RedHatDisplay-Bold', 'RedHatDisplay-ExtraBold']),
        ('Red Hat Text', ['RedHatText-Regular', 'RedHatText-SemiBold']),
      ]) {
        final fonte = FontLoader(familia);
        for (final nome in arquivos) {
          fonte.addFont(rootBundle.load('assets/fonts/$nome.ttf'));
        }
        await fonte.load();
      }
    });

    for (final MapEntry(key: nome, value: tela) in telas.entries) {
      testWidgets(nome, (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await abrir(tester, nome, tela);

        // Any overflow fails the test.
        tester.view.physicalSize = const Size(320, 568);
        await tester.pumpAndSettle();
      });
    }
  });
}
