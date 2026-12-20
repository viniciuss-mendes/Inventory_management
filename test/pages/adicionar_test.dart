import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:inventory_management/models/espaco.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/models/unidade.dart';
import 'package:inventory_management/pages/pagina_adicionar.dart';
import 'package:inventory_management/pages/pagina_formulario_produto.dart';
import 'package:inventory_management/repositories/catalogo_repository.dart';
import 'package:inventory_management/services/leitor_de_foto.dart';
import 'package:inventory_management/services/ouvinte.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

/// Says [frase] as soon as someone listens.
class _OuvinteFalso implements Ouvinte {
  _OuvinteFalso(this.frase);

  /// Null when there is no microphone.
  final String? frase;

  @override
  Future<bool> ouvir({
    required void Function(String texto) aoOuvir,
    required void Function() aoParar,
  }) async {
    if (frase == null) return false;
    aoOuvir(frase!);
    aoParar();
    return true;
  }

  @override
  Future<void> parar() async {}
}

void main() {
  const moca = '7891000100103';

  Future<InMemoryProductRepository> abrir(
    WidgetTester tester, {
    List<Produto> itens = const [],
    List<String> codigos = const [],
    CatalogoRepository? catalogo,
    Ouvinte? ouvinte,
    FotoLida? foto,
    Espaco? espaco,
  }) async {
    final estoque = InMemoryProductRepository([...itens]);
    final leituras = [...codigos];
    await pumpApp(
      tester,
      home: naSessao((s) => PaginaAdicionar(sessao: s), espaco: espaco),
      products: estoque,
      catalogo: catalogo,
      ouvinte: ouvinte,
      escanear: (_) async => leituras.isEmpty ? null : leituras.removeAt(0),
      lerFoto: (_) async => foto,
    );
    return estoque;
  }

  group('from the catalogue', () {
    testWidgets('a common item is stored with two taps', (tester) async {
      final estoque = await abrir(tester);
      await tester.tocar(find.text('Banana'));
      await tester.tocar(find.text('Guardar'));

      final banana = estoque.items.single;
      expect(banana.nome, 'Banana');
      expect(banana.quantidade, 1);
      expect(banana.setor, 'Geladeira');
      expect(banana.imagem, 'banana');
      expect(find.text('Tem 1 un'), findsOneWidget);
    });

    testWidgets('it adds to what is already there', (tester) async {
      final estoque = await abrir(
        tester,
        itens: const [
          Produto(id: 'b', nome: 'Bananas', quantidade: 3, setor: 'Fruteira'),
        ],
      );
      await tester.tocar(find.text('Banana'));
      expect(
        find.text('Você já tem 3 un em Fruteira. Vai somar.'),
        findsOneWidget,
      );
      await tester.preencher({'campo-quanto': '6'});
      await tester.tocar(find.text('Guardar'));
      expect(estoque.items.single.quantidade, 9);
    });

    testWidgets('a product keeps its brand, size, code and photo',
        (tester) async {
      final estoque = await abrir(tester, espaco: loja);
      await tester.preencher({'campo-catalogo': 'moca'});
      await tester.tocar(find.text('Leite Condensado'));
      await tester.tocar(find.text('Caixa'));
      await tester.tocar(find.text('Guardar'));

      final produto = estoque.items.single;
      expect(produto.nome, 'Leite Condensado Moça 395 g');
      expect(produto.codigo, moca);
      expect(produto.imagem, 'off:$moca:pt.59');
      expect(produto.unidade, Unidade.caixa);
      expect(produto.setor, 'Mercearia');
    });

    testWidgets('something that is not there starts a form with the name',
        (tester) async {
      await abrir(tester);
      await tester.preencher({'campo-catalogo': 'Cabo USB'});
      await tester.tocar(find.text('Cadastrar do zero'));
      expect(find.byType(PaginaFormularioProduto), findsOneWidget);
      expect(find.text('Cabo USB'), findsOneWidget);
    });

    testWidgets('the full form gets what was filled in', (tester) async {
      final estoque = await abrir(tester);
      await tester.tocar(find.text('Banana'));
      await tester.preencher({'campo-quanto': '4'});
      await tester.tocar(find.text('Completar com mínimo, custo e lote'));
      await tester.preencher({'campo-minimo': '2'});
      await tester.tocar(find.text('Cadastrar item'));
      expect(estoque.items.single.quantidade, 4);
      expect(estoque.items.single.minimo, 2);
    });
  });

  group('from a barcode', () {
    testWidgets('one product after the other', (tester) async {
      final estoque = await abrir(
        tester,
        codigos: const [moca, '(01)07891962036984(17)300531(10)77'],
      );
      await tester.tocar(find.text('Escanear'));
      await tester.tocar(find.text('Guardar e ler o próximo'));
      // The second label also tells the expiry date and the batch.
      expect(find.text('31/05/2030'), findsOneWidget);
      await tester.tocar(find.text('Guardar'));

      final [leite, wafer] = estoque.items;
      expect(leite.codigo, moca);
      expect(wafer.codigo, '7891962036984');
      expect(wafer.validade, DateTime(2030, 5, 31));
      expect(wafer.lote, 77);
    });

    testWidgets('an unknown one learns its product', (tester) async {
      const novo = '7896004000855';
      final estoque = await abrir(tester, codigos: const [novo, novo]);
      await tester.tocar(find.text('Escanear'));
      expect(find.text('Este código é novo por aqui'), findsOneWidget);
      await tester.tocar(find.text('Procurar pelo nome'));
      expect(find.text('Escolha o produto do código $novo'), findsOneWidget);

      await tester.preencher({'campo-catalogo': 'arroz'});
      await tester.tocar(find.text('Arroz').last);
      await tester.tocar(find.text('Guardar'));
      expect(estoque.items.single.codigo, novo);

      await tester.tocar(find.text('Escanear'));
      await tester.tocar(find.text('Guardar'));
      expect(estoque.items.single.quantidade, 2);
    });

    testWidgets('without a connection, it can be tried again', (tester) async {
      var ligada = false;
      await abrir(
        tester,
        codigos: const ['7896004000855'],
        catalogo: catalogoDeTeste(
          (_) async => ligada
              ? http.Response(
                  '{"product":{"product_name":"Sucrilhos"}}',
                  200,
                )
              : throw http.ClientException('offline'),
        ),
      );
      await tester.tocar(find.text('Escanear'));
      expect(find.text('Não deu para consultar'), findsOneWidget);
      ligada = true;
      await tester.tocar(find.text('Tentar de novo'));
      expect(find.text('Sucrilhos'), findsOneWidget);
    });

    testWidgets('a label of the shop itself is not sent out', (tester) async {
      await abrir(
        tester,
        codigos: const ['2000010005000'],
        catalogo: catalogoDeTeste((_) => fail('Should not be asked')),
      );
      await tester.tocar(find.text('Escanear'));
      expect(find.text('Este código é novo por aqui'), findsOneWidget);
    });
  });

  group('from a picture', () {
    testWidgets('suggests what the package says', (tester) async {
      final estoque = await abrir(
        tester,
        foto: const FotoLida(textos: ['Bauducco', 'WAFER', 'sabor chocolate']),
      );
      await tester.tocar(find.text('Foto'));
      await tester.tocar(find.text('Wafer Chocolate'));
      await tester.tocar(find.text('Guardar'));
      expect(estoque.items.single.codigo, '7891962036984');
    });

    testWidgets('a barcode in it is enough', (tester) async {
      await abrir(tester, foto: const FotoLida(codigo: moca));
      await tester.tocar(find.text('Foto'));
      expect(find.text('Leite Condensado'), findsOneWidget);
      expect(find.text('Guardar'), findsOneWidget);
    });

    testWidgets('says when nothing was recognized', (tester) async {
      await abrir(tester, foto: const FotoLida(textos: ['???']));
      await tester.tocar(find.text('Foto'));
      expect(find.text('Não reconheci a embalagem'), findsOneWidget);
    });
  });

  group('from the voice', () {
    testWidgets('stores a whole sentence after it is checked', (tester) async {
      final estoque = await abrir(
        tester,
        itens: const [
          Produto(
            id: 'l',
            nome: 'Leite integral 1 L',
            quantidade: 1,
            setor: 'Geladeira',
          ),
        ],
        ouvinte: _OuvinteFalso(
          'duas caixas de leite, meio quilo de presunto e três detergentes',
        ),
      );
      await tester.tocar(find.text('Falar'));
      expect(find.text('Somar a Leite integral 1 L'), findsOneWidget);
      expect(estoque.items, hasLength(1));

      await tester.tocar(find.byTooltip('Mais Detergente'));
      await tester.tocar(find.text('Guardar 3 itens'));

      final [leite, presunto, detergente] = estoque.items;
      expect(leite.quantidade, 3);
      expect(presunto.quantidade, 500);
      expect(presunto.unidade, Unidade.g);
      expect(presunto.setor, 'Geladeira');
      expect(detergente.quantidade, 4);
      expect(detergente.setor, 'Lavanderia');
    });

    testWidgets('keeps a similar item apart when asked', (tester) async {
      final estoque = await abrir(
        tester,
        itens: const [
          Produto(id: 'a', nome: 'Arroz negro', quantidade: 1, setor: 'X'),
        ],
        ouvinte: _OuvinteFalso('um arroz'),
      );
      await tester.tocar(find.text('Falar'));
      await tester.tocar(find.text('Somar a Arroz negro'));
      await tester.tocar(find.text('Guardar 1 item'));
      expect(estoque.items, hasLength(2));
    });

    testWidgets('typing takes over from the microphone', (tester) async {
      final ouvinte = _OuvinteAberto();
      final estoque = await abrir(tester, ouvinte: ouvinte);
      await tester.tocar(find.text('Falar'));
      expect(find.text('Pode falar…'), findsOneWidget);

      await tester.preencher({'campo-fala': 'uma dúzia de ovos'});
      expect(ouvinte.parou, isTrue);
      ouvinte.dizer('arroz');
      await tester.pumpAndSettle();

      await tester.tocar(find.text('Guardar 1 item'));
      expect(estoque.items.single.quantidade, 12);
    });

    testWidgets('says when nothing was heard', (tester) async {
      final ouvinte = _OuvinteAberto();
      await abrir(tester, ouvinte: ouvinte);
      await tester.tocar(find.text('Falar'));
      ouvinte.terminar();
      await tester.pumpAndSettle();
      expect(
        find.text('Não ouvi nada. Toque no microfone ou escreva aqui.'),
        findsOneWidget,
      );
    });

    testWidgets('can be typed without a microphone', (tester) async {
      final estoque = await abrir(tester, ouvinte: _OuvinteFalso(null));
      await tester.tocar(find.text('Falar'));
      expect(
        find.text('O microfone não está disponível. Escreva a lista aqui.'),
        findsOneWidget,
      );
      await tester.preencher({'campo-fala': 'uma dúzia de ovos'});
      await tester.tocar(find.text('Guardar 1 item'));
      expect(estoque.items.single.quantidade, 12);
    });
  });
}

/// Keeps listening until it is stopped.
class _OuvinteAberto implements Ouvinte {
  late void Function(String) dizer;
  late void Function() terminar;
  bool parou = false;

  @override
  Future<bool> ouvir({
    required void Function(String texto) aoOuvir,
    required void Function() aoParar,
  }) async {
    dizer = aoOuvir;
    terminar = aoParar;
    return true;
  }

  @override
  Future<void> parar() async => parou = true;
}
