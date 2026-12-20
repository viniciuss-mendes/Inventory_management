import '../utils/valores.dart';
import 'secao.dart';

/// Pictures that can stand for an item. The files are in `assets/itens`.
abstract final class Catalogo {
  /// Shown when nothing in the name of an item is recognized.
  static const padrao = 'caixa';

  static const imagens = {
    'arroz': ('Arroz', Secao.mercearia),
    'feijao': ('Feijão', Secao.mercearia),
    'acucar': ('Açúcar', Secao.mercearia),
    'sal': ('Sal', Secao.mercearia),
    'farinha': ('Farinha', Secao.mercearia),
    'macarrao': ('Macarrão', Secao.mercearia),
    'cafe': ('Café', Secao.mercearia),
    'cha': ('Chá', Secao.mercearia),
    'achocolatado': ('Achocolatado', Secao.mercearia),
    'leite_po': ('Leite em pó', Secao.mercearia),
    'granola': ('Aveia e granola', Secao.mercearia),
    'cereal': ('Cereal', Secao.mercearia),
    'pipoca': ('Milho de pipoca', Secao.mercearia),
    'oleo': ('Óleo', Secao.mercearia),
    'azeite': ('Azeite', Secao.mercearia),
    'vinagre': ('Vinagre', Secao.mercearia),
    'molho': ('Ketchup e molhos', Secao.mercearia),
    'tomate': ('Molho ou lata de tomate', Secao.mercearia),
    'lata': ('Enlatado', Secao.mercearia),
    'gelatina': ('Gelatina e mistura', Secao.mercearia),
    'biscoito': ('Biscoito', Secao.doces),
    'salgadinho': ('Salgadinho', Secao.doces),
    'chocolate': ('Chocolate', Secao.doces),
    'sorvete': ('Sorvete', Secao.carnes),
    'leite': ('Leite', Secao.frios),
    'iogurte': ('Iogurte', Secao.frios),
    'margarina': ('Manteiga ou margarina', Secao.frios),
    'queijo': ('Queijo', Secao.frios),
    'frios': ('Frios fatiados', Secao.frios),
    'ovos': ('Ovos', Secao.frios),
    'carne': ('Carne', Secao.carnes),
    'frango': ('Frango', Secao.carnes),
    'peixe': ('Peixe', Secao.carnes),
    'linguica': ('Linguiça e salsicha', Secao.carnes),
    'pao': ('Pão', Secao.padaria),
    'croissant': ('Croissant', Secao.padaria),
    'bolo': ('Bolo', Secao.padaria),
    'banana': ('Banana', Secao.hortifruti),
    'maca': ('Maçã', Secao.hortifruti),
    'laranja': ('Laranja', Secao.hortifruti),
    'limao': ('Limão', Secao.hortifruti),
    'uva': ('Uva', Secao.hortifruti),
    'kiwi': ('Kiwi', Secao.hortifruti),
    'roma': ('Romã', Secao.hortifruti),
    'abacate': ('Abacate', Secao.hortifruti),
    'tomate_fresco': ('Tomate', Secao.hortifruti),
    'cenoura': ('Cenoura', Secao.hortifruti),
    'cebola': ('Cebola', Secao.hortifruti),
    'batata': ('Batata-doce', Secao.hortifruti),
    'gengibre': ('Gengibre', Secao.hortifruti),
    'verdura': ('Folhas', Secao.hortifruti),
    'abacaxi': ('Abacaxi', Secao.hortifruti),
    'mamao': ('Mamão', Secao.hortifruti),
    'manga': ('Manga', Secao.hortifruti),
    'maracuja': ('Maracujá', Secao.hortifruti),
    'melancia': ('Melancia', Secao.hortifruti),
    'melao': ('Melão', Secao.hortifruti),
    'morango': ('Morango', Secao.hortifruti),
    'pera': ('Pera', Secao.hortifruti),
    'goiaba': ('Goiaba', Secao.hortifruti),
    'abobora': ('Abóbora', Secao.hortifruti),
    'abobrinha': ('Abobrinha', Secao.hortifruti),
    'alho': ('Alho', Secao.hortifruti),
    'batata_inglesa': ('Batata', Secao.hortifruti),
    'berinjela': ('Berinjela', Secao.hortifruti),
    'beterraba': ('Beterraba', Secao.hortifruti),
    'brocolis': ('Brócolis', Secao.hortifruti),
    'couve_flor': ('Couve-flor', Secao.hortifruti),
    'milho': ('Milho', Secao.hortifruti),
    'pepino': ('Pepino', Secao.hortifruti),
    'pimentao': ('Pimentão', Secao.hortifruti),
    'agua': ('Água', Secao.bebidas),
    'suco': ('Suco', Secao.bebidas),
    'refrigerante': ('Refrigerante', Secao.bebidas),
    'cerveja': ('Cerveja', Secao.bebidas),
    'vinho': ('Vinho', Secao.bebidas),
    'detergente': ('Detergente', Secao.limpeza),
    'esponja': ('Esponja', Secao.limpeza),
    'sabao': ('Sabão em pó', Secao.limpeza),
    'amaciante': ('Amaciante', Secao.limpeza),
    'alvejante': ('Água sanitária', Secao.limpeza),
    'desinfetante': ('Desinfetante', Secao.limpeza),
    'limpeza': ('Limpador', Secao.limpeza),
    'galao': ('Galão', Secao.limpeza),
    'papel': ('Papel higiênico', Secao.higiene),
    'shampoo': ('Shampoo', Secao.higiene),
    'sabonete': ('Sabonete', Secao.higiene),
    'creme_dental': ('Creme dental', Secao.higiene),
    'fralda': ('Fraldas', Secao.higiene),
    'remedio': ('Remédios', Secao.farmacia),
    'racao': ('Ração', Secao.pet),
    'pilha': ('Pilhas', Secao.utilidades),
    'lampada': ('Lâmpada', Secao.utilidades),
    'garrafa': ('Garrafa térmica', Secao.utilidades),
    'ferramenta': ('Ferramentas', Secao.utilidades),
    'furadeira': ('Furadeira', Secao.utilidades),
    'jardim': ('Jardim', Secao.utilidades),
    'cesta': ('Cesta', Secao.utilidades),
    'engradado': ('Engradado', Secao.utilidades),
    'organizador': ('Organizador', Secao.utilidades),
    padrao: ('Caixa', Secao.utilidades),
  };

  /// Words, without accents, that give each picture away.
  static const _palavras = {
    'arroz': 'arroz|risoto',
    'feijao': 'feijao|feijoada|lentilha|grao de bico|soja',
    'acucar': 'acucar|adocante|mel|melado',
    'sal': 'sal|tempero|caldo|oregano|pimenta|canela|colorau|cominho|curry',
    'farinha': 'farinha|fuba|amido|polvilho|tapioca|farofa|flocao|fermento|'
        'mistura para bolo|maizena',
    'macarrao': 'macarrao|espaguete|spaghetti|massa|lasanha|talharim|penne|'
        'parafuso|lamen|instantaneo|nhoque|ravioli|capeletti',
    'cafe': 'nescafe|cafe|cappuccino|capsula',
    'cha': 'cha|mate|erva mate',
    'achocolatado':
        'nescau|toddy|ovomaltine|achocolatado|cacau|chocolate em po',
    'leite_po': 'leite em po|formula infantil|composto lacteo|whey|suplemento',
    'granola': 'granola|aveia|linhaca|chia|quinoa|castanha|amendoim|nozes|'
        'amendoa|barra de cereal|cereal em barra|barra de proteina|semente',
    'cereal': 'cereal|sucrilhos|flocos de milho|corn flakes',
    'pipoca': 'pipoca|milho de pipoca|milho para pipoca',
    'oleo': 'oleo',
    'azeite': 'azeite',
    'vinagre': 'vinagre|shoyu',
    'molho': 'ketchup|catchup|maionese|mostarda|molho|barbecue',
    'tomate': 'molho de tomate|extrato de tomate|polpa de tomate|'
        'tomate pelado|passata',
    'lata': 'lata|milho|ervilha|atum|sardinha|conserva|seleta|azeitona|'
        'palmito|leite condensado|creme de leite|leite de coco|pate|geleia|'
        'doce de leite|goiabada',
    'gelatina': 'gelatina|pudim|refresco|suco em po',
    'biscoito': 'biscoito|bolacha|cookie|wafer|rosquinha|cream cracker|'
        'bolinho|alfajor',
    'salgadinho': 'salgadinho|batata palha|batata chips|chips|batata frita|'
        'amendoim japones|torresmo|snack|nachos',
    'chocolate':
        'nutella|kitkat|kit kat|bis|chocolate|bombom|bala|chiclete|goma de mascar|pirulito|'
            'pacoca|trufa|doce',
    'sorvete': 'sorvete|picole|acai',
    'leite': 'leite|bebida de soja|bebida de aveia|bebida de amendoas',
    'iogurte': 'iogurte|bebida lactea|leite fermentado|petit suisse|coalhada|'
        'sobremesa lactea',
    'margarina': 'manteiga|margarina|requeijao|cream cheese|creme vegetal',
    'queijo': 'queijo|mussarela|mucarela|parmesao|ricota|provolone',
    'frios': 'presunto|mortadela|peito de peru|salame|blanquet|apresuntado',
    'ovos': 'ovo',
    'carne': 'carne|bife|picanha|alcatra|patinho|costela|hamburguer|file|'
        'almondega|porco|bacon|lombo|acem|maminha|charque',
    'frango': 'frango|coxa|sobrecoxa|peito de frango|nugget|empanado|asa',
    'peixe': 'peixe|salmao|tilapia|bacalhau|camarao|merluza',
    'linguica': 'linguica|salsicha|calabresa',
    'pao': 'pao|paes|torrada|bisnaguinha|rap 10|pizza|salgado',
    'croissant': 'croissant',
    'bolo': 'bolo|panetone|chocotone|torta|rocambole',
    'banana': 'banana',
    'maca': 'maca|fruta|pessego|ameixa|nectarina|caqui|cereja',
    'laranja': 'laranja|tangerina|mexerica|bergamota',
    'limao': 'limao',
    'uva': 'uva|uva passa',
    'kiwi': 'kiwi',
    'roma': 'roma',
    'abacate': 'abacate',
    'tomate_fresco': 'tomate',
    'cenoura': 'cenoura',
    'cebola': 'cebola',
    'batata': 'batata doce|mandioca|aipim|macaxeira|inhame',
    'batata_inglesa': 'batata|legume',
    'gengibre': 'gengibre',
    'verdura': 'alface|couve|rucula|agriao|espinafre|repolho|salsa|'
        'cebolinha|coentro|manjericao|verdura|acelga|salada',
    'abacaxi': 'abacaxi',
    'mamao': 'mamao',
    'manga': 'manga',
    'maracuja': 'maracuja',
    'melancia': 'melancia',
    'melao': 'melao',
    'morango': 'morango',
    'pera': 'pera',
    'goiaba': 'goiaba',
    'abobora': 'abobora|moranga',
    'abobrinha': 'abobrinha',
    'alho': 'alho',
    'berinjela': 'berinjela',
    'beterraba': 'beterraba',
    'brocolis': 'brocolis',
    'couve_flor': 'couve flor',
    'milho': 'milho verde|espiga de milho',
    'pepino': 'pepino',
    'pimentao': 'pimentao',
    'agua': 'agua',
    'suco': 'suco|nectar|agua de coco|isotonico|polpa de fruta|'
        'bebida de fruta',
    'refrigerante':
        'pepsi|fanta|sprite|red bull|refrigerante|coca cola|cola|guarana|energetico|'
            'agua tonica|soda',
    'cerveja': 'skol|brahma|heineken|itaipava|cerveja|chopp|pilsen|lager',
    'vinho': 'vinho|espumante|cachaca|vodka|whisky|gin|licor|rum',
    'detergente': 'detergente|lava loucas',
    'esponja': 'esponja|palha de aco|pano|flanela',
    'sabao': 'omo|sabao|lava roupas|tira manchas',
    'amaciante': 'amaciante',
    'alvejante': 'qboa|qiboa|agua sanitaria|alvejante|cloro',
    'desinfetante': 'desinfetante|pinho',
    'limpeza': 'multiuso|limpador|limpa|desengordurante|lustra moveis|'
        'inseticida|odorizador|purificador de ar',
    'galao': 'galao|alcool',
    'papel': 'papel|guardanapo|lenco|papel toalha',
    'shampoo': 'shampoo|xampu|condicionador|hidratante|creme para pentear|'
        'mascara capilar|desodorante|protetor solar|perfume|locao',
    'sabonete': 'sabonete|algodao|absorvente|aparelho de barbear|cotonete|'
        'haste flexivel',
    'creme_dental':
        'colgate|sorriso|oral b|creme dental|pasta de dente|gel dental|escova|'
            'fio dental|enxaguante|antisseptico bucal',
    'fralda': 'fralda|lenco umedecido',
    'remedio': 'remedio|curativo|dipirona|vitamina|medicamento|farmacia|'
        'paracetamol|ibuprofeno|termometro|soro|gaze|mascara',
    'racao': 'racao|petisco|areia|sache para gato|sache para cao',
    'pilha': 'pilha|bateria',
    'lampada': 'lampada',
    'garrafa': 'garrafa termica|termica',
    'ferramenta': 'ferramenta|martelo|chave|parafusos|manutencao|prego|'
        'fita isolante|alicate',
    'furadeira': 'furadeira|parafusadeira',
    'jardim': 'jardim|adubo|planta|regador|terra vegetal',
    'organizador': 'organizador|pote',
  };

  static final _imagemDe = {
    for (final MapEntry(:key, :value) in _palavras.entries)
      for (final palavra in value.split('|')) palavra: key,
  };

  /// Longer expressions first, so "água sanitária" is found before "água".
  static final _regra = RegExp(
    '\\b(${(_imagemDe.keys.toList()..sort((a, b) => b.length - a.length)).join('|')})'
    r'(?:s|es)?\b',
  );

  /// The picture that best fits [nome]: what an item is comes first in
  /// Portuguese, as in "biscoito de chocolate ao leite".
  static String sugerir(String nome) {
    final palavra = _regra.firstMatch(emPalavras(nome))?[1];
    return _imagemDe[palavra] ?? padrao;
  }

  /// [imagem] when there is one, or else the one suggested for [nome].
  static String chave(String imagem, {String nome = ''}) =>
      imagens.containsKey(imagem) ? imagem : sugerir(nome);

  static String arquivo(String chave) => 'assets/itens/$chave.webp';

  static Secao secaoDe(String chave) => (imagens[chave] ?? imagens[padrao]!).$2;
}
