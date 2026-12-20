import 'catalogo.dart';
import 'espaco.dart';
import 'produto.dart';
import 'secao.dart';
import 'unidade.dart';

/// Something that can be stored without typing anything: a product with a
/// barcode, or a common item such as "Banana".
class ItemDoCatalogo {
  const ItemDoCatalogo({
    required this.nome,
    this.codigo = '',
    this.marca = '',
    this.medida = '',
    this.imagem = '',
    this.foto = '',
    this.unidade = Unidade.un,
    this.secao,
  });

  /// A line of `assets/catalogo/produtos.tsv`: barcode, name and whichever is
  /// known of brand, size, photo and picture.
  factory ItemDoCatalogo.deProduto(String linha) {
    final partes = linha.split('\t');
    String parte(int i) => i < partes.length ? partes[i] : '';
    return ItemDoCatalogo(
      codigo: partes[0],
      nome: partes[1],
      marca: parte(2),
      medida: parte(3),
      foto: parte(4),
      imagem: parte(5),
    );
  }

  /// A line of `assets/catalogo/comuns.tsv`: name, picture and, when they are
  /// not the usual ones, unit and section.
  factory ItemDoCatalogo.comum(String linha) {
    final partes = linha.split('\t');
    return ItemDoCatalogo(
      nome: partes[0],
      imagem: partes[1],
      unidade: Unidade.fromSigla(partes.elementAtOrNull(2)),
      secao: partes.length > 3 ? Secao.values.byName(partes[3]) : null,
    );
  }

  final String codigo;
  final String nome;
  final String marca;

  /// Size of the package, such as "395 g".
  final String medida;

  /// Picture of [Catalogo]. Empty to let the name decide.
  final String imagem;

  /// Photo at Open Food Facts, such as `pt.59`. Empty when there is none.
  final String foto;
  final Unidade unidade;

  /// Null for the usual section of the picture.
  final Secao? secao;

  bool get comum => codigo.isEmpty;

  String get chave => Catalogo.chave(imagem, nome: nome);

  String lugar(TipoDeEspaco tipo) =>
      (secao ?? Catalogo.secaoDe(chave)).lugar(tipo);

  String get detalhe =>
      [marca, medida].where((parte) => parte.isNotEmpty).join(' · ');

  /// What goes in [Produto.imagem].
  String get imagemDoProduto =>
      foto.isEmpty ? imagem : FotoDoProduto(codigo, foto).referencia;

  /// Name that tells two similar products apart in the stock.
  String get nomeCompleto => [
        nome,
        if (marca.isNotEmpty &&
            !nome.toLowerCase().contains(marca.toLowerCase()))
          marca,
        if (medida.isNotEmpty) medida,
      ].join(' ');
}

/// Photo of a product kept by the Open Food Facts community. Only a short
/// reference is stored: the address is rebuilt from it.
class FotoDoProduto {
  const FotoDoProduto(this.codigo, this.foto);

  final String codigo;

  /// Language and revision, after the letter of the project when it is not the
  /// one for food: `pt.59`, `b:pt.4`.
  final String foto;

  static final _formato = RegExp(r'^off:(\d{8,13}):((?:[bp]:)?[a-z]{2}\.\d+)$');

  static const _projetos = {
    'b': 'openbeautyfacts',
    'p': 'openproductsfacts',
  };

  static FotoDoProduto? ler(String imagem) {
    final partes = _formato.firstMatch(imagem);
    return partes == null ? null : FotoDoProduto(partes[1]!, partes[2]!);
  }

  String get referencia => 'off:$codigo:$foto';

  /// Widths available: 100, 200 and 400.
  String endereco(int largura) {
    final partes = foto.split(':');
    final projeto = _projetos[partes.first] ?? 'openfoodfacts';
    final c = codigo;
    final pasta = c.length < 9
        ? c
        : '${c.substring(0, 3)}/${c.substring(3, 6)}/${c.substring(6, 9)}/'
            '${c.substring(9)}';
    return 'https://images.$projeto.org/images/products/$pasta/'
        'front_${partes.last}.$largura.jpg';
  }

  /// Reads the address the service gives. Empty when it is not a front photo.
  static String lerEndereco(String? url) {
    final partes = RegExp(
      r'^https://images\.open(food|beauty|products)facts\.org/.*/'
      r'front_([a-z]{2}\.\d+)\.\d+\.jpg$',
    ).firstMatch(url ?? '');
    return switch (partes?[1]) {
      null => '',
      'beauty' => 'b:${partes![2]}',
      'products' => 'p:${partes![2]}',
      _ => partes![2]!,
    };
  }
}
