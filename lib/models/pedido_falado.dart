import '../utils/valores.dart';
import 'unidade.dart';

/// Something said, or typed, in one go: "duas caixas de leite e meia dúzia de
/// ovos".
class ItemFalado {
  const ItemFalado(this.nome, {this.quantidade = 1, this.unidade});

  final String nome;
  final int quantidade;

  /// Null when none was said, so the item decides.
  final Unidade? unidade;

  @override
  String toString() => '$quantidade ${unidade?.sigla ?? '-'} $nome';
}

/// Splits a sentence in Portuguese into items with quantity and unit.
List<ItemFalado> interpretarPedido(String frase) => _Leitor(frase).ler();

const _numeros = {
  'um': 1, 'uma': 1, 'dois': 2, 'duas': 2, 'tres': 3, 'quatro': 4, //
  'cinco': 5, 'seis': 6, 'sete': 7, 'oito': 8, 'nove': 9, 'dez': 10,
  'onze': 11, 'doze': 12, 'treze': 13, 'quatorze': 14, 'catorze': 14,
  'quinze': 15, 'dezesseis': 16, 'dezessete': 17, 'dezoito': 18,
  'dezenove': 19, 'vinte': 20, 'trinta': 30, 'quarenta': 40,
  'cinquenta': 50, 'sessenta': 60, 'setenta': 70, 'oitenta': 80,
  'noventa': 90, 'cem': 100, 'cento': 100, 'duzentos': 200,
  'duzentas': 200, 'trezentos': 300, 'trezentas': 300,
  'quatrocentos': 400, 'quatrocentas': 400, 'quinhentos': 500,
  'quinhentas': 500, 'seiscentos': 600, 'setecentos': 700,
  'oitocentos': 800, 'novecentos': 900, 'mil': 1000,
};

const _medidas = {
  'quilo': Unidade.kg, 'kilo': Unidade.kg, 'kg': Unidade.kg, //
  'quilograma': Unidade.kg, 'grama': Unidade.g, 'g': Unidade.g,
  'gr': Unidade.g, 'litro': Unidade.litro, 'l': Unidade.litro,
  'lt': Unidade.litro, 'mililitro': Unidade.ml, 'ml': Unidade.ml,
};

/// Packages. Bottles and cans are counted one by one.
const _embalagens = {
  'caixa': Unidade.caixa, 'caixinha': Unidade.caixa, 'cx': Unidade.caixa, //
  'engradado': Unidade.caixa, 'pacote': Unidade.pacote,
  'pct': Unidade.pacote, 'pacotinho': Unidade.pacote, 'saco': Unidade.pacote,
  'saquinho': Unidade.pacote, 'fardo': Unidade.pacote, 'lata': Unidade.un,
  'latinha': Unidade.un, 'garrafa': Unidade.un, 'pote': Unidade.un,
  'vidro': Unidade.un, 'bandeja': Unidade.un, 'unidade': Unidade.un,
  'un': Unidade.un, 'barra': Unidade.un, 'frasco': Unidade.un,
  'tubo': Unidade.un, 'rolo': Unidade.un, 'galao': Unidade.un,
  'maco': Unidade.un, 'peca': Unidade.un,
};

/// Said before the list starts, and not part of any item.
const _enfeites = {
  'adiciona', 'adicione', 'adicionar', 'coloca', 'coloque', 'colocar', //
  'cadastra', 'cadastre', 'cadastrar', 'comprei', 'comprar', 'guarda',
  'guarde', 'guardar', 'guardei', 'bota', 'poe', 'inclui', 'incluir',
  'registra', 'registrar', 'quero', 'tenho', 'temos', 'tem', 'eu', 'mais',
  'tambem', 'entao', 'ai', 'por', 'favor', 'o', 'a', 'os', 'as', 'e',
};

const _ligacoes = {'de', 'do', 'da', 'com', 'para', 'sem', 'tipo'};

class _Leitor {
  _Leitor(String frase)
      : _palavras = RegExp(r'\d+(?:[.,]\d+)?|[,;.\n]|[^\s,;.\d]+')
            .allMatches(frase)
            .map((m) => m[0]!)
            .toList();

  final List<String> _palavras;
  final _itens = <ItemFalado>[];
  final _nome = <String>[];
  double? _quantidade;
  Unidade? _unidade;
  int _i = 0;

  String _em(int i) => i < _palavras.length ? normalizar(_palavras[i]) : '';

  static T? _singular<T>(Map<String, T> tabela, String palavra) =>
      tabela[palavra] ??
      (palavra.endsWith('s') && palavra.length > 2
          ? tabela[palavra.substring(0, palavra.length - 1)]
          : null);

  List<ItemFalado> ler() {
    while (_i < _palavras.length) {
      final palavra = _em(_i);
      if (RegExp(r'^[,;.\n]$').hasMatch(palavra)) {
        _fechar();
        _i++;
      } else if (palavra == 'e' && _nome.isNotEmpty) {
        _fechar();
        _i++;
      } else if (_nome.isEmpty &&
          _quantidade == null &&
          _enfeites.contains(palavra)) {
        _i++;
      } else if (!_lerQuantidade()) {
        // "de" between the quantity and the name.
        if (_nome.isNotEmpty || !_ligacoes.contains(palavra)) {
          _nome.add(_palavras[_i]);
        }
        _i++;
      }
    }
    _fechar();
    return _itens;
  }

  /// Reads a quantity at the current word and moves past it.
  bool _lerQuantidade() {
    final inicio = _i;
    // "Refrigerante de 2 litros": the number belongs to the name.
    if (_nome.isNotEmpty && _ligacoes.contains(normalizar(_nome.last))) {
      return false;
    }
    var valor = _lerNumero();
    if (valor == null) return false;

    if (const {'duzia', 'duzias'}.contains(_em(_i))) {
      valor *= 12;
      _i++;
    }
    final medida = _singular(_medidas, _em(_i));
    final unidade = medida ?? _singular(_embalagens, _em(_i));
    if (unidade != null) _i++;
    // "Um quilo e meio".
    if (unidade != null &&
        _em(_i) == 'e' &&
        const {'meio', 'meia'}.contains(_em(_i + 1))) {
      valor += 0.5;
      _i += 2;
    }

    if (_nome.isNotEmpty) {
      final depois = medida != null && _em(_i) != 'de';
      if (depois && _quantidade != null) {
        // "Dois leites 1 litro": the size of the package.
        _nome.addAll(_palavras.sublist(inicio, _i));
        return true;
      }
      if (depois) {
        // "Arroz cinco quilos" is complete: what follows is another item.
        _quantidade = valor;
        _unidade = unidade;
        _fechar();
        return true;
      }
      _fechar();
    }
    _quantidade = valor;
    _unidade = unidade;
    return true;
  }

  double? _lerNumero() {
    final palavra = _em(_i);
    final digitos = double.tryParse(palavra.replaceAll(',', '.'));
    if (digitos != null) {
      _i++;
      return digitos;
    }
    if (palavra == 'meio' || palavra == 'meia') {
      final proxima = _em(_i + 1);
      // "Meia" alone is something to wear.
      if (!proxima.startsWith('duzia') &&
          _singular(_medidas, proxima) == null) {
        return null;
      }
      _i++;
      return 0.5;
    }
    var atual = _numeros[palavra];
    if (atual == null) return null;
    _i++;
    if (_em(_i) == 'mil') {
      atual *= 1000;
      _i++;
    }
    var ultimo = atual;
    var total = atual;
    // "Vinte e cinco", but not "cinco e vinte".
    while (_em(_i) == 'e') {
      final proximo = _numeros[_em(_i + 1)];
      if (proximo == null || ultimo < 20 || proximo >= _ordem(ultimo)) break;
      total += proximo;
      ultimo = proximo;
      _i += 2;
    }
    return total.toDouble();
  }

  static int _ordem(int n) => n >= 1000 ? 1000 : (n >= 100 ? 100 : 10);

  void _fechar() {
    while (_nome.isNotEmpty && _ligacoes.contains(normalizar(_nome.last))) {
      _nome.removeLast();
    }
    if (_nome.isNotEmpty) {
      var quantidade = _quantidade ?? 1;
      var unidade = _unidade;
      // Quantities are whole, so half a kilo becomes 500 grams.
      if (quantidade != quantidade.roundToDouble()) {
        if (unidade == Unidade.kg) unidade = Unidade.g;
        if (unidade == Unidade.litro) unidade = Unidade.ml;
        if (unidade != _unidade) quantidade *= 1000;
      }
      final nome = _nome.join(' ');
      _itens.add(
        ItemFalado(
          nome[0].toUpperCase() + nome.substring(1),
          quantidade: quantidade.ceil().clamp(1, 999999999),
          unidade: unidade,
        ),
      );
    }
    _nome.clear();
    _quantidade = null;
    _unidade = null;
  }
}
