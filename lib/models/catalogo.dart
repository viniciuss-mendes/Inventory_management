import '../utils/valores.dart';

/// Pictures that can stand for an item. The files are in `assets/itens`.
abstract final class Catalogo {
  /// Shown when nothing in the name of an item is recognized.
  static const padrao = 'caixa';

  static const imagens = {
    'arroz': 'Arroz',
    'feijao': 'Feijão',
    'acucar': 'Açúcar',
    'farinha': 'Farinha',
    'macarrao': 'Macarrão',
    'cafe': 'Café',
    'oleo': 'Óleo',
    'azeite': 'Azeite',
    'tomate': 'Molho ou lata de tomate',
    'lata': 'Enlatado',
    'leite': 'Leite',
    'iogurte': 'Iogurte',
    'queijo': 'Queijo',
    'ovos': 'Ovos',
    'pao': 'Pão',
    'croissant': 'Croissant',
    'bolo': 'Bolo',
    'banana': 'Banana',
    'maca': 'Maçã',
    'limao': 'Limão',
    'abacate': 'Abacate',
    'cebola': 'Cebola',
    'batata': 'Batata-doce',
    'agua': 'Água',
    'suco': 'Suco',
    'refrigerante': 'Refrigerante',
    'vinho': 'Vinho',
    'garrafa': 'Garrafa térmica',
    'detergente': 'Detergente',
    'sabao': 'Sabão em pó',
    'desinfetante': 'Desinfetante',
    'limpeza': 'Limpador',
    'galao': 'Galão',
    'papel': 'Papel higiênico',
    'shampoo': 'Shampoo',
    'creme_dental': 'Creme dental',
    'remedio': 'Remédios',
    'ferramenta': 'Ferramentas',
    'furadeira': 'Furadeira',
    'jardim': 'Jardim',
    'cesta': 'Cesta',
    'engradado': 'Engradado',
    'organizador': 'Organizador',
    padrao: 'Caixa',
  };

  /// Words, without accents, that give each picture away. The order matters:
  /// "água sanitária" has to be found before "água".
  static const _palavras = {
    'limpeza': 'agua sanitaria|alvejante|multiuso|limpador|limpa|amaciante',
    'desinfetante': 'desinfetante|pinho',
    'detergente': 'detergente|lava loucas',
    'sabao': 'sabao|lava roupas',
    'papel': 'papel|guardanapo|lenco',
    'shampoo': 'shampoo|xampu|condicionador|sabonete|hidratante',
    'creme_dental': 'creme dental|pasta de dente|escova|fio dental',
    'remedio': 'remedio|curativo|dipirona|vitamina|medicamento|farmacia',
    'galao': 'galao|alcool|cloro',
    'iogurte': 'iogurte|manteiga|margarina|requeijao|creme de leite',
    'queijo': 'queijo|mussarela|parmesao',
    'leite': 'leite',
    'ovos': 'ovo|ovos',
    'cafe': 'cafe|cha|achocolatado|cacau',
    'arroz': 'arroz',
    'feijao': 'feijao|lentilha|grao de bico',
    'acucar': 'acucar|sal|adocante',
    'farinha': 'farinha|fuba|aveia|amido|cereal|granola',
    'macarrao': 'macarrao|espaguete|massa|lasanha|talharim',
    'azeite': 'azeite|vinagre',
    'oleo': 'oleo',
    'tomate': 'tomate',
    'lata': 'lata|milho|ervilha|atum|sardinha|conserva|racao',
    'bolo': 'bolo|panetone|torta|biscoito|bolacha|chocolate',
    'croissant': 'croissant',
    'pao': 'pao|paes|torrada',
    'banana': 'banana',
    'maca': 'maca|fruta|frutas|pera',
    'limao': 'limao|laranja|tangerina',
    'abacate': 'abacate',
    'cebola': 'cebola|alho',
    'batata': 'batata|mandioca|cenoura|legumes',
    'suco': 'suco',
    'refrigerante': 'refrigerante|cola|guarana|cerveja',
    'vinho': 'vinho|espumante',
    'garrafa': 'garrafa termica|termica',
    'agua': 'agua',
    'furadeira': 'furadeira|parafusadeira',
    'ferramenta': 'ferramenta|ferramentas|martelo|chave|parafuso|manutencao',
    'jardim': 'jardim|adubo|planta|regador',
    'organizador': 'organizador|pote',
  };

  static final _regras = {
    for (final MapEntry(:key, :value) in _palavras.entries)
      key: RegExp('\\b(?:$value)s?\\b'),
  };

  /// The picture that best fits [nome].
  static String sugerir(String nome) {
    final texto = normalizar(nome).replaceAll(RegExp('[^a-z0-9]+'), ' ');
    for (final MapEntry(key: imagem, value: regra) in _regras.entries) {
      if (regra.hasMatch(texto)) return imagem;
    }
    return padrao;
  }

  /// The file of [imagem], or of the one suggested for [nome] when empty.
  static String arquivo(String imagem, {String nome = ''}) {
    final chave = imagens.containsKey(imagem) ? imagem : sugerir(nome);
    return 'assets/itens/$chave.webp';
  }
}
